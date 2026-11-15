import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('ACC-001 restated cumulative interest sums to 1.02', () {
    // Final restated pre-cap closings from the plan.
    final closings = [
      25000, // 250.00
      25000,
      65000,
      46500,
      46500,
      46500,
    ];
    final dailies = InterestEngine.dailyRoundedMinors(closings);
    expect(dailies, [10, 10, 26, 19, 18, 19]);
    expect(InterestEngine.capitalisedMinor(closings), 102);
    expect(dailies.fold<int>(0, (a, b) => a + b), 102);
  });

  test('ACC-002 interest 0.004 + 0.004 = 0.008', () {
    final closings = [0, 0, 0, 0, 10000, 10000];
    final dailies = InterestEngine.dailyRoundedMinors(closings);
    expect(dailies.sublist(4), [4, 4]);
    expect(InterestEngine.capitalisedMinor(closings), 8);
  });
}
