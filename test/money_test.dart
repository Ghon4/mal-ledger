import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('AED parses to fils (2 dp)', () {
    expect(Money.parse(Currency.aed, '1200.00').minorUnits, 120000);
    expect(Money.parse(Currency.aed, '25.00').toString(), '25.00');
  });

  test('BHD parses to fils (3 dp)', () {
    expect(Money.parse(Currency.bhd, '10.000').minorUnits, 10000);
    expect(Money.parse(Currency.bhd, '3.334').toString(), '3.334');
  });

  test('addition stays in minor units', () {
    final a = Money.parse(Currency.aed, '250.00');
    final b = Money.parse(Currency.aed, '400.00');
    expect((a + b).toString(), '650.00');
  });
}
