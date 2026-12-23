import '../authorization.dart';
import '../currency.dart';
import '../day_close.dart';
import '../entry.dart';
import '../instalment.dart';
import '../interest.dart';
import '../ledger.dart';
import '../money.dart';
import '../policy.dart';
import 'events.dart';

final class DaySnapshot {
  DaySnapshot({
    required this.day,
    required this.accountId,
    required this.closing,
    required this.available,
    required this.feesBookedToday,
    required this.observationalInterest,
    required this.authSummary,
    required this.errors,
  });

  final int day;
  final String accountId;
  final Money closing;
  final Money available;
  final List<String> feesBookedToday;
  final Money observationalInterest;
  final String authSummary;
  final List<String> errors;
}

/// One row of the final restated per-value-day table.
final class RestatedDayRow {
  RestatedDayRow({
    required this.day,
    required this.accountId,
    required this.closing,
    required this.available,
    required this.netFees,
    required this.dailyInterest,
    required this.authSummary,
  });

  final int day;
  final String accountId;
  final Money closing;
  final Money available;
  final Money netFees;
  final Money dailyInterest;
  final String authSummary;
}

final class ReplayResult {
  ReplayResult({
    required this.ledger,
    required this.auths,
    required this.asKnownByDay,
    required this.eventLedgerIds,
    required this.day2BeforeFeeAfterE7,
    required this.authBDecisionLedger,
    required this.authBDecisionAvailable,
    required this.restatedDailyInterest,
    required this.capitalised,
    required this.restatedByDay,
  });

  final Ledger ledger;
  final AuthorizationBook auths;

  /// as-known snapshots keyed by booking day then account.
  final Map<int, Map<String, DaySnapshot>> asKnownByDay;

  /// Maps scenario event id (E7) → ledger entry id.
  final Map<String, String> eventLedgerIds;

  /// Criterion 1: Day 2 closing after E7 before fee.
  final Money day2BeforeFeeAfterE7;

  /// Auth-B evaluation point (after E7 past fees, before EOD Day 5).
  final Money authBDecisionLedger;
  final Money authBDecisionAvailable;

  final Map<String, List<Money>> restatedDailyInterest;
  final Map<String, Money> capitalised;

  /// Final restated per value day (after capitalisation on Day 6 closings).
  final Map<int, Map<String, RestatedDayRow>> restatedByDay;
}

