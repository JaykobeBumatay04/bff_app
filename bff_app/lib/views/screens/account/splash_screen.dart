import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bff_app/controllers/auth_controller.dart';
import 'package:bff_app/core/routes.dart';
import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';

/// KB-00 Splash. Goes to Login after 1.6 s, or right away on tap.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _delay = Duration(milliseconds: 1600);

  // Intro timing, in ms from the start of the splash.
  static const _cardInMs = 600;
  static const _taglineInMs = 400;

  Timer? _timer;
  bool _leaving = false;
  final _auth = AuthController();

  /// Runs for the whole splash; drives the intro and the progress bar.
  late final AnimationController _controller;
  late final Animation<double> _cardFade;
  late final Animation<double> _cardScale;
  late final Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_delay, _goToLogin);

    final total = _delay.inMilliseconds;
    _controller = AnimationController(vsync: this, duration: _delay)..forward();

    final cardInterval = Interval(0, _cardInMs / total, curve: Curves.easeOutCubic);
    _cardFade = CurvedAnimation(parent: _controller, curve: cardInterval);
    _cardScale = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: cardInterval),
    );
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: Interval(_cardInMs / total, (_cardInMs + _taglineInMs) / total, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _auth.dispose();
    super.dispose();
  }

  /// Login, or straight to the user's home when a session was restored at
  /// startup (main awaits AuthService.restoreSession before runApp).
  void _goToLogin() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    final user = _auth.currentUser;
    Navigator.pushReplacementNamed(context, user == null ? Routes.login : Routes.homeFor(user));
  }

  @override
  Widget build(BuildContext context) {
    const white = AppColors.textOnPrimary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _goToLogin,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/images/splash_bg_glass.jpg', fit: BoxFit.cover),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: _cardFade,
                      child: ScaleTransition(scale: _cardScale, child: const _GlassCard()),
                    ),
                    const SizedBox(height: 32),
                    FadeTransition(
                      opacity: _taglineFade,
                      child: Text(
                        'Eat Big, Spend Small',
                        style: AppText.body.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                          color: white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 44),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ProgressBar(progress: _controller),
                        const SizedBox(height: 28),
                        Text(
                          'BUDGET FRIENDLY FOOD',
                          style: AppText.caption.copyWith(
                            fontSize: 10,
                            height: 1.4,
                            letterSpacing: 3,
                            color: white.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frosted-glass tile holding the logo mark and "BFF".
class _GlassCard extends StatelessWidget {
  const _GlassCard();

  static const _radius = BorderRadius.all(Radius.circular(32));

  @override
  Widget build(BuildContext context) {
    const white = AppColors.textOnPrimary;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            width: 188,
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
            decoration: BoxDecoration(
              color: white.withValues(alpha: 0.16),
              borderRadius: _radius,
              border: Border.all(color: white.withValues(alpha: 0.35)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BffLogo(mark: true, size: 92),
                Text(
                  'BFF',
                  style: AppText.h1.copyWith(
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: 2,
                    color: white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 64×4 pill that fills from left to right as [progress] goes 0 → 1.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    const white = AppColors.textOnPrimary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Container(
        width: 64,
        height: 4,
        color: white.withValues(alpha: 0.3),
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: progress,
          builder: (context, _) => FractionallySizedBox(
            widthFactor: progress.value,
            heightFactor: 1,
            child: const ColoredBox(color: white),
          ),
        ),
      ),
    );
  }
}
