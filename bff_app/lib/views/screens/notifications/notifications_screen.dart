import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/models/app_notification.dart';
import 'package:bff_app/controllers/notification_controller.dart';

/// KB-08 Notifications, KB-09 Notifications – Empty.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notifications = NotificationController.instance;

  @override
  void initState() {
    super.initState();
    // Refreshes the list. After the first frame so Home (still in the stack)
    // isn't rebuilt while this route is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notifications.load();
    });
  }

  void _open(AppNotification notification) {
    _notifications.open(notification);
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
          listenable: _notifications,
          builder: (context, _) {
            final items = _notifications.items;
            final error = _notifications.error;

            final String state;
            final Widget body;
            if (_notifications.isLoading) {
              state = 'loading';
              body = ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                children: [
                  const _SectionLabel('Recent'),
                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                  Shimmer(
                    child: Column(
                      children: [
                        for (var i = 0; i < 5; i++) ...const [
                          ColoredBox(color: AppColors.surface, child: SkeletonListRow(inGroup: true)),
                          Divider(height: 1, thickness: 1, color: AppColors.border),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            } else if (error != null && items.isEmpty) {
              // Keeps showing an earlier list if only a refresh failed.
              state = 'error';
              body = _ScreenCentered(
                child: _EmptyMessage(
                  icon: Icons.cloud_off_outlined,
                  title: "Couldn't load notifications",
                  message: error,
                  buttonLabel: 'Retry',
                  onButton: _notifications.load,
                ),
              );
            } else if (items.isEmpty) {
              state = 'empty';
              body = const _ScreenCentered(
                child: _EmptyMessage(
                  icon: Icons.notifications_none_outlined,
                  title: 'No notifications yet',
                  message: 'Updates about your submissions will show up here.',
                ),
              );
            } else {
              state = 'list';
              body = _list(items);
            }

            return BffFadeSwitcher(stateKey: state, child: body);
          },
        ),
      ),
    );
  }

  Widget _list(List<AppNotification> items) {
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        const _SectionLabel('Recent'),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        for (final n in items) ...[
          _NotificationRow(
            notification: n,
            unread: _notifications.unread(n),
            onTap: () => _open(n),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
      ],
    );
  }
}

/// Centres [child] on the whole screen rather than on the body below the app
/// bar (KB-09): bottom padding equal to the status bar + app bar height.
class _ScreenCentered extends StatelessWidget {
  const _ScreenCentered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top + kToolbarHeight;
    return LayoutBuilder(
      builder: (context, constraints) {
        // On short screens drop the offset so the content keeps its room.
        final offset = constraints.maxHeight > 480 ? topInset : 0.0;
        return Padding(
          padding: EdgeInsets.only(bottom: offset),
          child: Center(child: SingleChildScrollView(child: child)),
        );
      },
    );
  }
}

/// Local version of EmptyState for KB-09: bold title and 12 between title
/// and message. Otherwise the same as the shared widget.
class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onButton,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppText.h3.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          Text(message, style: AppText.body.copyWith(color: AppColors.textMuted), textAlign: TextAlign.center),
          if (buttonLabel != null) ...[
            const SizedBox(height: AppSpacing.lg),
            BffButton(label: buttonLabel!, onPressed: onButton, expand: false),
          ],
        ],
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
      child: Text(text, style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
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
