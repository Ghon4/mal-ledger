import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'REJECTED: AC8 — rounded dailies sum exactly to capitalised; remainder not discarded',
    () {
      final closings = [25000, 25000, 65000, 46500, 46500, 46500];
      final dailies = InterestEngine.dailyRoundedMinors(closings);
      final cap = InterestEngine.capitalisedMinor(closings);
      expect(dailies.fold<int>(0, (a, b) => a + b), cap);
      expect(cap, 102);
    },
  );
}
