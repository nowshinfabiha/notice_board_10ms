import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../theme/color_schemes.dart';
import '../../domain/entities/notice.dart';

class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    required this.isExpanded,
    required this.onTap,
    required this.onSwipeToggleRead,
    this.onAttachmentTap,
  });

  final Notice notice;
  final bool isExpanded;
  final VoidCallback onTap;
  final ValueChanged<bool> onSwipeToggleRead;
  final VoidCallback? onAttachmentTap;

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'exams':
        return Icons.assignment_outlined;
      case 'classes':
        return Icons.videocam_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }

  String _categoryLabel(String category) {
    switch (category) {
      case 'exams':
        return 'category_exams'.tr();
      case 'classes':
        return 'category_classes'.tr();
      default:
        return 'category_general'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<AppColorsExtension>()!;
    final lang = context.locale.languageCode;
    final isUnread = !notice.isRead;

    final cardColor =
        isUnread ? colors.unreadSurface : theme.colorScheme.surfaceContainerLow;

    final titleColor = isUnread
        ? colors.onUnreadSurface
        : theme.colorScheme.onSurface.withValues(alpha: 0.65);

    final subtitleColor = isUnread
        ? colors.onUnreadSurface.withValues(alpha: 0.75)
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6);

    return Dismissible(
      key: ValueKey('dismiss_${notice.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (_) async {
        onSwipeToggleRead(!notice.isRead);
        return false; // Keep card in list, just toggle read state
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          isUnread
              ? Icons.mark_email_read_outlined
              : Icons.mark_email_unread_outlined,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          isUnread
              ? Icons.mark_email_read_outlined
              : Icons.mark_email_unread_outlined,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      ),
      child: Material(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isUnread
                    ? theme.colorScheme.primary.withValues(alpha: 0.35)
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                width: isUnread ? 1.2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Leading icon + non-color unread dot indicator
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isUnread
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.14)
                                : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _categoryIcon(notice.category),
                            size: 20,
                            color: isUnread
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.6),
                          ),
                        ),
                        if (isUnread)
                          Positioned(
                            top: -2,
                            left: -2,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: colors.unreadBadge,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: cardColor, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    // Title + Meta
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notice.localizedTitle(lang),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight:
                                  isUnread ? FontWeight.w700 : FontWeight.w500,
                              color: titleColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${notice.publishedAt} • ${_categoryLabel(notice.category)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Trailing "New" pill badge + expand chevron
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (isUnread)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'badge_new'.tr(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: subtitleColor,
                        ),
                      ],
                    ),
                  ],
                ),
                // Expanded full body in place
                AnimatedCrossFade(
                  firstChild: const SizedBox.shrink(),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12, left: 52),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Divider(
                          height: 1,
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          notice.localizedBody(lang),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            height: 1.45,
                          ),
                        ),
                        if (notice.attachmentUrl != null &&
                            notice.attachmentUrl!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          ActionChip(
                            avatar: Icon(
                              Icons.link_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            label: Text(
                              'open_attachment'.tr(),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: theme.colorScheme.primary
                                .withValues(alpha: 0.08),
                            side: BorderSide(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.3),
                            ),
                            onPressed: onAttachmentTap,
                          ),
                        ],
                      ],
                    ),
                  ),
                  crossFadeState: isExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 200),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
