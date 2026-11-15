import 'currency.dart';
import 'entry.dart';
import 'money.dart';

/// Append-only in-memory ledger for one or more accounts.
final class Ledger {
  Ledger({Map<String, Currency>? accountCurrencies})
      : _currencies = Map<String, Currency>.from(accountCurrencies ?? const {});

  final List<LedgerEntry> _entries = <LedgerEntry>[];
  final Map<String, Currency> _currencies;
  int _seq = 0;

  List<LedgerEntry> get entries => List.unmodifiable(_entries);

  Currency currencyOf(String accountId) {
    final c = _currencies[accountId];
    if (c == null) {
      throw StateError('Unknown account: $accountId');
    }
    return c;
  }

  void registerAccount(String accountId, Currency currency) {
    if (_currencies.containsKey(accountId) &&
        _currencies[accountId] != currency) {
      throw StateError('Account $accountId already registered');
    }
    _currencies[accountId] = currency;
  }

  String _nextId(String prefix) {
    _seq += 1;
    return '$prefix-$_seq';
  }

  /// Append [entry]. Rejects mutation of prior rows by only allowing add.
  LedgerEntry append(LedgerEntry entry) {
    if (_entries.any((e) => e.id == entry.id)) {
      throw StateError('Duplicate entry id ${entry.id}');
    }
    final currency = currencyOf(entry.accountId);
    if (entry.amount.currency != currency) {
      throw ArgumentError(
        'Entry currency ${entry.amount.currency.code} != account $currency',
      );
    }
    _entries.add(entry);
    return entry;
  }

  LedgerEntry post({
    required String accountId,
    required EntryType type,
    required Money amount,
    required int bookingDay,
    required int valueDate,
    String? linkedEntryId,
    String? authId,
    String? note,
    String? idPrefix,
  }) {
    return append(
      LedgerEntry(
        id: _nextId(idPrefix ?? type.name),
        accountId: accountId,
        type: type,
        amount: amount,
        bookingDay: bookingDay,
        valueDate: valueDate,
        linkedEntryId: linkedEntryId,
        authId: authId,
        note: note,
      ),
    );
  }

  /// Ledger balance: sum of entries with [valueDate] ≤ [asOfDay].
  Money balance(String accountId, {required int asOfDay}) {
    final currency = currencyOf(accountId);
    var sum = 0;
    for (final e in _entries) {
      if (e.accountId != accountId) continue;
      if (e.valueDate > asOfDay) continue;
      sum += e.amount.minorUnits;
    }
    return Money.fromMinor(currency, sum);
  }

  Iterable<LedgerEntry> entriesFor(
    String accountId, {
    int? valueDateOnOrBefore,
    EntryType? type,
  }) sync* {
    for (final e in _entries) {
      if (e.accountId != accountId) continue;
      if (valueDateOnOrBefore != null && e.valueDate > valueDateOnOrBefore) {
        continue;
      }
      if (type != null && e.type != type) continue;
      yield e;
    }
  }

  LedgerEntry? findById(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Append-only reversal: opposite signed amount, same value_date, link to original.
  LedgerEntry reverseEntry({
    required String originalId,
    required int bookingDay,
  }) {
    final original = findById(originalId);
    if (original == null) {
      throw StateError('Cannot reverse missing entry $originalId');
    }
    return post(
      accountId: original.accountId,
      type: EntryType.reversal,
      amount: -original.amount,
      bookingDay: bookingDay,
      valueDate: original.valueDate,
      linkedEntryId: original.id,
      note: 'reversal of ${original.id}',
      idPrefix: 'rev',
    );
  }
}
