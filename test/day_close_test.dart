import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('negative closing books AED 25.00 overdraft fee', () {
    final ledger = Ledger()..registerAccount('ACC-001', Currency.aed);
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '10.00'),
      bookingDay: 1,
      valueDate: 1,
    );
    final close = DayClose(ledger);
    final fee = close.assessOverdraftFee(
      accountId: 'ACC-001',
      day: 1,
      bookingDay: 1,
    );
    expect(fee, isNotNull);
    expect(fee!.amount.toString(), '-25.00');
    expect(close.closingBalance('ACC-001', 1).toString(), '-35.00');
    // Second assess is a no-op.
    expect(
      close.assessOverdraftFee(accountId: 'ACC-001', day: 1, bookingDay: 1),
      isNull,
    );
  });
}
