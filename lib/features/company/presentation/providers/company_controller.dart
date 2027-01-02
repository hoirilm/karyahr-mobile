import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/company_repository.dart';
import '../../data/models/company_models.dart';

final companyOverviewProvider = FutureProvider<CompanyOverview>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const CompanyOverview();
  return ref.watch(companyRepositoryProvider).fetchOverview();
});

final announcementsProvider =
    FutureProvider<List<AnnouncementItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchAnnouncements();
});

final companyFilesProvider = FutureProvider<List<CompanyFileItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchFiles();
});

final pollsProvider = FutureProvider<List<PollItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchPolls();
});

final companyTasksProvider = FutureProvider<List<CompanyTaskItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchTasks();
});

final onboardingOverviewProvider =
    FutureProvider<OnboardingOverview>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    return const OnboardingOverview(
      items: [],
      completedCount: 0,
      totalCount: 0,
    );
  }
  return ref.watch(companyRepositoryProvider).fetchOnboarding();
});

final companyAssetsProvider =
    FutureProvider<List<EmployeeAssetItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchAssets();
});

final reprimandsProvider = FutureProvider<List<ReprimandItem>>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchReprimands();
});

final directoryListProvider = FutureProvider.autoDispose
    .family<List<ColleagueSummary>, String>((ref, query) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  return ref.watch(companyRepositoryProvider).fetchDirectory(query: query);
});

final colleagueDetailProvider = FutureProvider.autoDispose
    .family<ColleagueDetail, String>((ref, publicId) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) {
    throw StateError('Pengguna belum terautentikasi.');
  }
  return ref.watch(companyRepositoryProvider).fetchColleagueDetail(publicId);
});
