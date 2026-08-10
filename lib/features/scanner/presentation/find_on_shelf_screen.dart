import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../data/camera_service.dart';
import '../data/inference_service.dart';
import '../data/text_match.dart';

class FindOnShelfScreen extends ConsumerStatefulWidget {
  final String query;
  const FindOnShelfScreen({super.key, required this.query});

  @override
  ConsumerState<FindOnShelfScreen> createState() => _FindOnShelfScreenState();
}

class _FindOnShelfScreenState extends ConsumerState<FindOnShelfScreen> {
  bool _streamStarted = false;
  bool _isProcessingFrame = false;
  bool _found = false;
  String? _lastSnippet;
  String? _hint;
  CameraController? _activeController;

  // Proxy for "camera hasn't moved to a new section" — tracked via how
  // similar consecutive OCR readings are, since we don't have motion
  // sensor access here.
  String? _stillAnchorText;
  DateTime? _stillSince;

  // Tracked separately: consecutive frames with too little recognizable
  // text at all, suggesting the camera isn't pointed at books.
  DateTime? _sparseTextSince;

  @override
  void initState() {
    super.initState();
    ref.read(inferenceServiceProvider).init();
  }

  @override
  void dispose() {
    // Best-effort: stop the stream if we're leaving mid-scan (e.g. back
    // gesture). Fire-and-forget since dispose() can't be async, and a
    // failure here just means one extra frame gets processed harmlessly.
    _activeController?.stopImageStream().catchError((_) {});
    super.dispose();
  }

  void _startStreamIfNeeded(CameraController controller) {
    if (_streamStarted) return;
    _streamStarted = true;
    _activeController = controller;
    controller.startImageStream((image) => _onFrame(image, controller));
  }

  Future<void> _onFrame(CameraImage image, CameraController controller) async {
    // Drop this frame if we're still processing the last one, or already
    // found a match — keeps the stream from backing up behind slow OCR.
    if (_isProcessingFrame || _found) return;
    _isProcessingFrame = true;

    try {
      final inference = ref.read(inferenceServiceProvider);
      final inputImage = inference.inputImageFromCameraImage(
        image: image,
        camera: controller.description,
        deviceOrientation: controller.value.deviceOrientation,
      );
      if (inputImage == null) return;

      final recognized = await inference.recognizeInputImage(inputImage);
      if (!mounted || _found) return;

      final score = matchScore(recognized.text, widget.query);
      final hint = _updateHintState(recognized.text);
      setState(() {
        _lastSnippet = _truncate(recognized.text);
        _hint = hint;
      });

      if (score >= matchThreshold) {
        await _onFound(controller);
      }
    } catch (_) {
      // A single bad frame shouldn't kill the whole scan loop.
    } finally {
      _isProcessingFrame = false;
    }
  }

  /// Returns the current nudge to show (or null for none), based on how
  /// this frame's OCR reading compares to recent ones. Two independent
  /// timers run here: one for "same view for too long" (move ahead), one
  /// for "too little text to be books" (not a bookworld) — a frame can
  /// only be in one state at a time, so seeing real text always cancels
  /// the textless timer, and vice versa.
  String? _updateHintState(String recognizedText) {
    final normalized = normalizeForMatch(recognizedText);
    final now = DateTime.now();
    final hasEnoughText =
        normalized.split(' ').where((w) => w.length > 2).length >=
            minSignificantWordsForBookshelf;

    if (!hasEnoughText) {
      _stillSince = null;
      _stillAnchorText = null;
      _sparseTextSince ??= now;
      if (now.difference(_sparseTextSince!) >= notBookshelfDelay) {
        return 'Not in a bookworld';
      }
      return null;
    }

    _sparseTextSince = null;

    final similarity = jaccardSimilarity(normalized, _stillAnchorText ?? '');
    if (_stillSince == null || similarity < stillnessSimilarityThreshold) {
      // New-looking content in view — reset the stillness clock.
      _stillAnchorText = normalized;
      _stillSince = now;
      return null;
    }

    if (now.difference(_stillSince!) >= stillnessNudgeDelay) {
      return 'Move ahead';
    }
    return null;
  }


