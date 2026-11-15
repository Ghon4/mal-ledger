import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('package exports Money', () {
    expect(Money.zero(Currency.aed).isZero, isTrue);
  });
}
