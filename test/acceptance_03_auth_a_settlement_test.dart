import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('AC3: Day 4 settlement of Auth-A is accepted', () {
    final r = ReplayRunner().run();
    final a = r.auths['Auth-A']!;
    expect(a.status, AuthorizationStatus.settled);
    expect(a.settledAmount!.toString(), '185.00');
  });
}
