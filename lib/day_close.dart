import 'currency.dart';
import 'entry.dart';
import 'ledger.dart';
import 'money.dart';
import 'policy.dart';

/// Day-close fee assessment (overdraft).
///
/// Closing ledger for [day] = sum of entries with value_date ≤ day.
/// At most one unreversed overdraft fee per account per value day.
final class DayClose {
  DayClose(this.ledger);

  final Ledger ledger;

  /// Unreversed fee entry for this value day, if any.
  LedgerEntry? openFee(String accountId, int day) {
    final fees = ledger.entries.where(
      (e) =>
          e.accountId == accountId &&
          e.valueDate == day &&
          e.type == EntryType.overdraftFee,
    );
    for (final f in fees) {
      final reversed = ledger.entries.any(
        (e) =>
            e.type == EntryType.overdraftFeeReversal &&
            e.linkedEntryId == f.id,
      );
      if (!reversed) return f;
    }
    return null;
  }

  Money closingBalance(String accountId, int day) =>
      ledger.balance(accountId, asOfDay: day);

  /// Closing excluding fees/reversals booked *on* [day] (for pre-fee checks).
  Money closingBeforeNewFee(String accountId, int day) {
    final currency = ledger.currencyOf(accountId);
    var sum = 0;
    for (final e in ledger.entries) {
      if (e.accountId != accountId) continue;
      if (e.valueDate > day) continue;
      if (e.valueDate == day &&
          (e.type == EntryType.overdraftFee ||
              e.type == EntryType.overdraftFeeReversal)) {
        continue;
      }
      sum += e.amount.minorUnits;
    }
    return Money.fromMinor(currency, sum);
  }

  /// If pre-fee closing is negative and no open fee, book overdraft fee.
  LedgerEntry? assessOverdraftFee({
    required String accountId,
    required int day,
    required int bookingDay,
  }) {
    if (openFee(accountId, day) != null) return null;
    final before = closingBeforeNewFee(accountId, day);
    if (!before.isNegative) return null;

    final currency = ledger.currencyOf(accountId);
    if (currency != Currency.aed) {
      throw StateError('No overdraft fee configured for ${currency.code}');
    }

    return ledger.post(
      accountId: accountId,
      type: EntryType.overdraftFee,
      amount: -kAedOverdraftFee,
      bookingDay: bookingDay,
      valueDate: day,
      note: 'overdraft fee',
      idPrefix: 'odfee',
    );
  }

  /// After a back-valued posting with [valueDate], re-evaluate fees for every
  /// already-closed day from [valueDate] through [bookingDay] - 1.
  /// The current booking day's fee is assessed separately at end-of-day.
  List<LedgerEntry> recomputePastDayFees({
    required String accountId,
    required int valueDate,
    required int bookingDay,
  }) {
    final booked = <LedgerEntry>[];
    final lastClosed = bookingDay - 1;
    for (var day = valueDate; day <= lastClosed; day++) {
      final fee = assessOverdraftFee(
        accountId: accountId,
        day: day,
        bookingDay: bookingDay,
      );
      if (fee != null) booked.add(fee);
      if (kFeeReversalEnabled) {
        final rev = maybeReverseFee(
          accountId: accountId,
          day: day,
          bookingDay: bookingDay,
        );
        if (rev != null) booked.add(rev);
      }
    }
    return booked;
  }

  /// If [kFeeReversalEnabled] and day is no longer negative (pre-fee sense
  /// after prior fees on earlier days, using full closing including open fee
  /// would stay negative) — use closing *as if* we reverse: pre-fee closing
  /// non-negative while an open fee exists → append fee reversal.
  LedgerEntry? maybeReverseFee({
    required String accountId,
    required int day,
    required int bookingDay,
  }) {
    if (!kFeeReversalEnabled) return null;
    final fee = openFee(accountId, day);
    if (fee == null) return null;
    final before = closingBeforeNewFee(accountId, day);
    if (before.isNegative) return null;
    return ledger.post(
      accountId: accountId,
      type: EntryType.overdraftFeeReversal,
      amount: -fee.amount, // fee.amount is negative; reversal is credit
      bookingDay: bookingDay,
      valueDate: day,
      linkedEntryId: fee.id,
      note: 'overdraft fee reversal',
      idPrefix: 'odfeerev',
    );
  }

  /// Full re-eval from [fromDay] through [throughDay] inclusive: fees then
  /// optional reversals, in day order (fees affect later closings).
  List<LedgerEntry> recomputeFeesInRange({
    required String accountId,
    required int fromDay,
    required int throughDay,
    required int bookingDay,
  }) {
    final booked = <LedgerEntry>[];
    for (var day = fromDay; day <= throughDay; day++) {
      final fee = assessOverdraftFee(
        accountId: accountId,
        day: day,
        bookingDay: bookingDay,
      );
      if (fee != null) booked.add(fee);
      if (kFeeReversalEnabled) {
        final rev = maybeReverseFee(
          accountId: accountId,
          day: day,
          bookingDay: bookingDay,
        );
        if (rev != null) booked.add(rev);
      }
    }
    return booked;
  }
}
