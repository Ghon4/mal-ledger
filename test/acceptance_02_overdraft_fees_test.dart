import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'REJECTED: AC2 — E7 causes fees on Day 2, Day 4, and Day 5 (not only Day 2)',
    () {
      final r = ReplayRunner().run();
      final fees = r.ledger.entries
          .where(
            (e) =>
                e.accountId == 'ACC-001' && e.type == EntryType.overdraftFee,
          )
          .toList();
      final days = fees.map((e) => e.valueDate).toSet();
      expect(days, containsAll([2, 4, 5]));
      expect(days.contains(3), isFalse);
      // Not "exactly one".
      expect(fees.length, greaterThanOrEqualTo(3));
    },
  );
}
