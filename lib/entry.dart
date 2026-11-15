import 'money.dart';

/// Kinds of append-only ledger postings.
enum EntryType {
  credit,
  debit,
  overdraftFee,
  overdraftFeeReversal,
  reversal,
  interest,
  instalment,
}

/// One immutable ledger line. Never mutated after append.
final class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.accountId,
    required this.type,
    required this.amount,
    required this.bookingDay,
    required this.valueDate,
    this.linkedEntryId,
    this.authId,
    this.note,
  });

  final String id;
  final String accountId;
  final EntryType type;

  /// Signed: credits/interest/fee-reversals positive; debits/fees negative.
  final Money amount;
  final int bookingDay;
  final int valueDate;
  final String? linkedEntryId;
  final String? authId;
  final String? note;
}
