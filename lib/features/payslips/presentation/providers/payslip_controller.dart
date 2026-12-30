import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/payslip_models.dart';
import '../../data/payslip_repository.dart';

/// Mengontrol sensor nominal slip gaji. Default `false` (tersembunyi) demi privasi
/// dan otomatis kembali tersembunyi ketika pengguna berganti akun.
class PayslipVisibilityNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    return false;
  }

  void toggle() {
    state = !state;
  }

  void setVisible(bool visible) {
    state = visible;
  }
}

final payslipVisibilityProvider =
    NotifierProvider<PayslipVisibilityNotifier, bool>(
  PayslipVisibilityNotifier.new,
);

/// Daftar slip gaji (in-memory only, `autoDispose`).
final payslipsListProvider =
    FutureProvider.autoDispose<List<PayslipSummary>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(payslipRepositoryProvider).fetchPayslips();
});

/// Detail slip gaji owner-only (in-memory only, `autoDispose`).
final payslipDetailProvider = FutureProvider.autoDispose
    .family<PayslipDetail, String>((ref, publicId) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(payslipRepositoryProvider).fetchPayslipDetail(publicId);
});
