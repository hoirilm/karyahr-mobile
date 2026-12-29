import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/reimbursement_models.dart';
import '../../data/reimbursement_repository.dart';

final reimbursementsOverviewProvider =
    FutureProvider.autoDispose<ReimbursementsOverview>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(reimbursementRepositoryProvider).fetchOverview();
});
