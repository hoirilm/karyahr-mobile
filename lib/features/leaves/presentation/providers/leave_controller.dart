import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/leave_repository.dart';
import '../../data/models/leave_models.dart';

final leavesOverviewProvider =
    FutureProvider.autoDispose<LeavesOverview>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(leaveRepositoryProvider).fetchOverview();
});
