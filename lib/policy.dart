import 'currency.dart';
import 'money.dart';

/// When true, a day that had an overdraft fee and later becomes non-negative
/// receives an [OVERDRAFT_FEE_REVERSAL] credit. Flip to false in defense to
/// show the keep-fee alternative without rewriting fee logic.
const bool kFeeReversalEnabled = true;

/// Daily interest rate: 0.04% = 4 / 10_000 of the closing balance.
const int kInterestRateNumerator = 4;
const int kInterestRateDenominator = 10000;

/// Overdraft fee for AED accounts (plan: AED 25.00).
final Money kAedOverdraftFee = Money.parse(Currency.aed, '25.00');

/// Window length for the take-home replay.
const int kWindowStartDay = 1;
const int kWindowEndDay = 6;
