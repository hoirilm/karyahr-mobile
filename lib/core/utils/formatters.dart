import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formatter input angka Rupiah dengan pemisah ribuan titik (`1.250.000`).
class RupiahInputFormatter extends TextInputFormatter {
  RupiahInputFormatter();

  static final NumberFormat _decimal = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }

    final parsed = int.tryParse(digits);
    if (parsed == null) {
      return oldValue;
    }

    final formatted = _decimal.format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Utilitas format Rupiah, tanggal, waktu, dan label berbahasa Indonesia.
///
/// Format tanggal/hari memakai tabel konstanta Indonesia agar tidak bergantung
/// pada pemanggilan `initializeDateFormatting('id_ID')` di awal runtime/test.
abstract final class AppFormatters {
  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static const List<String> _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static final RegExp _isoTimeRegex = RegExp(r'T(\d{2}):(\d{2})(?::(\d{2}))?');
  static final RegExp _isoOffsetRegex =
      RegExp(r'([+-])(\d{2}):(\d{2})$');

  static String rupiah(num amount) => _rupiah.format(amount);

  static int parseRupiahDigits(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

  static String initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'K';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String workModeLabel(String mode) {
    return switch (mode.toLowerCase()) {
      'wfo' => 'WFO',
      'wfa' => 'WFA',
      'hybrid' => 'Hybrid',
      _ => mode.toUpperCase(),
    };
  }

  static String timezoneAbbr(String timezone) {
    return switch (timezone) {
      'Asia/Jakarta' => 'WIB',
      'Asia/Pontianak' => 'WIB',
      'Asia/Makassar' => 'WITA',
      'Asia/Jayapura' => 'WIT',
      _ => timezone,
    };
  }

  static Duration parseIsoOffset(String isoString) {
    if (isoString.endsWith('Z')) return Duration.zero;
    final match = _isoOffsetRegex.firstMatch(isoString);
    if (match == null) return const Duration(hours: 7);
    final sign = match.group(1) == '-' ? -1 : 1;
    final hours = int.tryParse(match.group(2) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(3) ?? '0') ?? 0;
    return Duration(minutes: sign * (hours * 60 + minutes));
  }

  /// Format wall-clock `HH:mm` langsung dari string ISO-8601 server agar tidak
  /// bergeser ketika timezone HP berbeda dari timezone cabang.
  static String isoClockTime(String? isoString, {String fallback = '--:--'}) {
    if (isoString == null || isoString.isEmpty) return fallback;
    final match = _isoTimeRegex.firstMatch(isoString);
    if (match != null) {
      return '${match.group(1)}:${match.group(2)}';
    }
    final parsed = DateTime.tryParse(isoString);
    if (parsed == null) return fallback;
    return '${_twoDigits(parsed.hour)}:${_twoDigits(parsed.minute)}';
  }

  static String clockHms(DateTime dateTime) {
    return '${_twoDigits(dateTime.hour)}:${_twoDigits(dateTime.minute)}:${_twoDigits(dateTime.second)}';
  }

  /// Format `YYYY-MM-DD` menjadi `Senin, 29 Des 2026`.
  static String dateShortWithDay(String yyyyMmDd) {
    final parsed = DateTime.tryParse(yyyyMmDd);
    if (parsed == null) return yyyyMmDd;
    final dayName = _weekdays[parsed.weekday - 1];
    final monthName = _monthsShort[parsed.month - 1];
    return '$dayName, ${parsed.day} $monthName ${parsed.year}';
  }

  /// Format `DateTime` menjadi `Senin, 29 Desember 2026`.
  static String dateFullWithDay(DateTime date) {
    final dayName = _weekdays[date.weekday - 1];
    final monthName = _monthsFull[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  /// Format `YYYY-MM` menjadi `Desember 2026`.
  static String monthLabel(String yyyyMm) {
    final parts = yyyyMm.split('-');
    if (parts.length != 2) return yyyyMm;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return yyyyMm;
    }
    return '${_monthsFull[month - 1]} $year';
  }

  static String toMonthParam(DateTime date) {
    return '${date.year}-${_twoDigits(date.month)}';
  }

  static String toDateParam(DateTime date) {
    return '${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}';
  }

  static String daysLabel(double days) {
    final formatted = days == days.roundToDouble()
        ? days.round().toString()
        : days.toStringAsFixed(1);
    return '$formatted hari';
  }

  static String durationMinutes(int minutes) {
    if (minutes <= 0) return '0 mnt';
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (hours == 0) return '$rem mnt';
    if (rem == 0) return '$hours jam';
    return '$hours j $rem mnt';
  }

  static String distanceMeters(int meters) {
    if (meters >= 1000) {
      final km = meters / 1000;
      return '${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
    }
    return '$meters m';
  }

  /// Format timestamp ISO-8601 menjadi `2 Jan 2027, 21.13`.
  static String dateTimeShort(String? isoString, {String fallback = ''}) {
    if (isoString == null || isoString.isEmpty) return fallback;
    final parsed = DateTime.tryParse(isoString);
    if (parsed == null) return fallback;
    final local = parsed.toLocal();
    final month = _monthsShort[local.month - 1];
    return '${local.day} $month ${local.year}, '
        '${_twoDigits(local.hour)}.${_twoDigits(local.minute)}';
  }

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
