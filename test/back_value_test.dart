import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('E7-style back-value: Day2 before fee -370; fees on Day2 and Day4', () {
    final ledger = Ledger()..registerAccount('ACC-001', Currency.aed);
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
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.credit,
      amount: Money.parse(Currency.aed, '400.00'),
      bookingDay: 3,
      valueDate: 3,
    );
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '185.00'),
      bookingDay: 4,
      valueDate: 4,
    );
    // E7 back-valued debit.
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '620.00'),
      bookingDay: 5,
      valueDate: 2,
    );

    final close = DayClose(ledger);
    expect(close.closingBeforeNewFee('ACC-001', 2).toString(), '-370.00');

    final fees = close.recomputePastDayFees(
      accountId: 'ACC-001',
      valueDate: 2,
      bookingDay: 5,
    );
    expect(fees.length, 2); // Day 2 and Day 4; Day 3 is +5.00
    expect(close.closingBalance('ACC-001', 2).toString(), '-395.00');
    expect(close.closingBalance('ACC-001', 3).toString(), '5.00');
    expect(close.closingBalance('ACC-001', 4).toString(), '-205.00');
  });
}
