import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/overtime_models.dart';
import '../../data/overtime_repository.dart';

final overtimesListProvider =
    FutureProvider.autoDispose<List<OvertimeRequestItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(overtimeRepositoryProvider).fetchRequests();
});
