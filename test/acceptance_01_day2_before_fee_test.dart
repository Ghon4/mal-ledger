import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'AC1: Day 2 closing at end of Day 5 before fee is AED -370.00',
    () {
      final r = ReplayRunner().run();
      expect(r.day2BeforeFeeAfterE7.toString(), '-370.00');
    },
  );
}
