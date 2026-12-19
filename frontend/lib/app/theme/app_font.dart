enum AppFont {
  vazirmatn('Vazirmatn'),
  peyda('Peyda');

  const AppFont(this.family);
  final String family;

  static AppFont fromFamily(String? family) => values.firstWhere(
    (font) => font.family == family,
    orElse: () => vazirmatn,
  );
}
