import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/agency/agency_trip_price.dart';

void main() {
  for (final (language, input, amount) in [
    ('en', '1500', '1500.00'),
    ('en', '1500.50', '1500.50'),
    ('en', '1,500.50', '1500.50'),
    ('en', '1,500', '1500.00'),
    ('en', '0', '0.00'),
    ('en', '000.01', '0.01'),
    ('en', '9,999,999,999.99', '9999999999.99'),
    ('fr', '1500', '1500.00'),
    ('fr', '1500,50', '1500.50'),
    ('fr', '1500.50', '1500.50'),
    ('fr', '1 500,50', '1500.50'),
    ('fr', '\u00a01\u00a0500,5\u00a0', '1500.50'),
    ('fr', ' \t1\u202f500,50\n', '1500.50'),
    ('fr', '1\u202f500', '1500.00'),
    ('ar', '١٥٠٠', '1500.00'),
    ('ar', '١٥٠٠٫٥٠', '1500.50'),
    ('ar', '١٬٥٠٠٫٥٠', '1500.50'),
    ('ar', '۱۵۰۰٫۵۰', '1500.50'),
    ('ar', '1,500.50', '1500.50'),
  ]) {
    test('$language accepts "$input" as $amount', () {
      expect(parseTripPrice(input, language), (amount: amount, error: null));
    });
  }

  for (final (language, input, error) in [
    ('en', '', TripPriceError.required),
    ('fr', ' \u00a0\t', TripPriceError.required),
    ('en', 'one hundred', TripPriceError.format),
    ('en', 'NaN', TripPriceError.format),
    ('en', 'Infinity', TripPriceError.format),
    ('en', '1e3', TripPriceError.format),
    ('en', '+1500.50', TripPriceError.format),
    ('en', '1500.', TripPriceError.format),
    ('en', '.50', TripPriceError.format),
    ('en', '1500.50 DZD', TripPriceError.format),
    ('en', '1500,50', TripPriceError.format),
    ('en', '15,00.50', TripPriceError.format),
    ('fr', '1500,5,0', TripPriceError.format),
    ('fr', '1500.5,0', TripPriceError.format),
    ('fr', '1  500,50', TripPriceError.format),
    ('fr', '1\t500,50', TripPriceError.format),
    ('fr', '15 00,50', TripPriceError.format),
    ('fr', '1,500.50', TripPriceError.format),
    ('fr', '1,500', TripPriceError.format),
    ('fr', '1.500', TripPriceError.format),
    ('fr', '1500,501', TripPriceError.format),
    ('fr', '1500,500', TripPriceError.format),
    ('ar', '١٬٥٠٠.٥٠', TripPriceError.format),
    ('ar', '١,٥٠٠٫٥٠', TripPriceError.format),
    ('ar', '١٥٠٠،٥٠', TripPriceError.format),
    ('ar', '١٥٠٠٫٥٠١', TripPriceError.format),
    ('en', '-0.01', TripPriceError.negative),
    ('ar', '−١', TripPriceError.negative),
    ('en', '10000000000.00', TripPriceError.tooLarge),
    ('fr', '10 000 000 000,00', TripPriceError.tooLarge),
    ('en', '9999999999999999999999999999999999', TripPriceError.tooLarge),
  ]) {
    test('$language rejects "$input" with $error', () {
      expect(parseTripPrice(input, language), (amount: null, error: error));
    });
  }
}
