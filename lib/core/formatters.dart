/// Pure formatters — unit-tested, no Flutter widget dependencies.
abstract final class AppFormatters {
  /// USD-style amount: `$2,486.35`, `-$12.00`. Keeps cents always visible.
  static String currency(double amount, {String symbol = r'$'}) {
    final sign = amount < 0 ? '-' : '';
    final grouped = _group(amount.abs().toStringAsFixed(2));
    return '$sign$symbol$grouped';
  }

  static String _group(String fixed) {
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  /// Signed amount for activity rows: `-$45.00` / `+$120.00`.
  static String signedCurrency(double amount, {String symbol = r'$'}) {
    if (amount == 0) return '${symbol}0.00';
    final prefix = amount < 0 ? '-' : '+';
    return '$prefix${currency(amount.abs(), symbol: symbol)}';
  }

  /// `4242` → `•••• 4242`. Never reveals more than last 4.
  static String maskedLast4(String last4) => '•••• $last4';

  /// Groups a demo PAN into 4s for the revealed-details view: `4242 4242 …`.
  static String groupPan(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  /// `2026-12-12T05:41` (and DateTime) → `12 Dec 2026`.
  static String dateLabel(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String expiryLabel(int month, int year) =>
      '${month.toString().padLeft(2, '0')}/${(year % 100).toString().padLeft(2, '0')}';
}
