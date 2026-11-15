import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('E9 reverses E7 and fee reversals restore net Day2', () {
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
    final e7 = ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '620.00'),
      bookingDay: 5,
      valueDate: 2,
    );
    final close = DayClose(ledger);
    close.recomputePastDayFees(
      accountId: 'ACC-001',
      valueDate: 2,
      bookingDay: 5,
    );
    close.assessOverdraftFee(accountId: 'ACC-001', day: 5, bookingDay: 5);

    ledger.reverseEntry(originalId: e7.id, bookingDay: 6);
    close.recomputeFeesInRange(
      accountId: 'ACC-001',
      fromDay: 2,
      throughDay: 5, // bookingDay 6 - 1: past closed days only
      bookingDay: 6,
    );
    close.assessOverdraftFee(accountId: 'ACC-001', day: 6, bookingDay: 6);

    expect(ledger.balance('ACC-001', asOfDay: 2).toString(), '250.00');
    expect(ledger.balance('ACC-001', asOfDay: 4).toString(), '465.00');
    expect(ledger.balance('ACC-001', asOfDay: 5).toString(), '465.00');
    // History retained.
    expect(
      ledger.entries.where((e) => e.type == EntryType.overdraftFee).length,
      greaterThanOrEqualTo(3),
    );
    expect(
      ledger.entries
          .where((e) => e.type == EntryType.overdraftFeeReversal)
          .length,
      greaterThanOrEqualTo(3),
    );
  });
}
