import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../config/app_config.dart';
import '../providers/notice_providers.dart';
import '../widgets/notice_card.dart';
import '../widgets/notice_empty_error_views.dart';
import '../widgets/notice_skeleton_list.dart';

class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  bool _failNextArmed = false;

  void _toggleDebugFail() {
    setState(() {
      _failNextArmed = !_failNextArmed;
      AppConfig.mockNoticeAdapter.failNextRequestOnce = _failNextArmed;
    });
  }

  void _showRollbackSnackbar({
    required String message,
    required VoidCallback onRetry,
  }) {
    if (!mounted) return;
    setState(() => _failNextArmed = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'retry'.tr().toUpperCase(),
            onPressed: onRetry,
          ),
        ),
      );
  }

  void _showUndoSnackbar({
    required String message,
    required VoidCallback onUndo,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'undo'.tr().toUpperCase(),
            onPressed: onUndo,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final boardAsync = ref.watch(noticeBoardProvider);
    final notifier = ref.read(noticeBoardProvider.notifier);

    final boardState = boardAsync.value;
    final unreadCount = boardState?.unreadCount ?? 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Text(
              'app_title'.tr(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          // Mark all read button
          TextButton(
            onPressed: unreadCount > 0
                ? () {
                    notifier.markAllRead(
                      onSaveFailed: () {
                        _showRollbackSnackbar(
                          message: 'save_failed_all'.tr(),
                          onRetry: () => notifier.markAllRead(
                            onSaveFailed: () {},
                          ),
                        );
                      },
                    );
                  }
                : null,
            child: Text(
              'mark_all_read'.tr(),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: unreadCount > 0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.35),
              ),
            ),
          ),
          // Language switcher (EN / BN)
          IconButton(
            tooltip: 'EN / বাংলা',
            onPressed: () {
              final nextLocale = context.locale.languageCode == 'en'
                  ? const Locale('bn')
                  : const Locale('en');
              context.setLocale(nextLocale);
            },
            icon: Text(
              context.locale.languageCode == 'en' ? 'বাং' : 'EN',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          // Debug switch to simulate next load/save failure once
          IconButton(
            tooltip: 'debug_fail_next'.tr(),
            onPressed: _toggleDebugFail,
            icon: Icon(
              _failNextArmed ? Icons.bug_report : Icons.bug_report_outlined,
              color: _failNextArmed
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips bar (All, Unread, Exams, Classes, General)
          if (boardState != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _FilterPill(
                    label: 'filter_all'.tr(),
                    selected: boardState.statusFilter == NoticeStatusFilter.all,
                    onTap: () =>
                        notifier.setStatusFilter(NoticeStatusFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: unreadCount > 0
                        ? '${'filter_unread'.tr()} ($unreadCount)'
                        : 'filter_unread'.tr(),
                    selected:
                        boardState.statusFilter == NoticeStatusFilter.unread,
                    onTap: () =>
                        notifier.setStatusFilter(NoticeStatusFilter.unread),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'category_exams'.tr(),
                    selected: boardState.selectedCategory == 'exams',
                    onTap: () => notifier.toggleCategory('exams'),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'category_classes'.tr(),
                    selected: boardState.selectedCategory == 'classes',
                    onTap: () => notifier.toggleCategory('classes'),
                  ),
                  const SizedBox(width: 8),
                  _FilterPill(
                    label: 'category_general'.tr(),
                    selected: boardState.selectedCategory == 'general',
                    onTap: () => notifier.toggleCategory('general'),
                  ),
                ],
              ),
            ),
          // Main List States: Loading, Error, Empty, Data
          Expanded(
            child: boardAsync.when(
              loading: () => const NoticeSkeletonList(),
              error: (_, __) {
                if (_failNextArmed) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _failNextArmed = false);
                  });
                }
                return NoticeErrorView(
                  onRetry: () => notifier.refresh(),
                );
              },
              data: (state) {
                final items = state.filteredNotices;
                if (items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () => notifier.refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: NoticeEmptyView(
                            isCaughtUp: state.statusFilter ==
                                    NoticeStatusFilter.unread &&
                                state.notices.isNotEmpty,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => notifier.refresh(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final notice = items[index];
                      return NoticeCard(
                        notice: notice,
                        isExpanded: state.expandedIds.contains(notice.id),
                        onTap: () {
                          notifier.onNoticeTapped(
                            notice.id,
                            onSaveFailed: (failedId) {
                              _showRollbackSnackbar(
                                message: 'save_failed_single'.tr(),
                                onRetry: () => notifier.retryMarkAsRead(
                                  failedId,
                                  onSaveFailed: (_) {},
                                ),
                              );
                            },
                          );
                        },
                        onSwipeToggleRead: (nextRead) {
                          notifier.toggleReadManual(notice.id,
                              isRead: nextRead);
                          _showUndoSnackbar(
                            message: nextRead
                                ? 'marked_read_undo'.tr()
                                : 'marked_unread_undo'.tr(),
                            onUndo: () => notifier.toggleReadManual(
                              notice.id,
                              isRead: !nextRead,
                            ),
                          );
                        },
                        onAttachmentTap: notice.attachmentUrl != null
                            ? () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(notice.attachmentUrl!),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurfaceVariant,
      ),
      selectedColor: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
    );
  }
}
