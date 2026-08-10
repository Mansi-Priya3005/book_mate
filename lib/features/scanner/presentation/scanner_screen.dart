import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../shelf/data/shelf_repository.dart';
import '../../shelf/data/book.dart';
import '../data/book_lookup_service.dart';
import '../data/camera_service.dart';
import '../data/inference_service.dart';

/// Drives which overlay is shown over the camera preview.
enum _ScanState { idle, capturing, processing, result, noMatch, error }

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  _ScanState _state = _ScanState.idle;
  BookResult? _result;
  String? _errorMessage;
  bool _savingToShelf = false;

  @override
  void initState() {
    super.initState();
    // InferenceService.init() is effectively instant (no model file to
    // load for ML Kit), but still gate use behind it for API-safety.
    ref.read(inferenceServiceProvider).init();
  }

  Future<void> _capture(CameraController controller) async {
    if (_state != _ScanState.idle && _state != _ScanState.noMatch && _state != _ScanState.error) {
      return;
    }
    setState(() {
      _state = _ScanState.capturing;
      _errorMessage = null;
      _result = null;
    });

    try {
      final photo = await controller.takePicture();

      setState(() => _state = _ScanState.processing);

      final inference = ref.read(inferenceServiceProvider);
      final recognized = await inference.recognizeFromFile(photo.path);
      final query = inference.guessSearchQuery(recognized);

      if (query.trim().isEmpty) {
        setState(() {
          _state = _ScanState.noMatch;
          _errorMessage = "Couldn't find readable text on the cover.";
        });
        return;
      }

      final results = await ref.read(bookLookupServiceProvider).search(query);

      if (!mounted) return;

      if (results.isEmpty) {
        setState(() {
          _state = _ScanState.noMatch;
          _errorMessage = "No match found for \"$query\".";
        });
      } else {
        setState(() {
          _state = _ScanState.result;
          _result = results.first;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _ScanState.error;
        _errorMessage = 'Something went wrong while scanning. Try again.';
      });
    }
  }

  void _reset() {
    setState(() {
      _state = _ScanState.idle;
      _result = null;
      _errorMessage = null;
    });
  }

  Future<void> _addToShelf(BookResult result) async {
    setState(() => _savingToShelf = true);
    try {
      final db = await ref.read(shelfDatabaseProvider.future);
      await db.insertBook(Book.fromResult(result));
      ref.invalidate(shelfProvider);

      if (!mounted) return;
      // Return to the shelf so the user sees the book they just added,
      // rather than staying in the camera view.
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingToShelf = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this book. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraAsync = ref.watch(cameraControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: cameraAsync.when(
        loading: () => const _CenteredMessage(
          spinner: true,
          message: 'Starting camera…',
        ),
        error: (err, _) => _CenteredMessage(
          message: err is CameraException
              ? _friendlyCameraError(err)
              : 'Could not access the camera.',
          icon: Icons.no_photography_outlined,
        ),
        data: (controller) => Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(controller),
            const _Vignette(),
            SafeArea(
              child: Column(
                children: [
                  _ScannerTopBar(onClose: () => Navigator.maybePop(context)),
                  Expanded(
                    child: Center(
                      child: _ViewfinderFrame(
                        scanning: _state == _ScanState.processing,
                      ),
                    ),
                  ),
                  if (_errorMessage != null && _state != _ScanState.result)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
                      child: Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.goldMuted),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 36, top: 12),
                    child: _CaptureButton(
                      busy: _state == _ScanState.capturing || _state == _ScanState.processing,
                      onTap: (_state == _ScanState.idle ||
                              _state == _ScanState.noMatch ||
                              _state == _ScanState.error)
                          ? () => _capture(controller)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            if (_state == _ScanState.result && _result != null)
              _ResultSheet(
                result: _result!,
                saving: _savingToShelf,
                onDismiss: _reset,
                onAddToShelf: () => _addToShelf(_result!),
              ),
          ],
        ),
      ),
    );
  }

  String _friendlyCameraError(CameraException e) {
    switch (e.code) {
      case 'CameraAccessDenied':
      case 'cameraPermission':
        return 'Camera permission is required to scan books. Enable it in Settings.';
      default:
        return 'Could not start the camera (${e.code}).';
    }
  }
}

class _CenteredMessage extends StatelessWidget {
  final String message;
  final bool spinner;
  final IconData? icon;
  const _CenteredMessage({required this.message, this.spinner = false, this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (spinner)
              const CircularProgressIndicator(color: AppColors.gold)
            else if (icon != null)
              Icon(icon, color: AppColors.gold, size: 40),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textOnNavy),
            ),
          ],
        ),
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

