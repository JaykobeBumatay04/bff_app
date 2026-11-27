import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';

/// KB-00 Splash. Goes to Login after 1.6 s, or right away on tap.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _delay = Duration(milliseconds: 1600);

  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_delay, _goToLogin);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _goToLogin() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    Navigator.pushReplacementNamed(context, Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _goToLogin,
          child: Stack(
            children: [
              const Positioned.fill(child: _SplashBackground()),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BffLogo(mark: true, size: 168),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'BFF',
                      style: AppText.h1.copyWith(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Eat Big, Spend Small',
                      style: AppText.body.copyWith(fontSize: 16, color: AppColors.textOnPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft lighter circles and faint food icons. Positions come from the
/// 360×800 mockup and scale with the screen.
class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  static const double _designW = 360;
  static const double _designH = 800;

  // (center x, center y, radius) in mockup dp.
  static const _circles = <(double, double, double)>[
    (340, 60, 150),
    (50, 140, 20),
    (285, 675, 35),
    (30, 740, 180),
  ];

  // (icon, center x, center y, size) in mockup dp.
  static const _icons = <(IconData, double, double, double)>[
    (Icons.restaurant, 52, 85, 26),
    (Icons.bookmark_border, 171, 106, 22),
    (Icons.schedule, 241, 160, 20),
    (Icons.star_border, 75, 260, 20),
    (Icons.place_outlined, 314, 263, 24),
    (Icons.search, 62, 481, 20),
    (Icons.account_balance_wallet_outlined, 300, 535, 24),
    (Icons.star_border, 219, 569, 16),
    (Icons.place_outlined, 131, 710, 20),
    (Icons.restaurant, 311, 712, 24),
  ];

  @override
  Widget build(BuildContext context) {
    final circleColor = AppColors.textOnPrimary.withValues(alpha: 0.14);
    final iconColor = AppColors.textOnPrimary.withValues(alpha: 0.35);

    return LayoutBuilder(
      builder: (context, constraints) {
        final sx = constraints.maxWidth / _designW;
        final sy = constraints.maxHeight / _designH;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final (x, y, r) in _circles)
              Positioned(
                left: x * sx - r * sx,
                top: y * sy - r * sx,
                width: r * 2 * sx,
                height: r * 2 * sx,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
                ),
              ),
            for (final (icon, x, y, size) in _icons)
              Positioned(
                left: x * sx - size / 2,
                top: y * sy - size / 2,
                child: Icon(icon, size: size, color: iconColor),
              ),
          ],
        );
      },
    );
  }
}
