const maxAmount = 9007199254740991;

int bounded(BigInt n) {
  if (n.abs() > BigInt.from(maxAmount)) throw RangeError('overflow');
  return n.toInt();
}

int positive(int value) {
  if (value <= 0 || value > maxAmount) throw RangeError('amount');
  return value;
}

int parseAmount(String text, {required int decimals}) {
  if (decimals != 2 && decimals != 3) throw ArgumentError('precision');
  final s = text.trim();
  if (s.length > 32) throw const FormatException();
  final normalized = String.fromCharCodes(
    s.codeUnits.map((c) {
      for (final zero in [0x660, 0x6f0]) {
        if (c >= zero && c < zero + 10) return c - zero + 48;
      }
      return c == 0x66b ? 46 : c;
    }),
  );
  if (!RegExp(r'^[0-9]+(?:\.[0-9]+)?$').hasMatch(normalized)) {
    throw const FormatException();
  }
  final parts = normalized.split('.');
  final fraction = parts.length == 1 ? '' : parts.last;
  if (fraction.length > decimals) throw const FormatException();
  return positive(
    bounded(BigInt.parse(parts.first + fraction.padRight(decimals, '0'))),
  );
}

int roundedProduct(int a, int b, int divisor) {
  final n = BigInt.from(a) * BigInt.from(b);
  final d = BigInt.from(positive(divisor));
  final value = (n.abs() + d ~/ BigInt.two) ~/ d;
  return bounded(n.isNegative ? -value : value);
}
