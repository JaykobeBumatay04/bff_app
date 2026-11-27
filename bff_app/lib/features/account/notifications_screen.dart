import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_state.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/sample_data.dart';

/// KB-08 Notifications, KB-09 Notifications – Empty.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _appState = AppState.instance;

  @override
  void initState() {
    super.initState();
    // Clears Home's bell dot. After the first frame so Home (still in the
    // stack) isn't rebuilt while this route is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _appState.markNotificationsVisited(_appState.userKey);
    });
  }

  void _open(AppNotification notification) {
    _appState.markRead(_appState.userKey, notification);
    Navigator.pushNamed(context, Routes.submissionDetail, arguments: notification);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: BffAppBar(
          title: 'Notifications',
          showBack: true,
          // Falls back to Home when opened as the first route.
          onBack: () => Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushReplacementNamed(context, Routes.home),
        ),
        body: ListenableBuilder(
          listenable: _appState,
          builder: (context, _) {
            final userKey = _appState.userKey;
            final items = _appState.notifications(userKey);

            if (items.isEmpty) {
              return const Center(
                child: SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.notifications_none_outlined,
                    title: 'No notifications yet',
                    message: 'Updates about your submissions will show up here.',
                  ),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: [
                const _SectionLabel('Recent'),
                const Divider(height: 1, thickness: 1, color: AppColors.border),
                for (final n in items) ...[
                  _NotificationRow(
                    notification: n,
                    unread: _appState.isUnread(userKey, n),
                    onTap: () => _open(n),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.xl, AppSpacing.screenPadding, AppSpacing.md),
      child: Text(text, style: AppText.caption.copyWith(fontWeight: FontWeight.w600)),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.notification, required this.unread, required this.onTap});

  final AppNotification notification;
  final bool unread;
  final VoidCallback onTap;

  (IconData, Color, Color) get _icon => switch (notification.status) {
        SubmissionStatus.approved => (Icons.check_circle_outline, AppColors.secondary, AppColors.secondaryLight),
        SubmissionStatus.changesRequested => (Icons.info_outline, AppColors.info, const Color(0xFFE7F5FF)),
        SubmissionStatus.rejected => (Icons.close, AppColors.error, const Color(0xFFFFF5F5)),
        SubmissionStatus.pending => (Icons.schedule, AppColors.warning, const Color(0xFFFFF9DB)),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = _icon;
    return Semantics(
      button: true,
      label: unread ? 'Unread' : null,
      child: Material(
        color: unread ? AppColors.primaryLight : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding, vertical: AppSpacing.lg - 1),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          fontSize: 15,
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(notification.time, style: AppText.caption),
                    const SizedBox(height: AppSpacing.sm),
                    // Keeps both states the same height.
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: unread ? AppColors.primary : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
