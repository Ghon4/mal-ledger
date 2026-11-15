import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('BHD 10.000 splits to 3.334 + 3.333 + 3.333', () {
    expect(bhdTenIntoThreeStrings(), ['3.334', '3.333', '3.333']);
    final sum = splitEqualInstalments(Money.parse(Currency.bhd, '10.000'), 3)
        .fold<int>(0, (a, m) => a + m.minorUnits);
    expect(sum, 10000);
  });
}
