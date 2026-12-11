import 'package:flutter/material.dart';

import '../tokens/dashboard_v2_tokens.dart';
import 'glass_sheet.dart';

const List<String> _kMonthsShort = [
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

const List<String> _kMonthsFull = [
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

/// Format tanggal standar RSAB Indonesia: `03 Des 2026`.
String formatIndonesianDate(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  return '$day ${_kMonthsShort[dt.month - 1]} ${dt.year}';
}

/// Format bulan & tahun standar RSAB Indonesia: `Desember 2026`.
String formatIndonesianMonthYear(DateTime dt) {
  return '${_kMonthsFull[dt.month - 1]} ${dt.year}';
}

/// Format periode bulan API Laravel: `YYYY-MM`.
String formatApiMonth(DateTime dt) {
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
}

/// Format waktu 24 jam standar RSAB Indonesia: `08:40 WIB`.
String formatIndonesianTime(TimeOfDay time) {
  final hh = time.hour.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  return '$hh:$mm WIB';
}

ThemeData _pickerTheme(BuildContext context) {
  final base = Theme.of(context);
  final isDark = base.brightness == Brightness.dark;
  final accent = DashboardV2Tokens.primaryIcon(context);

  final scheme = isDark
      ? ColorScheme.dark(
          primary: accent,
          onPrimary: const Color(0xFF041434),
          surface: const Color(0xFF0B1A2E),
          onSurface: Colors.white,
        )
      : ColorScheme.light(
          primary: accent,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: DashboardV2Tokens.textPrimary,
        );

  return base.copyWith(
    colorScheme: scheme,
    datePickerTheme: DatePickerThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: accent,
      headerForegroundColor: isDark ? const Color(0xFF041434) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      dayStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      dialHandColor: accent,
      dialBackgroundColor: accent.withValues(alpha: isDark ? 0.16 : 0.08),
    ),
  );
}

/// Pemilih tanggal berbasis kalender visual murni (`calendarOnly`),
/// tanpa mode ketik manual 1 per 1.
Future<DateTime?> showCalendarDatePicker(
  BuildContext context, {
  DateTime? initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  String helpText = 'Pilih Tanggal',
}) {
  final now = DateTime.now();
  final minDate = firstDate ?? DateTime(2020, 1, 1);
  final maxDate = lastDate ?? DateTime(now.year + 2, 12, 31);
  var effectiveInitial = initialDate ?? now;
  if (effectiveInitial.isBefore(minDate)) {
    effectiveInitial = minDate;
  } else if (effectiveInitial.isAfter(maxDate)) {
    effectiveInitial = maxDate;
  }

  return showDatePicker(
    context: context,
    initialDate: effectiveInitial,
    firstDate: minDate,
    lastDate: maxDate,
    initialEntryMode: DatePickerEntryMode.calendarOnly,
    helpText: helpText,
    cancelText: 'Batal',
    confirmText: 'Pilih',
    builder: (ctx, child) {
      return Theme(
        data: _pickerTheme(ctx),
        child: child!,
      );
    },
  );
}

/// Pemilih waktu berbasis jam visual murni (`dialOnly`) format 24 jam,
/// tanpa mode ketik manual.
Future<TimeOfDay?> showCalendarTimePicker(
  BuildContext context, {
  TimeOfDay? initialTime,
  String helpText = 'Pilih Waktu',
}) {
  return showTimePicker(
    context: context,
    initialTime: initialTime ?? TimeOfDay.now(),
    initialEntryMode: TimePickerEntryMode.dialOnly,
    helpText: helpText,
    cancelText: 'Batal',
    confirmText: 'Pilih',
    builder: (ctx, child) {
      return MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: Theme(
          data: _pickerTheme(ctx),
          child: child!,
        ),
      );
    },
  );
}

/// Pemilih periode bulan bergaya kalender (grid 3x4 Jan–Des + navigasi tahun
/// + pintasan 1-tap "Bulan Ini"), menggantikan input teks manual `YYYY-MM`.
Future<DateTime?> showCalendarMonthPicker(
  BuildContext context, {
  required DateTime initialMonth,
  int minYear = 2022,
  int? maxYear,
  String title = 'Pilih Periode Bulan',
}) {
  final now = DateTime.now();
  final resolvedMaxYear = maxYear ?? (now.year + 1);
  var displayYear = initialMonth.year.clamp(minYear, resolvedMaxYear);

  return showGlassBottomSheet<DateTime>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final accent = DashboardV2Tokens.primaryIcon(sheetCtx);
          final textPrimary = DashboardV2Tokens.primaryText(sheetCtx);
          final textMuted = DashboardV2Tokens.subtitleText(sheetCtx);
          final canPrevYear = displayYear > minYear;
          final canNextYear = displayYear < resolvedMaxYear;

          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Icon(Icons.calendar_month_rounded, color: accent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(
                        sheetCtx,
                        DateTime(now.year, now.month),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: accent,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text(
                        'Bulan Ini',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      icon: Icon(Icons.close_rounded, color: textPrimary),
                      onPressed: () => Navigator.pop(sheetCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Navigasi Tahun (< 2026 >)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : accent.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : accent.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Tahun sebelumnya',
                        onPressed: canPrevYear
                            ? () => setSheetState(() => displayYear--)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                        color: textPrimary,
                      ),
                      Text(
                        '$displayYear',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tahun berikutnya',
                        onPressed: canNextYear
                            ? () => setSheetState(() => displayYear++)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                        color: textPrimary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Grid Kalender 12 Bulan (3 kolom x 4 baris)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 48,
                  ),
                  itemBuilder: (gridCtx, index) {
                    final monthNum = index + 1;
                    final isSelected = displayYear == initialMonth.year &&
                        monthNum == initialMonth.month;
                    final isCurrentMonth =
                        displayYear == now.year && monthNum == now.month;

                    return Material(
                      color: isSelected
                          ? accent
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.07)
                              : Colors.white.withValues(alpha: 0.90)),
                      borderRadius: BorderRadius.circular(13),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => Navigator.pop(
                          sheetCtx,
                          DateTime(displayYear, monthNum),
                        ),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              width: isCurrentMonth && !isSelected ? 1.5 : 1,
                              color: isSelected
                                  ? accent
                                  : (isCurrentMonth
                                      ? accent
                                      : (isDark
                                          ? Colors.white.withValues(alpha: 0.14)
                                          : const Color(0xFFCBD5E1))),
                            ),
                          ),
                          child: Text(
                            _kMonthsShort[index],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected || isCurrentMonth
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected
                                  ? (isDark
                                      ? const Color(0xFF041434)
                                      : Colors.white)
                                  : (isCurrentMonth ? accent : textMuted),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
