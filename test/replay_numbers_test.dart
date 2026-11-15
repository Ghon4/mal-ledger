import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  late ReplayResult r;

  setUpAll(() {
    r = ReplayRunner().run();
  });

  test('plan numbers: Day2 before fee -370; Auth-B declined at -205', () {
    expect(r.day2BeforeFeeAfterE7.toString(), '-370.00');
    expect(r.authBDecisionLedger.toString(), '-205.00');
    expect(r.authBDecisionAvailable.toString(), '-205.00');
    expect(r.auths['Auth-B']!.status, AuthorizationStatus.declined);
    expect(r.auths['Auth-A']!.status, AuthorizationStatus.settled);
  });

  test('as-known Day5 ACC-001 is -230.00 after EOD fee', () {
    expect(r.asKnownByDay[5]!['ACC-001']!.closing.toString(), '-230.00');
  });

  test('final Day6 ACC-001 is 466.02; ACC-002 is 10.008', () {
    expect(r.asKnownByDay[6]!['ACC-001']!.closing.toString(), '466.02');
    expect(r.asKnownByDay[6]!['ACC-002']!.closing.toString(), '10.008');
    expect(r.capitalised['ACC-001']!.toString(), '1.02');
    expect(r.capitalised['ACC-002']!.toString(), '0.008');
  });

  test('Day 6 as-known observational interest is not the capitalised credit', () {
    expect(r.asKnownByDay[6]!['ACC-001']!.observationalInterest.toString(), '0.19');
    expect(r.asKnownByDay[6]!['ACC-002']!.observationalInterest.toString(), '0.004');
  });

  test('restated per-value-day closings match plan', () {
    expect(r.restatedByDay[1]!['ACC-001']!.closing.toString(), '250.00');
    expect(r.restatedByDay[2]!['ACC-001']!.closing.toString(), '250.00');
    expect(r.restatedByDay[3]!['ACC-001']!.closing.toString(), '650.00');
    expect(r.restatedByDay[4]!['ACC-001']!.closing.toString(), '465.00');
    expect(r.restatedByDay[5]!['ACC-001']!.closing.toString(), '465.00');
    expect(r.restatedByDay[6]!['ACC-001']!.closing.toString(), '466.02');
    expect(r.restatedByDay[5]!['ACC-002']!.closing.toString(), '10.000');
    expect(r.restatedByDay[6]!['ACC-002']!.closing.toString(), '10.008');
  });
}
