class Sermon {
  const Sermon({
    required this.n,
    required this.title,
    required this.ext,
    required this.sizeBytes,
  });

  final int n;
  final String title;
  final String ext;

  /// Exact size of the bundled audio file (checked whenever extracted).
  final int sizeBytes;

  String get fileName => '$n.$ext';
  String get assetPath => 'assets/audio/$n.$ext';
}
