import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/bupot_models.dart';
import '../../data/payslip_repository.dart';

final bupotSelectedYearProvider =
    NotifierProvider<BupotYearNotifier, int>(BupotYearNotifier.new);

class BupotYearNotifier extends Notifier<int> {
  @override
  int build() => DateTime.now().year;

  void shift(int delta) {
    final next = state + delta;
    if (next < 2020 || next > 2100) return;
    state = next;
  }

  void setYear(int year) {
    if (year < 2020 || year > 2100) return;
    state = year;
  }
}

final bupot1721A1Provider =
    FutureProvider.autoDispose.family<Bupot1721A1Response, int>((ref, year) {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.watch(payslipRepositoryProvider).fetchBupot1721A1(year);
});
