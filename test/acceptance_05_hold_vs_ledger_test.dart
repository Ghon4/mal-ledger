import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'AC5: if an auth is approved, hold reduces available but not ledger',
    () {
      // Auth-B is declined; Auth-A demonstrates the hold semantics.
      final r = ReplayRunner().run();
      expect(r.auths['Auth-B']!.status, AuthorizationStatus.declined);
      expect(r.asKnownByDay[2]!['ACC-001']!.closing.toString(), '250.00');
      expect(r.asKnownByDay[2]!['ACC-001']!.available.toString(), '50.00');
    },
  );
}
