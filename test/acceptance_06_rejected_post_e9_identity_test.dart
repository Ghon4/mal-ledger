import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'REJECTED: AC6 — after E9 net balances return but history/Auth-B/as-known do not',
    () {
      final r = ReplayRunner().run();
      // Net restated pre-cap Day5 equals pre-E7 Day4 closing.
      final closings = InterestEngine.preCapClosings(
        r.ledger,
        'ACC-001',
        endDay: 5,
      );
      expect(Money.fromMinor(Currency.aed, closings[4]).toString(), '465.00');
      // History retained.
      expect(
        r.ledger.entries.any((e) => e.type == EntryType.overdraftFee),
        isTrue,
      );
      expect(
        r.ledger.entries.any((e) => e.type == EntryType.overdraftFeeReversal),
        isTrue,
      );
      // Auth-B decision sticks.
      expect(r.auths['Auth-B']!.status, AuthorizationStatus.declined);
      // As-known Day 5 differed.
      expect(r.asKnownByDay[5]!['ACC-001']!.closing.toString(), '-230.00');
    },
  );
}
