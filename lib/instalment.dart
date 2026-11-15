import 'currency.dart';
import 'entry.dart';
import 'ledger.dart';
import 'money.dart';

/// Split [total] into [parts] instalments that sum exactly.
///
/// Rule (largest remainder / first-gets-ceil):
/// base = floor(total_minor / parts); remainder = total_minor % parts;
/// first [remainder] instalments get base+1, the rest get base.
/// For BHD 10.000 / 3 → 3334 + 3333 + 3333 fils = 3.334 + 3.333 + 3.333.
List<Money> splitEqualInstalments(Money total, int parts) {
  if (parts <= 0) throw ArgumentError('parts must be positive');
  if (total.minorUnits < 0) throw ArgumentError('total must be non-negative');
  final base = total.minorUnits ~/ parts;
  final rem = total.minorUnits % parts;
  return List<Money>.generate(parts, (i) {
    final minor = base + (i < rem ? 1 : 0);
    return Money.fromMinor(total.currency, minor);
  });
}

/// Post instalment credits for [accountId].
List<LedgerEntry> postInstalmentCredit({
  required Ledger ledger,
  required String accountId,
  required Money total,
  required int parts,
  required int bookingDay,
  required int valueDate,
}) {
  final slices = splitEqualInstalments(total, parts);
  final posted = <LedgerEntry>[];
  for (var i = 0; i < slices.length; i++) {
    posted.add(
      ledger.post(
        accountId: accountId,
        type: EntryType.instalment,
        amount: slices[i],
        bookingDay: bookingDay,
        valueDate: valueDate,
        note: 'instalment ${i + 1}/$parts',
        idPrefix: 'inst',
      ),
    );
  }
  return posted;
}

/// Convenience for the take-home E10 BHD split assertion helpers.
List<String> bhdTenIntoThreeStrings() {
  final parts = splitEqualInstalments(Money.parse(Currency.bhd, '10.000'), 3);
  return parts.map((m) => m.toString()).toList();
}