class _ScannerTopBar extends StatelessWidget {
  final VoidCallback onClose;
  const _ScannerTopBar({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundIconButton(icon: Icons.close_rounded, onTap: onClose),
          const Text(
            'Scan a Book',
            style: TextStyle(
              color: AppColors.textOnNavy,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 40), // balances the close button
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.textOnNavy, size: 20),
      ),
    );
  }
}

class _ViewfinderFrame extends StatelessWidget {
  final bool scanning;
  const _ViewfinderFrame({required this.scanning});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.68, // book-cover proportions
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
              ),
            ),
            for (final alignment in [
              Alignment.topLeft,
              Alignment.topRight,
              Alignment.bottomLeft,
              Alignment.bottomRight,
            ])
              Align(
                alignment: alignment,
                child: _CornerBracket(alignment: alignment),
              ),
            if (scanning)
              Positioned.fill(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.gold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Reading cover…',
                        style: TextStyle(color: AppColors.textOnNavy),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CornerBracket extends StatelessWidget {
  final Alignment alignment;
  const _CornerBracket({required this.alignment});

  @override
  Widget build(BuildContext context) {
    final isTop = alignment.y < 0;
    final isLeft = alignment.x < 0;
    return SizedBox(
      width: 28,
      height: 28,
      child: CustomPaint(
        painter: _BracketPainter(color: AppColors.gold, top: isTop, left: isLeft),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  final Color color;
  final bool top;
  final bool left;
  _BracketPainter({required this.color, required this.top, required this.left});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final double x = left ? 0 : size.width;
    final double y = top ? 0 : size.height;
    final double hDir = left ? 1 : -1;
    final double vDir = top ? 1 : -1;

    canvas.drawLine(Offset(x, y), Offset(x + hDir * size.width, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + vDir * size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _BracketPainter oldDelegate) => false;
}

class _CaptureButton extends StatelessWidget {
  final bool busy;
  final VoidCallback? onTap;
  const _CaptureButton({required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.textOnNavy, width: 3),
        ),
        padding: const EdgeInsets.all(4),
        child: busy
            ? const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.textOnNavy,
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active
                      ? AppColors.textOnNavy
                      : AppColors.textOnNavy.withValues(alpha: 0.4),
                ),
              ),
      ),
    );
  }
}

/// Bottom sheet shown once OCR + Google Books lookup returns a match.
class _ResultSheet extends StatelessWidget {
  final BookResult result;
  final bool saving;
  final VoidCallback onDismiss;
  final VoidCallback onAddToShelf;
  const _ResultSheet({
    required this.result,
    required this.saving,
    required this.onDismiss,
    required this.onAddToShelf,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.hairline),
          boxShadow: AppTheme.softShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text('Match found', style: theme.textTheme.labelMedium),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 48,
                    height: 68,
                    color: AppColors.surfaceMuted,
                    child: result.thumbnailUrl != null
                        ? Image.network(result.thumbnailUrl!, fit: BoxFit.cover)
                        : const Icon(Icons.menu_book_rounded, color: AppColors.gold),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(result.title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(result.authors, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: saving ? null : onDismiss,
                    child: const Text('Scan Again'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: saving ? null : onAddToShelf,
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textOnNavy,
                            ),
                          )
                        : const Text('Add to Shelf'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
