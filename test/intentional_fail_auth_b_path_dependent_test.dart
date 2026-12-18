import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test(
    'INTENTIONAL FAIL: Auth-B decision is path-dependent',
    () {
      // ---------------------------------------------------------------------------
      // What this failure reveals
      //
      // After the full replay, the *final restated* ledger balance for ACC-001
      // (pre-capitalisation) is AED 465.00. Re-evaluating Auth-B's AED 90.00 hold
      // against that balance would approve:
      //     465.00 − 90.00 = 375.00 ≥ 0.
      //
      // But Auth-B was decided in real time on Day 5, after E7 had restated the
      // account into overdraft (ledger −205.00). Available after the proposed hold
      // would have been −295.00, so the authorization was DECLINED.
      //
      // Later E9 (and fee reversals) restore the *net* economic position, but they
      // must not rewrite a real-time authorization decision. The customer was
      // declined because of an erroneous posting. In production that needs a
      // dispute / compensation / manual re-auth path — not a silent recompute that
      // pretends Auth-B was always approvable.
      //
      // This test deliberately asserts the counterfactual ("would be APPROVED on
      // final restated") and therefore FAILS against the actual DECLINED status.
      // ---------------------------------------------------------------------------
      final r = ReplayRunner().run();
      final restated = Money.fromMinor(
        Currency.aed,
        InterestEngine.preCapClosings(r.ledger, 'ACC-001', endDay: 6).last,
      );
      expect(restated.toString(), '465.00');
      final wouldBeAvailable = restated.minorUnits - 9000; // 90.00 AED
      expect(wouldBeAvailable, greaterThanOrEqualTo(0));

      // Counterfactual assertion — FAILS: status remains declined.
      expect(
        r.auths['Auth-B']!.status,
        AuthorizationStatus.active,
        reason: 'counterfactual: restated 465.00 would approve Auth-B',
      );
    },
    skip: 'Documented failure, not a regression: Auth-B was declined in real '
        'time and the counterfactual asserts it should have been approved. '
        'See AMBIGUITIES.md, item 15.',
  );
}
