import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/notification_models.dart';
import '../../data/notification_repository.dart';

class NotificationFilterState {
  const NotificationFilterState({
    this.filter = 'all',
    this.type = 'all',
  });

  final String filter; // 'all' | 'unread'
  final String type; // 'all' | allowed notification type

  NotificationFilterState copyWith({String? filter, String? type}) {
    return NotificationFilterState(
      filter: filter ?? this.filter,
      type: type ?? this.type,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationFilterState &&
          other.filter == filter &&
          other.type == type;

  @override
  int get hashCode => Object.hash(filter, type);
}

class NotificationFilterNotifier extends Notifier<NotificationFilterState> {
  @override
  NotificationFilterState build() => const NotificationFilterState();

  void setFilter(String filter) {
    if (state.filter == filter) return;
    state = state.copyWith(filter: filter);
  }

  void setType(String type) {
    if (state.type == type) return;
    state = state.copyWith(type: type);
  }

  void reset() {
    state = const NotificationFilterState();
  }
}

final notificationFilterProvider =
    NotifierProvider<NotificationFilterNotifier, NotificationFilterState>(
  NotificationFilterNotifier.new,
);

/// Counter badge lonceng global yang tersinkron 2-arah dengan web KaryaHR.
final serverUnreadNotificationCountProvider = FutureProvider<int>((ref) async {
  final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
  if (userId == null) return 0;

  final repo = ref.watch(notificationRepositoryProvider);
  final page = await repo.fetchNotifications(filter: 'unread');
  return page.unreadCount;
});

/// Controller daftar notifikasi persisten (filter, pagination, read/unread,
/// tandai semua dibaca, dan bersihkan terbaca).
class ServerNotificationsController extends AsyncNotifier<NotificationsPage> {
  @override
  Future<NotificationsPage> build() async {
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (userId == null) {
      return const NotificationsPage(
        unreadCount: 0,
        items: [],
        meta: NotificationsMeta(currentPage: 1, lastPage: 1, total: 0),
      );
    }

    final filterState = ref.watch(notificationFilterProvider);
    final repo = ref.watch(notificationRepositoryProvider);
    final page = await repo.fetchNotifications(
      filter: filterState.filter,
      type: filterState.type,
    );
    return page;
  }

  Future<void> refresh() async {
    final filterState = ref.read(notificationFilterProvider);
    final repo = ref.read(notificationRepositoryProvider);
    state = await AsyncValue.guard(
      () => repo.fetchNotifications(
        filter: filterState.filter,
        type: filterState.type,
      ),
    );
    ref.invalidate(serverUnreadNotificationCountProvider);
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.meta.hasMore) return;

    final filterState = ref.read(notificationFilterProvider);
    final repo = ref.read(notificationRepositoryProvider);
    final nextPage = await repo.fetchNotifications(
      filter: filterState.filter,
      type: filterState.type,
      page: current.meta.currentPage + 1,
    );

    final merged = [
      ...current.items,
      ...nextPage.items.where(
        (n) => current.items.every((existing) => existing.id != n.id),
      ),
    ];

    state = AsyncData(
      NotificationsPage(
        unreadCount: nextPage.unreadCount,
        items: merged,
        meta: nextPage.meta,
      ),
    );
  }

  Future<void> markRead(ServerNotificationItem item) async {
    if (!item.isUnread) return;
    final previous = state.value;
    final filterState = ref.read(notificationFilterProvider);
    final repo = ref.read(notificationRepositoryProvider);

    if (previous != null) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final nextItems = filterState.filter == 'unread'
          ? previous.items.where((e) => e.id != item.id).toList()
          : previous.items
              .map((e) => e.id == item.id ? e.copyWith(readAt: nowIso) : e)
              .toList();
      final nextUnread = (previous.unreadCount - 1).clamp(0, 99999);
      state = AsyncData(
        previous.copyWith(items: nextItems, unreadCount: nextUnread),
      );
    }

    try {
      await repo.markRead(item.id);
      ref.invalidate(serverUnreadNotificationCountProvider);
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> markUnread(ServerNotificationItem item) async {
    if (item.isUnread) return;
    final previous = state.value;
    final repo = ref.read(notificationRepositoryProvider);

    if (previous != null) {
      final nextItems = previous.items
          .map((e) => e.id == item.id ? e.copyWith(clearReadAt: true) : e)
          .toList();
      state = AsyncData(
        previous.copyWith(
          items: nextItems,
          unreadCount: previous.unreadCount + 1,
        ),
      );
    }

    try {
      await repo.markUnread(item.id);
      ref.invalidate(serverUnreadNotificationCountProvider);
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<int> markAllRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    final updated = await repo.markAllRead();
    await refresh();
    return updated;
  }

  Future<({String message, int deleted})> clearRead() async {
    final repo = ref.read(notificationRepositoryProvider);
    final result = await repo.clearRead();
    await refresh();
    return result;
  }
}

final serverNotificationsProvider =
    AsyncNotifierProvider<ServerNotificationsController, NotificationsPage>(
  ServerNotificationsController.new,
);
