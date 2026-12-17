enum TripPriceError { required, format, negative, tooLarge }

RegExp _pricePattern(String grouping, String decimal) => RegExp(
  '^([0-9]{1,3}(?:$grouping[0-9]{3})+|[0-9]+)'
  '(?:$decimal([0-9]{1,2}))?\$',
);

final _englishPrice = _pricePattern(',', r'\.');
final _frenchPrice = _pricePattern('[ \u00a0\u202f]', '[,.]');
final _arabicPrice = _pricePattern('٬', '٫');
final _arabicDigits = RegExp('[٠-٩۰-۹]');
final _leadingZeros = RegExp(r'^0+(?=[0-9])');
final _groupSeparators = RegExp('[,٬ \u00a0\u202f]');

/// Validates the entire input before removing any grouping separators.
/// The canonical result matches NUMERIC(12, 2) without using floating point.
({String? amount, TripPriceError? error}) parseTripPrice(
  String input,
  String languageCode,
) {
  var value = input.trim();
  if (value.isEmpty) return (amount: null, error: TripPriceError.required);
  if (value.startsWith('-') || value.startsWith('−')) {
    return (amount: null, error: TripPriceError.negative);
  }
  if (languageCode == 'ar') {
    value = value.replaceAllMapped(_arabicDigits, (match) {
      final digit = match[0]!.codeUnitAt(0);
      final zero = digit >= 0x06f0 ? 0x06f0 : 0x0660;
      return '${digit - zero}';
    });
  }
  final match = switch (languageCode) {
    'fr' => _frenchPrice.firstMatch(value),
    'ar' => _arabicPrice.firstMatch(value) ?? _englishPrice.firstMatch(value),
    _ => _englishPrice.firstMatch(value),
  };
  if (match == null) return (amount: null, error: TripPriceError.format);

  final whole = match[1]!
      .replaceAll(_groupSeparators, '')
      .replaceFirst(_leadingZeros, '');
  if (whole.length > 10) return (amount: null, error: TripPriceError.tooLarge);

  final fraction = (match[2] ?? '').padRight(2, '0');
  return (amount: '$whole.$fraction', error: null);
}
