import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/attendance_repository.dart';
import '../../data/models/attendance_models.dart';

/// State status absensi hari ini (`GET /attendance/today`).
///
/// Ikut me-watch `user.id` sehingga berpindah akun langsung menyegarkan data
/// tanpa menyisakan state pengguna sebelumnya.
class AttendanceTodayNotifier extends AsyncNotifier<AttendanceTodayResponse> {
  @override
  Future<AttendanceTodayResponse> build() async {
    final userId = ref.watch(
      authControllerProvider.select((s) => s.user?.id),
    );
    if (userId == null) {
      throw StateError('Pengguna belum terautentikasi.');
    }
    return ref.read(attendanceRepositoryProvider).getToday();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(attendanceRepositoryProvider).getToday(),
    );
  }

  Future<ClockActionResult> clockIn({
    required String workMode,
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    final result = await ref.read(attendanceRepositoryProvider).clockIn(
          workMode: workMode,
          lat: lat,
          lng: lng,
          notes: notes,
          isMockLocation: isMockLocation,
          selfiePath: selfiePath,
        );

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        AttendanceTodayResponse(
          serverNowRaw: current.serverNowRaw,
          today: current.today,
          timezone: current.timezone,
          schedule: current.schedule,
          record: result.record,
          fetchedAtUtc: current.fetchedAtUtc,
        ),
      );
    } else {
      await refresh();
    }
    ref.invalidate(attendanceHistoryProvider);
    return result;
  }

  Future<ClockActionResult> clockOut({
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    final result = await ref.read(attendanceRepositoryProvider).clockOut(
          lat: lat,
          lng: lng,
          notes: notes,
          isMockLocation: isMockLocation,
          selfiePath: selfiePath,
        );

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        AttendanceTodayResponse(
          serverNowRaw: current.serverNowRaw,
          today: current.today,
          timezone: current.timezone,
          schedule: current.schedule,
          record: result.record,
          fetchedAtUtc: current.fetchedAtUtc,
        ),
      );
    } else {
      await refresh();
    }
    ref.invalidate(attendanceHistoryProvider);
    return result;
  }
}

final attendanceTodayProvider =
    AsyncNotifierProvider<AttendanceTodayNotifier, AttendanceTodayResponse>(
  AttendanceTodayNotifier.new,
);

/// Bulan yang sedang dipilih di tab Riwayat (`YYYY-MM`).
class SelectedHistoryMonthNotifier extends Notifier<String> {
  @override
  String build() => AppFormatters.toMonthParam(DateTime.now());

  void setMonth(String yyyyMm) {
    state = yyyyMm;
  }

  void shiftMonth(int deltaMonths) {
    final parts = state.split('-');
    final year = int.tryParse(parts.first) ?? DateTime.now().year;
    final month = int.tryParse(parts.length > 1 ? parts[1] : '') ??
        DateTime.now().month;
    final next = DateTime(year, month + deltaMonths, 1);
    state = AppFormatters.toMonthParam(next);
  }
}

final selectedHistoryMonthProvider =
    NotifierProvider<SelectedHistoryMonthNotifier, String>(
  SelectedHistoryMonthNotifier.new,
);

/// Riwayat absensi bulanan (`GET /attendance/history?month=YYYY-MM`).
final attendanceHistoryProvider = FutureProvider.autoDispose
    .family<AttendanceHistoryResponse, String>((ref, month) async {
  final userId = ref.watch(
    authControllerProvider.select((s) => s.user?.id),
  );
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(attendanceRepositoryProvider).getHistory(month: month);
});
