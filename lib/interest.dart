import 'entry.dart';
import 'ledger.dart';
import 'money.dart';
import 'policy.dart';

/// Exact accrual as a rational: balance_minor * rateNum / rateDen (fils).
final class ExactAccrual {
  ExactAccrual(this.numerator, this.denominator);

  final BigInt numerator;
  final BigInt denominator;

  factory ExactAccrual.fromBalanceMinor(int balanceMinor) {
    if (balanceMinor <= 0) {
      return ExactAccrual(BigInt.zero, BigInt.from(kInterestRateDenominator));
    }
    return ExactAccrual(
      BigInt.from(balanceMinor) * BigInt.from(kInterestRateNumerator),
      BigInt.from(kInterestRateDenominator),
    );
  }

  ExactAccrual operator +(ExactAccrual other) {
    if (denominator != other.denominator) {
      throw ArgumentError('denominator mismatch');
    }
    return ExactAccrual(numerator + other.numerator, denominator);
  }

  /// Round half up to integer minor units.
  int roundHalfUpToMinor() {
    if (numerator == BigInt.zero) return 0;
    final neg = numerator < BigInt.zero;
    final num = numerator.abs();
    final q = num ~/ denominator;
    final r = num % denominator;
    final bump = (r * BigInt.two >= denominator) ? BigInt.one : BigInt.zero;
    final rounded = q + bump;
    return neg ? -rounded.toInt() : rounded.toInt();
  }
}

/// Cumulative rounding interest engine.
final class InterestEngine {
  /// Daily rounded accruals for closing balances in minor units (negatives → 0).
  static List<int> dailyRoundedMinors(List<int> closingMinors) {
    var cumExact = ExactAccrual(
      BigInt.zero,
      BigInt.from(kInterestRateDenominator),
    );
    var prevRounded = 0;
    final dailies = <int>[];
    for (final bal in closingMinors) {
      cumExact = cumExact + ExactAccrual.fromBalanceMinor(bal);
      final cumRounded = cumExact.roundHalfUpToMinor();
      dailies.add(cumRounded - prevRounded);
      prevRounded = cumRounded;
    }
    return dailies;
  }

  static int capitalisedMinor(List<int> closingMinors) {
    var cum = ExactAccrual(
      BigInt.zero,
      BigInt.from(kInterestRateDenominator),
    );
    for (final bal in closingMinors) {
      cum = cum + ExactAccrual.fromBalanceMinor(bal);
    }
    return cum.roundHalfUpToMinor();
  }

  /// Observational single-day half-up (as-known view only).
  static int observationalDayMinor(int closingMinor) {
    return ExactAccrual.fromBalanceMinor(closingMinor).roundHalfUpToMinor();
  }

  /// Pre-capitalisation closings for days 1..[endDay] (excludes interest posts).
  static List<int> preCapClosings(
    Ledger ledger,
    String accountId, {
    required int endDay,
  }) {
    final out = <int>[];
    for (var day = 1; day <= endDay; day++) {
      var sum = 0;
      for (final e in ledger.entries) {
        if (e.accountId != accountId) continue;
        if (e.valueDate > day) continue;
        if (e.type == EntryType.interest) continue;
        sum += e.amount.minorUnits;
      }
      out.add(sum);
    }
    return out;
  }

  /// Post capitalised interest credit at end of [capitalisationDay].
  static Money capitalise({
    required Ledger ledger,
    required String accountId,
    required int capitalisationDay,
  }) {
    final closings = preCapClosings(
      ledger,
      accountId,
      endDay: capitalisationDay,
    );
    final capMinor = capitalisedMinor(closings);
    final currency = ledger.currencyOf(accountId);
    final amount = Money.fromMinor(currency, capMinor);
    if (capMinor != 0) {
      ledger.post(
        accountId: accountId,
        type: EntryType.interest,
        amount: amount,
        bookingDay: capitalisationDay,
        valueDate: capitalisationDay,
        note: 'interest capitalisation',
        idPrefix: 'int',
      );
    }
    return amount;
  }
}
