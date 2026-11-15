import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('fee reversal when day becomes non-negative', () {
    expect(kFeeReversalEnabled, isTrue);
    final ledger = Ledger()..registerAccount('ACC-001', Currency.aed);
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.debit,
      amount: -Money.parse(Currency.aed, '50.00'),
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

    // Correcting credit same value day.
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.credit,
      amount: Money.parse(Currency.aed, '100.00'),
      bookingDay: 2,
      valueDate: 1,
    );
    final rev = close.maybeReverseFee(
      accountId: 'ACC-001',
      day: 1,
      bookingDay: 2,
    );
    expect(rev, isNotNull);
    expect(rev!.type, EntryType.overdraftFeeReversal);
    expect(rev.linkedEntryId, fee!.id);
    expect(close.closingBalance('ACC-001', 1).toString(), '50.00');
  });
}
