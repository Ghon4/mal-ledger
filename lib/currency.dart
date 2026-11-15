/// Supported ledger currencies and their minor-unit scales.
enum Currency {
  /// United Arab Emirates Dirham — 2 decimal places (fils).
  aed(2),

  /// Bahraini Dinar — 3 decimal places (fils).
  bhd(3);

  const Currency(this.decimalPlaces);

  final int decimalPlaces;

  /// 10^decimalPlaces — fils per major unit.
  int get factor {
    var f = 1;
    for (var i = 0; i < decimalPlaces; i++) {
      f *= 10;
    }
    return f;
  }

  String get code => name.toUpperCase();
}
