import '../currency.dart';
import '../money.dart';

enum ReplayEventKind {
  credit,
  debit,
  authorization,
  settlement,
  reversal,
  instalmentCredit,
}

/// One item from the take-home event stream.
final class ReplayEvent {
  const ReplayEvent({
    required this.id,
    required this.kind,
    required this.bookingDay,
    required this.valueDate,
    required this.accountId,
    this.amount,
    this.authId,
    this.reverseEventId,
    this.instalmentParts,
  });

  final String id;
  final ReplayEventKind kind;
  final int bookingDay;
  final int valueDate;
  final String accountId;
  final Money? amount;
  final String? authId;
  final String? reverseEventId;
  final int? instalmentParts;
}

/// Canonical E1–E10 stream (plan order).
List<ReplayEvent> malScenarioEvents() {
  final aed = Currency.aed;
  final bhd = Currency.bhd;
  return [
    ReplayEvent(
      id: 'E1',
      kind: ReplayEventKind.credit,
      bookingDay: 1,
      valueDate: 1,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '1200.00'),
    ),
    ReplayEvent(
      id: 'E2',
      kind: ReplayEventKind.debit,
      bookingDay: 1,
      valueDate: 1,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '950.00'),
    ),
    ReplayEvent(
      id: 'E3',
      kind: ReplayEventKind.authorization,
      bookingDay: 2,
      valueDate: 2,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '200.00'),
      authId: 'Auth-A',
    ),
    ReplayEvent(
      id: 'E4',
      kind: ReplayEventKind.credit,
      bookingDay: 3,
      valueDate: 3,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '400.00'),
    ),
    ReplayEvent(
      id: 'E5',
      kind: ReplayEventKind.settlement,
      bookingDay: 4,
      valueDate: 4,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '185.00'),
      authId: 'Auth-A',
    ),
    ReplayEvent(
      id: 'E6',
      kind: ReplayEventKind.settlement,
      bookingDay: 4,
      valueDate: 4,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '180.00'),
      authId: 'Auth-Z',
    ),
    ReplayEvent(
      id: 'E7',
      kind: ReplayEventKind.debit,
      bookingDay: 5,
      valueDate: 2,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '620.00'),
    ),
    ReplayEvent(
      id: 'E8',
      kind: ReplayEventKind.authorization,
      bookingDay: 5,
      valueDate: 5,
      accountId: 'ACC-001',
      amount: Money.parse(aed, '90.00'),
      authId: 'Auth-B',
    ),
    ReplayEvent(
      id: 'E9',
      kind: ReplayEventKind.reversal,
      bookingDay: 6,
      valueDate: 2,
      accountId: 'ACC-001',
      reverseEventId: 'E7',
    ),
    ReplayEvent(
      id: 'E10',
      kind: ReplayEventKind.instalmentCredit,
      bookingDay: 5,
      valueDate: 5,
      accountId: 'ACC-002',
      amount: Money.parse(bhd, '10.000'),
      instalmentParts: 3,
    ),
  ];
}
