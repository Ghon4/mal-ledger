import 'entry.dart';
import 'ledger.dart';
import 'money.dart';

enum AuthorizationStatus {
  active,
  settled,
  declined,
  openAtWindowEnd,
}

/// Card-style authorization hold. Holds affect available, never ledger.
final class Authorization {
  Authorization({
    required this.id,
    required this.accountId,
    required this.holdAmount,
    required this.bookingDay,
    required this.valueDate,
    required this.status,
  });

  final String id;
  final String accountId;
  final Money holdAmount;
  final int bookingDay;
  final int valueDate;
  AuthorizationStatus status;
  Money? settledAmount;
}

final class AuthorizationBook {
  final Map<String, Authorization> _byId = {};
  final List<String> errors = <String>[];

  Map<String, Authorization> get all => Map.unmodifiable(_byId);

  Authorization? operator [](String id) => _byId[id];

  Money activeHoldTotal(Ledger ledger, String accountId) {
    var holdMinor = 0;
    for (final a in _byId.values) {
      if (a.accountId != accountId) continue;
      if (a.status != AuthorizationStatus.active) continue;
      holdMinor += a.holdAmount.minorUnits;
    }
    return Money.fromMinor(ledger.currencyOf(accountId), holdMinor);
  }

  /// Available = ledger balance − active holds.
  Money available(Ledger ledger, String accountId, {required int asOfDay}) {
    final ledgerBal = ledger.balance(accountId, asOfDay: asOfDay);
    final holds = activeHoldTotal(ledger, accountId);
    return Money.fromMinor(
      ledger.currencyOf(accountId),
      ledgerBal.minorUnits - holds.minorUnits,
    );
  }

  /// Approve only if available after hold ≥ 0.
  Authorization requestHold({
    required Ledger ledger,
    required String authId,
    required String accountId,
    required Money holdAmount,
    required int bookingDay,
    required int valueDate,
  }) {
    if (_byId.containsKey(authId)) {
      throw StateError('Authorization $authId already exists');
    }
    if (holdAmount.currency != ledger.currencyOf(accountId)) {
      throw ArgumentError('Hold currency mismatch for $accountId');
    }
    final avail = available(ledger, accountId, asOfDay: bookingDay);
    final afterMinor = avail.minorUnits - holdAmount.minorUnits;
    if (afterMinor < 0) {
      final declined = Authorization(
        id: authId,
        accountId: accountId,
        holdAmount: holdAmount,
        bookingDay: bookingDay,
        valueDate: valueDate,
        status: AuthorizationStatus.declined,
      );
      _byId[authId] = declined;
      return declined;
    }
    final approved = Authorization(
      id: authId,
      accountId: accountId,
      holdAmount: holdAmount,
      bookingDay: bookingDay,
      valueDate: valueDate,
      status: AuthorizationStatus.active,
    );
    _byId[authId] = approved;
    return approved;
  }

  /// Partial settlement: debit [settleAmount] on the ledger, release remaining hold.
  /// Unknown auth id: reject, log error, no ledger entry.
  Authorization? settle({
    required Ledger ledger,
    required String authId,
    required Money settleAmount,
    required int bookingDay,
    required int valueDate,
  }) {
    final auth = _byId[authId];
    if (auth == null) {
      errors.add(
        'SETTLEMENT rejected: unknown authorization id "$authId" '
        'for ${settleAmount.toString()} ${settleAmount.currency.code}',
      );
      return null;
    }
    if (auth.status != AuthorizationStatus.active) {
      errors.add(
        'SETTLEMENT rejected: authorization $authId is ${auth.status.name}',
      );
      return null;
    }
    if (settleAmount.currency != auth.holdAmount.currency) {
      throw ArgumentError('Settlement currency mismatch');
    }
    if (settleAmount.minorUnits <= 0) {
      throw ArgumentError('Settlement amount must be positive');
    }
    if (settleAmount.minorUnits > auth.holdAmount.minorUnits) {
      throw ArgumentError('Settlement exceeds hold');
    }
    ledger.post(
      accountId: auth.accountId,
      type: EntryType.debit,
      amount: -settleAmount,
      bookingDay: bookingDay,
      valueDate: valueDate,
      authId: authId,
      note: 'settlement',
      idPrefix: 'settle',
    );
    auth.settledAmount = settleAmount;
    auth.status = AuthorizationStatus.settled;
    return auth;
  }

  void markOpenAtWindowEnd() {
    for (final a in _byId.values) {
      if (a.status == AuthorizationStatus.active) {
        a.status = AuthorizationStatus.openAtWindowEnd;
      }
    }
  }

  String describe(Authorization a) =>
      '${a.id}:${a.status.name}(hold=${a.holdAmount}'
      '${a.settledAmount != null ? ', settled=${a.settledAmount}' : ''})';
}
