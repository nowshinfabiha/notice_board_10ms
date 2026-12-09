import 'package:flutter_codebase/src/features/notices/data/repositories/notice_repositories_impl.dart';
import 'package:flutter_codebase/src/features/notices/domain/repositories/notice_repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../config/app_config.dart';
import '../../data/datasources/notice_local_storage.dart';
import '../../domain/entities/notice.dart';
part 'notice_providers.g.dart';

enum NoticeStatusFilter { all, unread }

class NoticeBoardState {
  const NoticeBoardState({
    required this.notices,
    this.statusFilter = NoticeStatusFilter.all,
    this.selectedCategory,
    this.expandedIds = const {},
    this.inFlightIds = const {},
    this.isMarkingAll = false,
  });

  final List<Notice> notices;
  final NoticeStatusFilter statusFilter;
  final String? selectedCategory; // 'exams', 'classes', 'general' or null
  final Set<String> expandedIds;
  final Set<String> inFlightIds;
  final bool isMarkingAll;

  int get unreadCount => notices.where((n) => !n.isRead).length;

  List<Notice> get filteredNotices {
    return notices.where((n) {
      if (statusFilter == NoticeStatusFilter.unread && n.isRead) {
        return false;
      }
      if (selectedCategory != null && n.category != selectedCategory) {
        return false;
      }
      return true;
    }).toList();
  }

  NoticeBoardState copyWith({
    List<Notice>? notices,
    NoticeStatusFilter? statusFilter,
    String? Function()? selectedCategory,
    Set<String>? expandedIds,
    Set<String>? inFlightIds,
    bool? isMarkingAll,
  }) {
    return NoticeBoardState(
      notices: notices ?? this.notices,
      statusFilter: statusFilter ?? this.statusFilter,
      selectedCategory:
          selectedCategory != null ? selectedCategory() : this.selectedCategory,
      expandedIds: expandedIds ?? this.expandedIds,
      inFlightIds: inFlightIds ?? this.inFlightIds,
      isMarkingAll: isMarkingAll ?? this.isMarkingAll,
    );
  }
}

@riverpod
NoticeRepository noticeRepository(Ref ref) {
  return NoticeRepositoryImpl(
    dio: AppConfig.dio,
    mockAdapter: AppConfig.mockNoticeAdapter,
    localStorage: NoticeLocalStorage(),
  );
}

