/// Text-matching for the "Find on Shelf" live-scan feature.
///
/// Deliberately dependency-free (no camera, no ML Kit types) so the
/// matching logic itself is easy to reason about and test in isolation
/// from the OCR/camera plumbing that feeds it.
library;

/// Lowercases, strips punctuation, and collapses whitespace so OCR noise
/// (stray punctuation, inconsistent casing) doesn't affect matching.
String normalizeForMatch(String input) {
  final lower = input.toLowerCase();
  final stripped = lower.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
  return stripped.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Fraction (0.0–1.0) of [query]'s significant words found anywhere in
/// [recognizedText], regardless of order.
///
/// Loose by design: a live camera sweeping across a shelf produces noisy,
/// partial OCR (blur, odd angles, only part of a spine in frame at a given
/// moment), so requiring an exact phrase match would almost never fire.
/// Words of length <= 2 are ignored — short tokens ("a", "of", stray
/// single letters from OCR misreads) are unreliable signal either way.
double matchScore(String recognizedText, String query) {
  final haystack = normalizeForMatch(recognizedText);
  final queryWords = _significantWords(normalizeForMatch(query));
  if (queryWords.isEmpty) return 0;

  final matched = queryWords.where((w) => haystack.contains(w)).length;
  return matched / queryWords.length;
}

/// "Most key words, any order" — a majority (>60%) of the query's
/// significant words need to show up for this to count as found.
const matchThreshold = 0.6;

/// Words of length <= 2 dropped, as in [matchScore] — short tokens are
/// unreliable signal whether they're query words or OCR noise.
Set<String> _significantWords(String normalizedText) {
  return normalizedText.split(' ').where((w) => w.length > 2).toSet();
}

/// How much word-overlap two OCR readings share, 0.0 (nothing in common)
/// to 1.0 (identical word sets). Used as a proxy for "the camera is still
/// looking at the same section of shelf" — exact-text equality is too
/// strict since OCR has small frame-to-frame jitter even when nothing
/// physically moves.
double jaccardSimilarity(String normalizedA, String normalizedB) {
  final a = _significantWords(normalizedA);
  final b = _significantWords(normalizedB);
  if (a.isEmpty && b.isEmpty) return 1.0;
  if (a.isEmpty || b.isEmpty) return 0.0;
  return a.intersection(b).length / a.union(b).length;
}

/// Two readings count as "the same view" above this overlap.
const stillnessSimilarityThreshold = 0.55;

/// Below this many significant words, a frame is treated as "not really
/// showing book text" rather than just a hard-to-read spine.
const minSignificantWordsForBookshelf = 3;

/// How long the same-looking view has to persist before nudging the user
/// to move the camera to a new section.
const stillnessNudgeDelay = Duration(seconds: 10);

/// How long a sparse/textless view has to persist before assuming the
/// camera isn't pointed at books at all.
const notBookshelfDelay = Duration(seconds: 5);
