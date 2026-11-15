import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'REJECTED: AC7 — BHD instalments are 3.334+3.333+3.333, not each 3.334',
    () {
      expect(bhdTenIntoThreeStrings(), ['3.334', '3.333', '3.333']);
      expect(bhdTenIntoThreeStrings().every((s) => s == '3.334'), isFalse);
    },
  );
}
