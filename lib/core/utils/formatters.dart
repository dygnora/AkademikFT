import 'package:intl/intl.dart';

/// Consistent numerical and date formatting helpers for AkademikFT.
class AppFormatters {
  const AppFormatters._();

  static String formatGpa(double? value) {
    if (value == null) return '-';
    return value.toStringAsFixed(2);
  }

  static String formatAttendance(double? value) {
    if (value == null) return '-';
    return '${value.toStringAsFixed(1)}%';
  }

  static String formatSelfEfficacy(double? value) {
    if (value == null) return '-';
    return value.toStringAsFixed(2);
  }

  static String formatMembership(double value) {
    return value.toStringAsFixed(4);
  }

  static String formatScore(double? value) {
    if (value == null) return '-';
    return value.toStringAsFixed(2);
  }

  static String formatDateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
  }
}
