import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/admin_controller.dart';

/// JD-00 Admin dashboard.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _adminState = AdminState.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _adminState.load();
    });
  }

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await showBffDialog(
      context,
      icon: Icons.logout,
      iconColor: AppColors.error,
      iconBackground: const Color(0xFFFFF5F5),
      title: 'Log out?',
      message: 'You’ll need to log in again to review submissions.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Log out',
      confirmKind: BffButtonKind.danger,
    );
    if (confirmed != true || !context.mounted) return;

    await AppState.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Admin', showBack: false),
        body: ListenableBuilder(
          listenable: _adminState,
          builder: (context, _) {
            final pending = _adminState.pendingCount;
            final waitingText =
                pending == 1 ? '1 submission waiting' : '$pending submissions waiting';
            // First load: nothing counted yet, so show skeleton stats, not zeros.
            final firstLoad = _adminState.isLoading &&
                pending == 0 &&
                _adminState.approvedToday == 0 &&
                _adminState.rejectedToday == 0;

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _adminState.load(force: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  Text(
                    'Hello, Admin',
                    style: AppText.h1.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    "Here's what needs checking today.",
                    style: AppText.body.copyWith(fontSize: 13, color: AppColors.textMuted),
                  ),
                  if (_adminState.error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    BffErrorText(_adminState.error!),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  BffFadeSwitcher(
                    stateKey: firstLoad ? 'loading' : 'stats',
                    child: firstLoad
                        ? const Shimmer(
                            child: Row(
                              children: [
                                Expanded(child: _StatCardSkeleton()),
                                SizedBox(width: AppSpacing.sm),
                                Expanded(child: _StatCardSkeleton()),
                                SizedBox(width: AppSpacing.sm),
                                Expanded(child: _StatCardSkeleton()),
                              ],
                            ),
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _StatCard(
                                  count: pending,
                                  color: AppColors.primary,
                                  label: 'Pending',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _StatCard(
                                  count: _adminState.approvedToday,
                                  color: AppColors.secondary,
                                  label: 'Approved today',
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _StatCard(
                                  count: _adminState.rejectedToday,
                                  color: AppColors.error,
                                  label: 'Rejected today',
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.format_list_bulleted,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Review queue',
                                    style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  Text(waitingText, style: AppText.caption),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        BffButton(
                          label: 'Open review queue',
                          onPressed: () => Navigator.pushNamed(context, Routes.reviewQueue),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BffGroup(
                    children: [
                      BffListRow(
                        icon: Icons.logout,
                        title: 'Log out',
                        danger: true,
                        onTap: () => _logOut(context),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Loading placeholder with the same size as [_StatCard].
class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const BffCard(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 4),
          SkeletonLine(width: 28, height: 20),
          SizedBox(height: 8),
          SkeletonLine(width: 64, height: 10),
          SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.count,
    required this.color,
    required this.label,
  });

  final int count;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: AppText.h2.copyWith(fontWeight: FontWeight.w700, color: color),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}
