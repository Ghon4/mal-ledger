import 'package:mal_ledger/mal_ledger.dart';
import 'package:test/test.dart';

void main() {
  test('Auth-A approved: hold reduces available not ledger', () {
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
    final auths = AuthorizationBook();
    final auth = auths.requestHold(
      ledger: ledger,
      authId: 'Auth-A',
      accountId: 'ACC-001',
      holdAmount: Money.parse(Currency.aed, '200.00'),
      bookingDay: 2,
      valueDate: 2,
    );
    expect(auth.status, AuthorizationStatus.active);
    expect(ledger.balance('ACC-001', asOfDay: 2).toString(), '250.00');
    expect(
      auths.available(ledger, 'ACC-001', asOfDay: 2).toString(),
      '50.00',
    );
  });
}
