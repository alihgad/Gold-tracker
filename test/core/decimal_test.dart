import 'package:flutter_test/flutter_test.dart';
import 'package:gold_tracker/core/decimal.dart';

void main() {
  test('localized weights and prices match ASCII exactly', () {
    for (final weight in [' 1.125 ', '١٫١٢٥', '۱٫۱۲۵']) {
      expect(parseAmount(weight, decimals: 3), 1125);
    }
    for (final price in ['6000.01', '٦٠٠٠٫٠١', '۶۰۰۰٫۰۱']) {
      expect(parseAmount(price, decimals: 2), 600001);
    }
  });

  test('rejects characters and precision outside the decimal grammar', () {
    for (final input in [
      '',
      '+1',
      '-1',
      '−١',
      '1e3',
      '1,000',
      '١٬٠٠٠',
      '1 2',
      '1\n2',
      '.1',
      '1.',
      '1٫2.3',
      '1.001',
    ]) {
      expect(
        () => parseAmount(input, decimals: 2),
        throwsFormatException,
        reason: input,
      );
    }
    expect(() => parseAmount('1.0001', decimals: 3), throwsFormatException);
    expect(
      () => parseAmount('0' * 32 + '1', decimals: 2),
      throwsFormatException,
    );
  });

  test('enforces exact positive bounds at both scales', () {
    expect(parseAmount('90071992547409.91', decimals: 2), maxAmount);
    expect(parseAmount('9007199254740.991', decimals: 3), maxAmount);
    expect(
      () => parseAmount('90071992547409.92', decimals: 2),
      throwsRangeError,
    );
    expect(
      () => parseAmount('9007199254740.992', decimals: 3),
      throwsRangeError,
    );
    expect(() => parseAmount('٠٫٠٠', decimals: 2), throwsRangeError);
  });

  test('uses wide intermediates and rounds ties away from zero', () {
    expect(roundedProduct(maxAmount, maxAmount, maxAmount), maxAmount);
    expect(roundedProduct(-1, 10000, 32), -313);
    expect(roundedProduct(1, 1, 3), 0);
    expect(() => roundedProduct(maxAmount, 2, 1), throwsRangeError);
  });
}