final class ReplayRunner {
  ReplayResult run([List<ReplayEvent>? events]) {
    final stream = events ?? malScenarioEvents();
    final ledger = Ledger()
      ..registerAccount('ACC-001', Currency.aed)
      ..registerAccount('ACC-002', Currency.bhd);
    final auths = AuthorizationBook();
    final close = DayClose(ledger);
    final eventLedgerIds = <String, String>{};
    final asKnown = <int, Map<String, DaySnapshot>>{};

    Money? day2BeforeFeeAfterE7;
    Money? authBDecisionLedger;
    Money? authBDecisionAvailable;

    // Group events by booking day; E10 is Day 5 but listed after E9 in stream —
    // plan says "replayed in this order" so we process in list order, but EOD
    // for a day runs when we leave that booking day (or at end).
    // E9 is Day 6 and E10 is Day 5 — E10 appears after E9 in the list!
    // Verbatim order: ... E8 Day5, E9 Day6, E10 Day5.
    // So E10 is processed on booking day 5 chronologically after E9's booking day 6?
    // The prompt says "replayed in this order" — so we process E10 after E9 even
    // though booking day goes backwards. Day closes: when booking day increases
    // or at end, close completed days. For E10 after E9, Day 5 may already have
    // been closed at end of Day 5 processing before E9.
    //
    // Resolution (AMBIGUITIES): process in stream order; run EOD close for day D
    // after the last event whose bookingDay == D *in stream order among days
    // we've finished*. Simpler approach matching plan numbers:
    // - Process E1..E8 in order with EOD after last Day-5 event among E1..E8 (E8)
    // - Then E9 (Day 6) with recompute
    // - Then E10 (Day 5 booking) posts to ACC-002 without reopening ACC-001 Day5 fee
    //
    // Plan as-known Day 5 for ACC-001 is after E7,E8,EOD fee — E10 doesn't affect ACC-001.
    // ACC-002 Day 5 gets E10; if E10 is after E9, ACC-002 Day5 close happens when E10 posts
    // or at final EOD. Interest capitalisation at end Day 6 after all events.

    // Process by booking day (chronological). E10 is booking Day 5 even though
    // its event id appears after E9 in the brief — see AMBIGUITIES.md.
    for (var day = kWindowStartDay; day <= kWindowEndDay; day++) {
      final daysEvents = stream.where((e) => e.bookingDay == day).toList();
      final feesToday = <String, List<String>>{
        'ACC-001': [],
        'ACC-002': [],
      };

      for (final ev in daysEvents) {
        switch (ev.kind) {
          case ReplayEventKind.credit:
            final entry = ledger.post(
              accountId: ev.accountId,
              type: EntryType.credit,
              amount: ev.amount!,
              bookingDay: ev.bookingDay,
              valueDate: ev.valueDate,
              note: ev.id,
              idPrefix: ev.id,
            );
            eventLedgerIds[ev.id] = entry.id;
            if (ev.valueDate < ev.bookingDay) {
              final booked = close.recomputePastDayFees(
                accountId: ev.accountId,
                valueDate: ev.valueDate,
                bookingDay: ev.bookingDay,
              );
              for (final f in booked) {
                feesToday[ev.accountId]!.add('${f.type.name}:${f.amount}');
              }
            }
          case ReplayEventKind.debit:
            final entry = ledger.post(
              accountId: ev.accountId,
              type: EntryType.debit,
              amount: -ev.amount!,
              bookingDay: ev.bookingDay,
              valueDate: ev.valueDate,
              note: ev.id,
              idPrefix: ev.id,
            );
            eventLedgerIds[ev.id] = entry.id;
            if (ev.valueDate < ev.bookingDay) {
              if (ev.id == 'E7') {
                day2BeforeFeeAfterE7 =
                    close.closingBeforeNewFee('ACC-001', 2);
              }
              final booked = close.recomputePastDayFees(
                accountId: ev.accountId,
                valueDate: ev.valueDate,
                bookingDay: ev.bookingDay,
              );
              for (final f in booked) {
                feesToday[ev.accountId]!.add('${f.type.name}:${f.amount}');
              }
              if (ev.id == 'E7') {
                authBDecisionLedger =
                    ledger.balance('ACC-001', asOfDay: ev.bookingDay);
                authBDecisionAvailable = auths.available(
                  ledger,
                  'ACC-001',
                  asOfDay: ev.bookingDay,
                );
              }
            }
          case ReplayEventKind.authorization:
            if (ev.authId == 'Auth-B') {
              authBDecisionLedger =
                  ledger.balance('ACC-001', asOfDay: ev.bookingDay);
              authBDecisionAvailable = auths.available(
                ledger,
                'ACC-001',
                asOfDay: ev.bookingDay,
              );
            }
            final auth = auths.requestHold(
              ledger: ledger,
              authId: ev.authId!,
              accountId: ev.accountId,
              holdAmount: ev.amount!,
              bookingDay: ev.bookingDay,
              valueDate: ev.valueDate,
            );
            assert(auth.id == ev.authId);
          case ReplayEventKind.settlement:
            auths.settle(
              ledger: ledger,
              authId: ev.authId!,
              settleAmount: ev.amount!,
              bookingDay: ev.bookingDay,
              valueDate: ev.valueDate,
            );
          case ReplayEventKind.reversal:
            final originalLedgerId = eventLedgerIds[ev.reverseEventId];
            if (originalLedgerId == null) {
              throw StateError('Missing original ${ev.reverseEventId}');
            }
            final rev = ledger.reverseEntry(
              originalId: originalLedgerId,
              bookingDay: ev.bookingDay,
            );
            eventLedgerIds[ev.id] = rev.id;
            // Past closed days only (same rule as E7); current day fee at EOD.
            final booked = close.recomputeFeesInRange(
              accountId: ev.accountId,
              fromDay: ev.valueDate,
              throughDay: ev.bookingDay - 1,
              bookingDay: ev.bookingDay,
            );
            for (final f in booked) {
              feesToday[ev.accountId]!.add('${f.type.name}:${f.amount}');
            }
          case ReplayEventKind.instalmentCredit:
            final posted = postInstalmentCredit(
              ledger: ledger,
              accountId: ev.accountId,
              total: ev.amount!,
              parts: ev.instalmentParts!,
              bookingDay: ev.bookingDay,
              valueDate: ev.valueDate,
            );
            eventLedgerIds[ev.id] = posted.first.id;
        }
      }

      // EOD: assess current booking day fee for each account.
      for (final accountId in ['ACC-001', 'ACC-002']) {
        try {
          final fee = close.assessOverdraftFee(
            accountId: accountId,
            day: day,
            bookingDay: day,
          );
          if (fee != null) {
            feesToday[accountId]!.add('${fee.type.name}:${fee.amount}');
          }
          if (kFeeReversalEnabled) {
            final rev = close.maybeReverseFee(
              accountId: accountId,
              day: day,
              bookingDay: day,
            );
            if (rev != null) {
              feesToday[accountId]!.add('${rev.type.name}:${rev.amount}');
            }
          }
        } on StateError {
          // No fee schedule for BHD — skip.
        }
      }

      // Snapshot as-known for this booking day (before Day-6 capitalisation).
      asKnown[day] = {};
      for (final accountId in ['ACC-001', 'ACC-002']) {
        final closing = ledger.balance(accountId, asOfDay: day);
        final avail = auths.available(ledger, accountId, asOfDay: day);
        final obsMinor = InterestEngine.observationalDayMinor(closing.minorUnits);
        final authLines = auths.all.values
            .where((a) => a.accountId == accountId)
            .map(auths.describe)
            .join('; ');
        asKnown[day]![accountId] = DaySnapshot(
          day: day,
          accountId: accountId,
          closing: closing,
          available: avail,
          feesBookedToday: List.from(feesToday[accountId]!),
          observationalInterest: Money.fromMinor(
            ledger.currencyOf(accountId),
            obsMinor,
          ),
          authSummary: authLines.isEmpty ? '-' : authLines,
          errors: List.from(auths.errors),
        );
      }
    }

    // Mark open auths at window end, then capitalise interest on restated series.
    auths.markOpenAtWindowEnd();

    final restatedDaily = <String, List<Money>>{};
    final capitalised = <String, Money>{};
    for (final accountId in ['ACC-001', 'ACC-002']) {
      final closings = InterestEngine.preCapClosings(
        ledger,
        accountId,
        endDay: kWindowEndDay,
      );
      final dailies = InterestEngine.dailyRoundedMinors(closings);
      restatedDaily[accountId] = [
        for (final m in dailies)
          Money.fromMinor(ledger.currencyOf(accountId), m),
      ];
      capitalised[accountId] = InterestEngine.capitalise(
        ledger: ledger,
        accountId: accountId,
        capitalisationDay: kWindowEndDay,
      );
      // Refresh Day 6 closing/available after capitalisation; keep observational
      // interest from the pre-cap as-known snapshot (not the capitalised credit).
      final closing = ledger.balance(accountId, asOfDay: kWindowEndDay);
      final avail = auths.available(ledger, accountId, asOfDay: kWindowEndDay);
      final prev = asKnown[kWindowEndDay]![accountId]!;
      asKnown[kWindowEndDay]![accountId] = DaySnapshot(
        day: kWindowEndDay,
        accountId: accountId,
        closing: closing,
        available: avail,
        feesBookedToday: prev.feesBookedToday,
        observationalInterest: prev.observationalInterest,
        authSummary: prev.authSummary,
        errors: prev.errors,
      );
    }

    final restatedByDay = <int, Map<String, RestatedDayRow>>{};
    for (var day = kWindowStartDay; day <= kWindowEndDay; day++) {
      restatedByDay[day] = {};
      for (final accountId in ['ACC-001', 'ACC-002']) {
        final currency = ledger.currencyOf(accountId);
        final closing = ledger.balance(accountId, asOfDay: day);
        final avail = auths.available(ledger, accountId, asOfDay: day);
        var feeMinor = 0;
        for (final e in ledger.entries) {
          if (e.accountId != accountId || e.valueDate != day) continue;
          if (e.type == EntryType.overdraftFee ||
              e.type == EntryType.overdraftFeeReversal) {
            feeMinor += e.amount.minorUnits;
          }
        }
        final daily = restatedDaily[accountId]![day - 1];
        // Only auths that already existed as of this value day (by booking day).
        final authLines = auths.all.values
            .where((a) => a.accountId == accountId && a.bookingDay <= day)
            .map(auths.describe)
            .join('; ');
        restatedByDay[day]![accountId] = RestatedDayRow(
          day: day,
          accountId: accountId,
          closing: closing,
          available: avail,
          netFees: Money.fromMinor(currency, feeMinor),
          dailyInterest: daily,
          authSummary: authLines.isEmpty ? '-' : authLines,
        );
      }
    }

    return ReplayResult(
      ledger: ledger,
      auths: auths,
      asKnownByDay: asKnown,
      eventLedgerIds: eventLedgerIds,
      day2BeforeFeeAfterE7:
          day2BeforeFeeAfterE7 ?? Money.zero(Currency.aed),
      authBDecisionLedger:
          authBDecisionLedger ?? Money.zero(Currency.aed),
      authBDecisionAvailable:
          authBDecisionAvailable ?? Money.zero(Currency.aed),
      restatedDailyInterest: restatedDaily,
      capitalised: capitalised,
      restatedByDay: restatedByDay,
    );
  }
}
