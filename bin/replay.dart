import 'package:mal_ledger/replay/report.dart';
import 'package:mal_ledger/replay/runner.dart';

void main() {
  final result = ReplayRunner().run();
  print(formatReplayReport(result));
}
