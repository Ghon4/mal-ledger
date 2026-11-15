import 'currency.dart';

/// Immutable money amount stored as signed integer minor units.
///
/// Never uses [double]. AED uses fils (1/100); BHD uses fils (1/1000).
final class Money {
  const Money._(this.currency, this.minorUnits);

  /// Zero of [currency].
  factory Money.zero(Currency currency) => Money._(currency, 0);

  /// From already-scaled integer minor units (fils).
  factory Money.fromMinor(Currency currency, int minorUnits) =>
      Money._(currency, minorUnits);

  /// Parse a decimal string like "1200.00" or "10.000" into minor units.
  ///
  /// Rejects values that need more fractional digits than [Currency.decimalPlaces].
  factory Money.parse(Currency currency, String decimal) {
    final trimmed = decimal.trim();
    final negative = trimmed.startsWith('-');
    final raw = negative ? trimmed.substring(1) : trimmed;
    final parts = raw.split('.');
    if (parts.length > 2) {
      throw FormatException('Invalid money literal: $decimal');
    }
    final whole = int.parse(parts[0]);
    var frac = parts.length == 2 ? parts[1] : '';
    if (frac.length > currency.decimalPlaces) {
      throw FormatException(
        'Too many fractional digits for ${currency.code}: $decimal',
      );
    }
    while (frac.length < currency.decimalPlaces) {
      frac = '${frac}0';
    }
    final fracUnits = frac.isEmpty ? 0 : int.parse(frac);
    final minor = whole * currency.factor + fracUnits;
    return Money._(currency, negative ? -minor : minor);
  }

  final Currency currency;
  final int minorUnits;

  bool get isZero => minorUnits == 0;
  bool get isNegative => minorUnits < 0;
  bool get isPositive => minorUnits > 0;

  Money abs() => Money._(currency, minorUnits.abs());

  Money operator -() => Money._(currency, -minorUnits);

  Money operator +(Money other) {
    _sameCurrency(other);
    return Money._(currency, minorUnits + other.minorUnits);
  }

  Money operator -(Money other) {
    _sameCurrency(other);
    return Money._(currency, minorUnits - other.minorUnits);
  }

  bool operator >(Money other) {
    _sameCurrency(other);
    return minorUnits > other.minorUnits;
  }

  bool operator <(Money other) {
    _sameCurrency(other);
    return minorUnits < other.minorUnits;
  }

  bool operator >=(Money other) {
    _sameCurrency(other);
    return minorUnits >= other.minorUnits;
  }

  bool operator <=(Money other) {
    _sameCurrency(other);
    return minorUnits <= other.minorUnits;
  }

  @override
  bool operator ==(Object other) =>
      other is Money &&
      other.currency == currency &&
      other.minorUnits == minorUnits;

  @override
  int get hashCode => Object.hash(currency, minorUnits);

  void _sameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Currency mismatch: ${currency.code} vs ${other.currency.code}',
      );
    }
  }

  /// Fixed-scale decimal string (always pads fractional digits).
  @override
  String toString() {
    final sign = minorUnits < 0 ? '-' : '';
    final abs = minorUnits.abs();
    final whole = abs ~/ currency.factor;
    final frac = (abs % currency.factor)
        .toString()
        .padLeft(currency.decimalPlaces, '0');
    if (currency.decimalPlaces == 0) {
      return '$sign$whole';
    }
    return '$sign$whole.$frac';
  }
}
