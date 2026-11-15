import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'AC4: unknown auth settlement rejected; funds do not leave the account',
    () {
      final r = ReplayRunner().run();
      expect(r.auths.errors.any((e) => e.contains('Auth-Z')), isTrue);
      expect(r.auths['Auth-Z'], isNull);
      // After E5 only (known path) ledger at Day4 as-known is 465.00 — Auth-Z
      // must not have reduced it further.
      expect(r.asKnownByDay[4]!['ACC-001']!.closing.toString(), '465.00');
    },
  );
}
