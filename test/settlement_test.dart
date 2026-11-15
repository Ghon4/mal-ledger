import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

Ledger _seed() {
  final ledger = Ledger()..registerAccount('ACC-001', Currency.aed);
  ledger.post(
    accountId: 'ACC-001',
    type: EntryType.credit,
    amount: Money.parse(Currency.aed, '1200.00'),
    bookingDay: 1,
    valueDate: 1,
  );
  ledger.post(
    accountId: 'ACC-001',
    type: EntryType.debit,
    amount: -Money.parse(Currency.aed, '950.00'),
    bookingDay: 1,
    valueDate: 1,
  );
  return ledger;
}

void main() {
  test('partial Auth-A settlement posts 185.00 and clears hold', () {
    final ledger = _seed();
    final auths = AuthorizationBook();
    auths.requestHold(
      ledger: ledger,
      authId: 'Auth-A',
      accountId: 'ACC-001',
      holdAmount: Money.parse(Currency.aed, '200.00'),
      bookingDay: 2,
      valueDate: 2,
    );
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.credit,
      amount: Money.parse(Currency.aed, '400.00'),
      bookingDay: 3,
      valueDate: 3,
    );
    final settled = auths.settle(
      ledger: ledger,
      authId: 'Auth-A',
      settleAmount: Money.parse(Currency.aed, '185.00'),
      bookingDay: 4,
      valueDate: 4,
    );
    expect(settled!.status, AuthorizationStatus.settled);
    expect(ledger.balance('ACC-001', asOfDay: 4).toString(), '465.00');
    expect(
      auths.available(ledger, 'ACC-001', asOfDay: 4).toString(),
      '465.00',
    );
  });

  test('unknown Auth-Z settlement rejected with no ledger debit', () {
    final ledger = _seed();
    final auths = AuthorizationBook();
    ledger.post(
      accountId: 'ACC-001',
      type: EntryType.credit,
      amount: Money.parse(Currency.aed, '400.00'),
      bookingDay: 3,
      valueDate: 3,
    );
    // Pretend Auth-A already settled path: start from 650 then...
    // Use balance 650 without auth for isolation of Auth-Z:
    final before = ledger.balance('ACC-001', asOfDay: 4);
    final result = auths.settle(
      ledger: ledger,
      authId: 'Auth-Z',
      settleAmount: Money.parse(Currency.aed, '180.00'),
      bookingDay: 4,
      valueDate: 4,
    );
    expect(result, isNull);
    expect(auths.errors, isNotEmpty);
    expect(ledger.balance('ACC-001', asOfDay: 4), before);
  });
}
