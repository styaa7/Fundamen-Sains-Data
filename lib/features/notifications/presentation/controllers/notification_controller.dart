import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class NotificationsState {
  final bool isLoading;
  final List<AppNotification> items;
  final String? errorMessage;

  const NotificationsState({
    this.isLoading = false,
    this.items = const [],
    this.errorMessage,
  });

  int get unreadCount => items.where((n) => !n.isRead).length;
}

class NotificationsController extends StateNotifier<NotificationsState> {
  final SupabaseService _service;
  final String? _userId;
  RealtimeChannel? _realtimeChannel;

  NotificationsController(this._service, this._userId)
      : super(const NotificationsState()) {
    final userId = _userId;
    if (userId != null && userId.isNotEmpty) {
      loadNotifications();
      _realtimeChannel = _service.subscribeToTables(
        channelName: 'realtime-notifications-$userId',
        tables: ['notifications'],
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: userId,
        ),
        onChange: loadNotifications,
      );
    }
  }

  @override
  void dispose() {
    _service.removeRealtimeChannel(_realtimeChannel);
    super.dispose();
  }

  Future<void> loadNotifications() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) {
      state = const NotificationsState();
      return;
    }

    state = NotificationsState(isLoading: true, items: state.items);
    try {
      final list = await _service.fetchNotifications(userId);
      if (mounted) {
        state = NotificationsState(isLoading: false, items: list);
      }
    } catch (e) {
      if (mounted) {
        state = NotificationsState(
          isLoading: false,
          items: state.items,
          errorMessage: e.toString(),
        );
      }
    }
  }

  Future<void> markAsRead(String notifId) async {
    final updated = state.items
        .map((n) => n.id == notifId ? n.copyWith(isRead: true) : n)
        .toList();
    state = NotificationsState(isLoading: false, items: updated);
    try {
      await _service.markNotificationAsRead(notifId);
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    final userId = _userId;
    if (userId == null || userId.isEmpty) return;

    final updated = state.items.map((n) => n.copyWith(isRead: true)).toList();
    state = NotificationsState(isLoading: false, items: updated);
    try {
      await _service.markAllNotificationsAsRead(userId);
    } catch (_) {}
  }
}

final notificationsControllerProvider =
    StateNotifierProvider<NotificationsController, NotificationsState>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  final userId = ref.watch(authControllerProvider).userProfile?.id;
  return NotificationsController(service, userId);
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsControllerProvider).unreadCount;
});
