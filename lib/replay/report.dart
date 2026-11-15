import '../money.dart';
import 'runner.dart';

String formatReplayReport(ReplayResult r) {
  final buf = StringBuffer();
  buf.writeln('=== AS-KNOWN (per booking-day close) ===');
  for (var day = 1; day <= 6; day++) {
    buf.writeln('--- Day $day ---');
    for (final accountId in ['ACC-001', 'ACC-002']) {
      final s = r.asKnownByDay[day]![accountId]!;
      buf.writeln(
        '$accountId closing=${s.closing} available=${s.available} '
        'fees=[${s.feesBookedToday.join(', ')}] '
        'interest_obs=${s.observationalInterest} '
        'auth=${s.authSummary}',
      );
    }
  }
  buf.writeln();
  buf.writeln('=== AUTH / ERROR HIGHLIGHTS ===');
  buf.writeln(
    'Day2 before fee after E7: ${r.day2BeforeFeeAfterE7}',
  );
  buf.writeln(
    'Auth-B decision ledger/available: '
    '${r.authBDecisionLedger} / ${r.authBDecisionAvailable}',
  );
  final authB = r.auths['Auth-B'];
  buf.writeln('Auth-B status: ${authB?.status.name}');
  final authA = r.auths['Auth-A'];
  buf.writeln('Auth-A status: ${authA?.status.name}');
  buf.writeln('Errors:');
  for (final e in r.auths.errors) {
    buf.writeln('  - $e');
  }
  buf.writeln();
  buf.writeln('=== FINAL RESTATED (per value day) ===');
  for (var day = 1; day <= 6; day++) {
    buf.writeln('--- Day $day ---');
    for (final accountId in ['ACC-001', 'ACC-002']) {
      final row = r.restatedByDay[day]![accountId]!;
      buf.writeln(
        '$accountId closing=${row.closing} available=${row.available} '
        'net_fees=${row.netFees} interest=${row.dailyInterest} '
        'auth_as_of_day=${row.authSummary}',
      );
    }
  }
  buf.writeln();
  buf.writeln('=== FINAL RESTATED INTEREST ===');
  for (final accountId in ['ACC-001', 'ACC-002']) {
    final dailies = r.restatedDailyInterest[accountId]!;
    buf.writeln(
      '$accountId daily=[${dailies.map((m) => m.toString()).join(', ')}] '
      'capitalised=${r.capitalised[accountId]}',
    );
    final closing = r.ledger.balance(accountId, asOfDay: 6);
    buf.writeln('$accountId final closing Day6 (after cap): $closing');
  }
  return buf.toString();
}

/// Tiny helper for tests expecting plan constants.
bool moneyEq(Money a, String expected) => a.toString() == expected;