  Future<void> _onFound(CameraController controller) async {
    if (_found) return;
    setState(() => _found = true);
    await controller.stopImageStream();
    HapticFeedback.mediumImpact();
  }

  void _resume(CameraController controller) {
    setState(() {
      _found = false;
      _hint = null;
      _stillSince = null;
      _stillAnchorText = null;
      _sparseTextSince = null;
    });
    controller.startImageStream((image) => _onFrame(image, controller));
  }

  Future<void> _stopAndPop(CameraController controller) async {
    if (controller.value.isStreamingImages) {
      await controller.stopImageStream();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  String _truncate(String text) {
    final oneLine = text.replaceAll('\n', ' ').trim();
    return oneLine.length > 70 ? '${oneLine.substring(0, 70)}…' : oneLine;
  }

  @override
  Widget build(BuildContext context) {
    final cameraAsync = ref.watch(cameraControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: cameraAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Could not access the camera.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textOnNavy),
            ),
          ),
        ),
        data: (controller) {
          _startStreamIfNeeded(controller);

          return Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(controller),
              _Vignette(),
              SafeArea(
                child: Column(
                  children: [
                    _TopBar(
                      query: widget.query,
                      onClose: () => _stopAndPop(controller),
                    ),
                    const Spacer(),
                    if (!_found)
                      _ScanningIndicator(lastSnippet: _lastSnippet, hint: _hint),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
              if (_found)
                _FoundOverlay(
                  query: widget.query,
                  onKeepScanning: () => _resume(controller),
                  onDone: () => _stopAndPop(controller),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.1,
            colors: [
              Colors.transparent,
              AppColors.navyDeep.withValues(alpha: 0.55),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String query;
  final VoidCallback onClose;
  const _TopBar({required this.query, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          InkWell(
            onTap: onClose,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, color: AppColors.textOnNavy, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Looking for',
                  style: TextStyle(color: AppColors.goldMuted, fontSize: 12),
                ),
                Text(
                  query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textOnNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanningIndicator extends StatelessWidget {
  final String? lastSnippet;
  final String? hint;
  const _ScanningIndicator({this.lastSnippet, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: hint != null
                ? _HintBanner(key: ValueKey(hint), text: hint!)
                : const SizedBox.shrink(key: ValueKey('no-hint')),
          ),
          if (hint != null) const SizedBox(height: 14),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold),
              ),
              const SizedBox(width: 10),
              const Text(
                'Scanning shelf…',
                style: TextStyle(color: AppColors.textOnNavy, fontSize: 14),
              ),
            ],
          ),
          if (lastSnippet != null && lastSnippet!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Reading: "$lastSnippet"',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textOnNavy.withValues(alpha: 0.5),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nudge shown when the camera's been on the same-looking view too long
/// ("Move ahead") or when there's too little text to be books at all
/// ("Not in a bookworld"). Purely informational — scanning keeps running
/// underneath it either way.
class _HintBanner extends StatelessWidget {
  final String text;
  const _HintBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            text == 'Move ahead'
                ? Icons.arrow_forward_rounded
                : Icons.explore_off_outlined,
            color: AppColors.gold,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Delightful "found it" celebration — scales in with a spring curve,
/// paired with haptic feedback fired when the match is first detected.
class _FoundOverlay extends StatelessWidget {
  final String query;
  final VoidCallback onKeepScanning;
  final VoidCallback onDone;
  const _FoundOverlay({
    required this.query,
    required this.onKeepScanning,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.navyDeep.withValues(alpha: 0.85),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 550),
          curve: Curves.elasticOut,
          builder: (context, value, child) {
            return Transform.scale(scale: value.clamp(0, 1.15), child: child);
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, color: AppColors.navyDeep, size: 34),
                ),
                const SizedBox(height: 18),
                Text('Found it!', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  query,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onKeepScanning,
                        child: const Text('Keep Scanning'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onDone,
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}