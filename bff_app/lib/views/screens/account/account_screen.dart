import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/controllers/app_state.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';
import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/models/auth_user.dart';

/// KB-10 Account.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _auth = AuthController();

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  void _onTabTap(BuildContext context, BffTab tab) {
    final route = switch (tab) {
      BffTab.home => Routes.home,
      BffTab.map => Routes.map,
      BffTab.saved => Routes.saved,
      BffTab.account => null,
    };
    if (route != null) Navigator.pushReplacementNamed(context, route);
  }

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await showBffDialog(
      context,
      icon: Icons.logout,
      iconColor: AppColors.error,
      iconBackground: const Color(0xFFFFF5F5),
      title: 'Log out?',
      message: 'You’ll need to log in again to contribute or track your submissions.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Log out',
      confirmKind: BffButtonKind.danger,
    );
    if (confirmed != true || !context.mounted) return;

    // Through AppState so its listeners are notified, as before.
    await AppState.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    // Never null here: the route guard and AuthGate only build Account for
    // a signed-in user.
    final user = _auth.currentUser;
    if (user == null) return const SizedBox.shrink();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Account', showBack: false),
        bottomNavigationBar: BffBottomNav(
          current: BffTab.account,
          onTap: (tab) => _onTabTap(context, tab),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.xl,
          ),
          children: [
            _ProfileCard(user: user),
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text('Contributions', style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
            ),
            BffGroup(
              children: [
                _AccountRow(
                  icon: Icons.add,
                  title: 'Contribute',
                  subtitle: 'Add or update an establishment',
                  onTap: () => Navigator.pushNamed(context, Routes.contribute),
                ),
                _AccountRow(
                  icon: Icons.format_list_bulleted,
                  title: 'My submissions',
                  subtitle: 'Track the status of your submissions',
                  onTap: () => Navigator.pushNamed(context, Routes.mySubmissions),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            BffGroup(
              children: [
                _AccountRow(
                  icon: Icons.logout,
                  // KB-10: arrow points left, out of a bracket on the right.
                  flipIcon: true,
                  title: 'Log out',
                  danger: true,
                  onTap: () => _logOut(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Local version of BffListRow for KB-10: 15px titles, 13px subtitles and
/// 14 vertical padding (70px rows). danger = red icon and title, no chevron.
class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.danger = false,
    this.flipIcon = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;
  final bool flipIcon;

  @override
  Widget build(BuildContext context) {
    final accent = danger ? AppColors.error : AppColors.primary;
    final iconWidget = Icon(icon, size: 20, color: accent);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: danger ? const Color(0xFFFFF5F5) : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: flipIcon ? Transform.flip(flipX: true, child: iconWidget) : iconWidget,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.bodyMedium.copyWith(
                      fontSize: 15,
                      color: danger ? AppColors.error : AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppText.body.copyWith(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ],
              ),
            ),
            if (!danger) ...[
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final AuthUser user;

  /// The profile name, or the email's name part when the profile has none.
  String get _name {
    final name = user.name.trim();
    if (name.isNotEmpty) return name;
    final local = user.email.split('@').first;
    return local.isEmpty ? user.email : local;
  }

  /// First letters of the first and last words, e.g. "Ana Santos" → "AS".
  String get _initials {
    final words = _name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return BffCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: Text(
                _initials,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w700, color: AppColors.textOnPrimary),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
