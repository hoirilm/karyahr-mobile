import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/approval_repository.dart';
import '../../data/models/approval_models.dart';

final approvalsQueueProvider =
    FutureProvider.autoDispose<ApprovalsQueue>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(approvalRepositoryProvider).fetchQueue();
});
