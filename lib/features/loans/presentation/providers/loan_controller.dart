import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/loan_repository.dart';
import '../../data/models/loan_models.dart';

final loansListProvider =
    FutureProvider.autoDispose<List<LoanItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.read(loanRepositoryProvider).fetchLoans();
});
