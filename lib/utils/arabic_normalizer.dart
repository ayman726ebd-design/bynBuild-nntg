class ArabicNormalizer {
  ArabicNormalizer._();

  static final RegExp _tashkeelAndTatweel = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final RegExp _alefVariants = RegExp(r'[أإآٱ]');
  static final RegExp _multiSpace = RegExp(r'\s+');

  static String normalize(String input) {
    return input
        .replaceAll(_tashkeelAndTatweel, '')
        .replaceAll(_alefVariants, 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(_multiSpace, ' ')
        .trim()
        .toLowerCase();
  }
}
