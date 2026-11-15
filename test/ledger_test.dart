import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('append-only credit/debit yields Day-1 balance 250.00', () {
    final ledger = Ledger()
      ..registerAccount('ACC-001', Currency.aed);
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.credit,
      amount: Money.parse(Currency.aed, '1200.00'),
      bookingDay: 1,
      valueDate: 1,
    );
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '950.00'),
      bookingDay: 1,
      valueDate: 1,
    );
    expect(ledger.balance('ACC-001', asOfDay: 1).toString(), '250.00');
  });
}
