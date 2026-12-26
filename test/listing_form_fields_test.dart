import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/data/turkey_cities.dart';
import 'package:vidsell/features/new_listing/widgets/listing_price_section.dart';

void main() {
  test('Turkish province catalog contains 81 searchable unique cities', () {
    expect(turkeyCities, hasLength(81));
    expect(turkeyCities.toSet(), hasLength(81));
    expect(turkeyCities, contains('İstanbul'));
    expect(turkeyCities, contains('İzmir'));
    expect(turkeyCities, contains('Şanlıurfa'));
    expect(normalizeTurkishCity('ISTANBUL'), normalizeTurkishCity('İstanbul'));
    expect(normalizeTurkishCity('IGDIR'), normalizeTurkishCity('Iğdır'));
    expect(
      normalizeTurkishCity('SANLIURFA'),
      normalizeTurkishCity('Şanlıurfa'),
    );
  });

  test(
    'listing price accepts one decimal separator and parses Turkish comma',
    () {
      const formatter = ListingPriceInputFormatter();
      const oldValue = TextEditingValue(text: '12');

      final validValue = formatter.formatEditUpdate(
        oldValue,
        const TextEditingValue(text: '12,50'),
      );
      final duplicateSeparator = formatter.formatEditUpdate(
        validValue,
        const TextEditingValue(text: '12,5.0'),
      );
      final invalidCharacter = formatter.formatEditUpdate(
        oldValue,
        const TextEditingValue(text: '12a'),
      );

      expect(validValue.text, '12,50');
      expect(duplicateSeparator.text, '12,50');
      expect(invalidCharacter.text, '12');
      expect(parseListingPrice(validValue.text), 12.5);
      expect(parseListingPrice('0'), 0);
      expect(parseListingPrice('abc'), isNull);
    },
  );
}
