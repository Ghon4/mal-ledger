import 'entry.dart';
import 'ledger.dart';
import 'money.dart';

enum AuthorizationStatus {
  active,
  settled,
  declined,
  openAtWindowEnd,
}

/// Append-only lifecycle fact for an authorization.
final class AuthLifecycleRecord {
  const AuthLifecycleRecord({
    required this.authId,
    required this.status,
    required this.bookingDay,
    this.settledAmount,
    this.note,
  });

  final String authId;
  final AuthorizationStatus status;
  final int bookingDay;
  final Money? settledAmount;
  final String? note;
}

/// Immutable card-style authorization hold. Holds affect available, never ledger.
final class Authorization {
  const Authorization({
    required this.id,
    required this.accountId,
    required this.holdAmount,
    required this.bookingDay,
    required this.valueDate,
    required this.status,
    this.settledAmount,
  });

  final String id;
  final String accountId;
  final Money holdAmount;
  final int bookingDay;
  final int valueDate;
  final AuthorizationStatus status;
  final Money? settledAmount;

  Authorization copyWith({
    AuthorizationStatus? status,
    Money? settledAmount,
  }) {
    return Authorization(
      id: id,
      accountId: accountId,
      holdAmount: holdAmount,
      bookingDay: bookingDay,
      valueDate: valueDate,
      status: status ?? this.status,
      settledAmount: settledAmount ?? this.settledAmount,
    );
  }
}

final class AuthorizationBook {
  final Map<String, Authorization> _byId = {};
  final List<AuthLifecycleRecord> _lifecycle = [];
  final List<String> errors = <String>[];

  Map<String, Authorization> get all => Map.unmodifiable(_byId);

  List<AuthLifecycleRecord> get lifecycle => List.unmodifiable(_lifecycle);

  Authorization? operator [](String id) => _byId[id];

  void _record(AuthLifecycleRecord record) {
    _lifecycle.add(record);
  }

  Money activeHoldTotal(Ledger ledger, String accountId) {
    var holdMinor = 0;
    for (final a in _byId.values) {
      if (a.accountId != accountId) continue;
      if (a.status != AuthorizationStatus.active) continue;
      holdMinor += a.holdAmount.minorUnits;
    }
    return Money.fromMinor(ledger.currencyOf(accountId), holdMinor);
  }

  /// Holds that were open on [day]: approved on or before it, not released by then.
  Money heldAsOf(Ledger ledger, String accountId, int day) {
    var total = 0;
    for (final id in _byId.keys) {
      final auth = _byId[id]!;
      if (auth.accountId != accountId) continue;
      int? approved;
      int? released;
      for (final record in _lifecycle) {
        if (record.authId != id) continue;
        if (record.status == AuthorizationStatus.active) {
          approved ??= record.bookingDay;
        }
        if (record.status == AuthorizationStatus.settled ||
            record.status == AuthorizationStatus.declined ||
            record.status == AuthorizationStatus.openAtWindowEnd) {
          released ??= record.bookingDay;
        }
      }
      if (approved == null || approved > day) continue;
      if (released != null && released <= day) continue;
      total += auth.holdAmount.minorUnits;
    }
    return Money.fromMinor(ledger.currencyOf(accountId), total);
  }

  /// Available = ledger balance − holds open on that day.
  Money available(Ledger ledger, String accountId, {required int asOfDay}) {
    final ledgerBal = ledger.balance(accountId, asOfDay: asOfDay);
    final holds = heldAsOf(ledger, accountId, asOfDay);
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
      _record(
        AuthLifecycleRecord(
          authId: authId,
          status: AuthorizationStatus.declined,
          bookingDay: bookingDay,
          note: 'declined at request',
        ),
      );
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
    _record(
      AuthLifecycleRecord(
        authId: authId,
        status: AuthorizationStatus.active,
        bookingDay: bookingDay,
        note: 'approved',
      ),
    );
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
    final settled = auth.copyWith(
      status: AuthorizationStatus.settled,
      settledAmount: settleAmount,
    );
    _byId[authId] = settled;
    _record(
      AuthLifecycleRecord(
        authId: authId,
        status: AuthorizationStatus.settled,
        bookingDay: bookingDay,
        settledAmount: settleAmount,
        note: 'settlement',
      ),
    );
    return settled;
  }

  void markOpenAtWindowEnd({int bookingDay = 6}) {
    for (final id in _byId.keys.toList()) {
      final a = _byId[id]!;
      if (a.status != AuthorizationStatus.active) continue;
      final open = a.copyWith(status: AuthorizationStatus.openAtWindowEnd);
      _byId[id] = open;
      _record(
        AuthLifecycleRecord(
          authId: id,
          status: AuthorizationStatus.openAtWindowEnd,
          bookingDay: bookingDay,
          note: 'open at window end',
        ),
      );
    }
  }

  String describe(Authorization a) =>
      '${a.id}:${a.status.name}(hold=${a.holdAmount}'
      '${a.settledAmount != null ? ', settled=${a.settledAmount}' : ''})';
}
