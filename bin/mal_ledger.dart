import 'package:mal_ledger/mal_ledger.dart';

void main(List<String> arguments) {
  final sample = Money.parse(Currency.aed, '0.00');
  print('mal_ledger ready; sample=${sample.toString()} ${Currency.aed.code}');
}