@riverpod
class NoticeBoardNotifier extends _$NoticeBoardNotifier {
  @override
  Future<NoticeBoardState> build() async {
    final repo = ref.watch(noticeRepositoryProvider);
    final items = await repo.getNotices();
    return NoticeBoardState(notices: items);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(noticeRepositoryProvider);
      final items = await repo.getNotices();
      final prev = state.value;
      return NoticeBoardState(
        notices: items,
        statusFilter: prev?.statusFilter ?? NoticeStatusFilter.all,
        selectedCategory: prev?.selectedCategory,
        expandedIds: prev?.expandedIds ?? const {},
      );
    });
  }

  void setStatusFilter(NoticeStatusFilter filter) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(statusFilter: filter));
  }

  void toggleCategory(String category) {
    final current = state.value;
    if (current == null) return;
    final nextCat = current.selectedCategory == category ? null : category;
    state = AsyncData(current.copyWith(selectedCategory: () => nextCat));
  }

  /// Tapping a notice expands/collapses it in place AND marks it read optimistically.
  Future<void> onNoticeTapped(
    String id, {
    required void Function(String failedId) onSaveFailed,
  }) async {
    final current = state.value;
    if (current == null) return;

    // Toggle in-place expansion immediately
    final nextExpanded = Set<String>.from(current.expandedIds);
    if (nextExpanded.contains(id)) {
      nextExpanded.remove(id);
    } else {
      nextExpanded.add(id);
    }

    final index = current.notices.indexWhere((n) => n.id == id);
    if (index == -1) return;
    final target = current.notices[index];

    // If already read or request already in flight (double-tap protection), only toggle expansion
    if (target.isRead || current.inFlightIds.contains(id)) {
      state = AsyncData(current.copyWith(expandedIds: nextExpanded));
      return;
    }

    // Optimistic mark-as-read
    final updatedNotices = List<Notice>.from(current.notices);
    updatedNotices[index] = target.copyWith(isRead: true);
    final nextInFlight = Set<String>.from(current.inFlightIds)..add(id);

    state = AsyncData(
      current.copyWith(
        notices: updatedNotices,
        expandedIds: nextExpanded,
        inFlightIds: nextInFlight,
      ),
    );

    try {
      await ref.read(noticeRepositoryProvider).markAsRead(id);
      final latest = state.value;
      if (latest != null) {
        final cleanedFlight = Set<String>.from(latest.inFlightIds)..remove(id);
        state = AsyncData(latest.copyWith(inFlightIds: cleanedFlight));
      }
    } catch (_) {
      // Kindly roll back to unread on failure
      final latest = state.value;
      if (latest != null) {
        final rolledBackList = latest.notices
            .map((n) => n.id == id ? n.copyWith(isRead: false) : n)
            .toList();
        final cleanedFlight = Set<String>.from(latest.inFlightIds)..remove(id);
        state = AsyncData(
          latest.copyWith(
            notices: rolledBackList,
            inFlightIds: cleanedFlight,
          ),
        );
      }
      onSaveFailed(id);
    }
  }

  /// Retry marking a single notice read from the rollback snackbar
  Future<void> retryMarkAsRead(
    String id, {
    required void Function(String failedId) onSaveFailed,
  }) async {
    final current = state.value;
    if (current == null || current.inFlightIds.contains(id)) return;

    final updatedNotices = current.notices
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    final nextInFlight = Set<String>.from(current.inFlightIds)..add(id);

    state = AsyncData(
      current.copyWith(notices: updatedNotices, inFlightIds: nextInFlight),
    );

    try {
      await ref.read(noticeRepositoryProvider).markAsRead(id);
      final latest = state.value;
      if (latest != null) {
        final cleanedFlight = Set<String>.from(latest.inFlightIds)..remove(id);
        state = AsyncData(latest.copyWith(inFlightIds: cleanedFlight));
      }
    } catch (_) {
      final latest = state.value;
      if (latest != null) {
        final rolledBackList = latest.notices
            .map((n) => n.id == id ? n.copyWith(isRead: false) : n)
            .toList();
        final cleanedFlight = Set<String>.from(latest.inFlightIds)..remove(id);
        state = AsyncData(
          latest.copyWith(notices: rolledBackList, inFlightIds: cleanedFlight),
        );
      }
      onSaveFailed(id);
    }
  }

  /// Optimistic Mark all read with full rollback on error
  Future<void> markAllRead({
    required void Function() onSaveFailed,
  }) async {
    final current = state.value;
    if (current == null || current.isMarkingAll || current.unreadCount == 0) {
      return;
    }

    // Snapshot previous notices for rollback
    final snapshot = List<Notice>.from(current.notices);
    final allRead =
        current.notices.map((n) => n.copyWith(isRead: true)).toList();

    state = AsyncData(
      current.copyWith(notices: allRead, isMarkingAll: true),
    );

    try {
      await ref.read(noticeRepositoryProvider).markAllAsRead();
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(latest.copyWith(isMarkingAll: false));
      }
    } catch (_) {
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(notices: snapshot, isMarkingAll: false),
        );
      }
      onSaveFailed();
    }
  }

  /// Bonus: Swipe to toggle read/unread with undo
  Future<void> toggleReadManual(String id, {required bool isRead}) async {
    final current = state.value;
    if (current == null) return;

    final updated = current.notices
        .map((n) => n.id == id ? n.copyWith(isRead: isRead) : n)
        .toList();
    state = AsyncData(current.copyWith(notices: updated));

    await ref
        .read(noticeRepositoryProvider)
        .syncReadState(id: id, isRead: isRead);
  }
}
