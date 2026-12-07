import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';

/// Skeleton loaders: grey blocks with a soft moving highlight, shown while a
/// list or page loads. Use the ready-made ones (SkeletonPlaceCard,
/// SkeletonListRow, SkeletonReviewItem, SkeletonEstablishment) or build your
/// own from SkeletonBox / SkeletonLine / SkeletonCircle inside a [Shimmer].
///
/// Every ready-made skeleton brings its own [Shimmer]; when you stack several,
/// wrap them in one [Shimmer] (e.g. [SkeletonList]) so the highlight moves
/// across them together.

const Color _base = Color(0xFFF1F3F5);
const Color _highlight = Color(0xFFFAFBFC);
const Duration _loop = Duration(milliseconds: 1200);

/// Animates one soft highlight across every skeleton block below it.
/// Nested Shimmers defer to the outermost one, so the band stays in sync.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _nested = false;

  Animation<double> get animation => _controller ?? kAlwaysDismissedAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nested = context.findAncestorStateOfType<_ShimmerState>() != null;
    if (!_nested && _controller == null) {
      _controller = AnimationController(vsync: this, duration: _loop)..repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_nested) return widget.child;
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(child: widget.child),
    );
  }
}

/// Paints one block. The gradient is laid out over the whole Shimmer area,
/// so neighbouring blocks share a single moving highlight.
class _SkeletonShape extends StatelessWidget {
  const _SkeletonShape({this.width, required this.height, this.radius = 0, this.circle = false});

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final shimmer = context.findRootAncestorStateOfType<_ShimmerState>();
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SkeletonPainter(
          shimmer: shimmer,
          blockContext: context,
          radius: radius,
          circle: circle,
        ),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter({
    required this.shimmer,
    required this.blockContext,
    required this.radius,
    required this.circle,
  }) : super(repaint: shimmer?.animation);

  final _ShimmerState? shimmer;
  final BuildContext blockContext;
  final double radius;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _base;

    final shimmerBox = shimmer != null && shimmer!.mounted ? shimmer!.context.findRenderObject() as RenderBox? : null;
    final blockBox = blockContext.findRenderObject() as RenderBox?;
    if (shimmerBox != null && blockBox != null && shimmerBox.hasSize && blockBox.attached) {
      final offset = blockBox.localToGlobal(Offset.zero, ancestor: shimmerBox);
      final area = Offset(-offset.dx, -offset.dy) & shimmerBox.size;
      // Band travels from fully left of the area to fully right of it.
      final t = Curves.easeInOut.transform(shimmer!.animation.value);
      paint.shader = LinearGradient(
        begin: const Alignment(-1, -0.3),
        end: const Alignment(1, 0.3),
        colors: const [_base, _highlight, _base],
        stops: const [0.35, 0.5, 0.65],
        transform: _SlideGradient(-1.2 + 2.4 * t),
      ).createShader(area);
    }

    final rect = Offset.zero & size;
    if (circle) {
      canvas.drawOval(rect, paint);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), paint);
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) =>
      old.shimmer != shimmer || old.radius != radius || old.circle != circle;
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.fraction);

  final double fraction;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * fraction, 0, 0);
}

/// A rounded grey rectangle. [width] null = full width.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = AppSpacing.radiusSm});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => _SkeletonShape(width: width ?? double.infinity, height: height, radius: radius);
}

/// A text-line placeholder. [width] null = full width.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.width, this.height = 12});

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) =>
      SkeletonBox(width: width, height: height, radius: AppSpacing.radiusFull);
}

/// A round placeholder (avatars, icon circles).
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => _SkeletonShape(width: size, height: size, circle: true);
}

/// White card frame like BffCard, for skeletons of card layouts.
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child, this.padding = const EdgeInsets.all(AppSpacing.md)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Place / meal card: 72 photo square, 3 lines and a price.
class SkeletonPlaceCard extends StatelessWidget {
  const SkeletonPlaceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: _SkeletonCard(
        child: Row(
          children: [
            SkeletonBox(width: 72, height: 72),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(widthFactor: 0.7, child: SkeletonLine(height: 14)),
                  SizedBox(height: AppSpacing.sm),
                  FractionallySizedBox(widthFactor: 0.45, child: SkeletonLine(height: 10)),
                  SizedBox(height: AppSpacing.sm + 2),
                  Row(
                    children: [
                      SkeletonLine(width: 70, height: 10),
                      Spacer(),
                      SkeletonLine(width: 48, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// List row: icon circle and two lines (notifications, submissions, queue).
/// [inGroup] = no card frame, for use inside a BffGroup-style container.
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({super.key, this.inGroup = false});

  final bool inGroup;

  @override
  Widget build(BuildContext context) {
    const row = Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md + 2),
      child: Row(
        children: [
          SkeletonCircle(size: 40),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(widthFactor: 0.6, child: SkeletonLine(height: 13)),
                SizedBox(height: AppSpacing.sm),
                FractionallySizedBox(widthFactor: 0.85, child: SkeletonLine(height: 10)),
              ],
            ),
          ),
        ],
      ),
    );
    return Shimmer(child: inGroup ? row : const _SkeletonCard(padding: EdgeInsets.zero, child: row));
  }
}

/// A white rounded group of [count] skeleton rows with dividers, like BffGroup.
class SkeletonListGroup extends StatelessWidget {
  const SkeletonListGroup({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < count; i++) ...[
              const SkeletonListRow(inGroup: true),
              if (i < count - 1) const Divider(height: 1, thickness: 1, color: AppColors.border),
            ],
          ],
        ),
      ),
    );
  }
}

/// Review item: avatar, name line, stars line and two text lines.
class SkeletonReviewItem extends StatelessWidget {
  const SkeletonReviewItem({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonCircle(size: 36),
                SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(width: 110, height: 13),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonLine(width: 150, height: 10),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            SkeletonLine(),
            SizedBox(height: AppSpacing.sm),
            FractionallySizedBox(widthFactor: 0.65, child: SkeletonLine()),
          ],
        ),
      ),
    );
  }
}

/// Establishment details: cover, title, rating, chips, buttons and menu rows.
class SkeletonEstablishment extends StatelessWidget {
  const SkeletonEstablishment({super.key, this.menuRows = 4});

  final int menuRows;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(height: 150, radius: AppSpacing.radiusMd),
          const SizedBox(height: AppSpacing.lg),
          const FractionallySizedBox(widthFactor: 0.7, child: SkeletonLine(height: 22)),
          const SizedBox(height: AppSpacing.md),
          const SkeletonLine(width: 180, height: 14),
          const SizedBox(height: AppSpacing.md),
          const Row(
            children: [
              SkeletonBox(width: 84, height: 30, radius: AppSpacing.radiusFull),
              SizedBox(width: AppSpacing.sm),
              SkeletonLine(width: 120),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Row(
            children: [
              Expanded(child: SkeletonBox(height: 46, radius: AppSpacing.radiusMd)),
              SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonBox(height: 46, radius: AppSpacing.radiusMd)),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SkeletonLine(width: 110, height: 18),
          const SizedBox(height: AppSpacing.sm),
          SkeletonMenuRows(count: menuRows),
        ],
      ),
    );
  }
}

/// Menu rows only (name + caption on the left, price on the right).
class SkeletonMenuRows extends StatelessWidget {
  const SkeletonMenuRows({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(widthFactor: 0.55, child: SkeletonLine(height: 13)),
                        SizedBox(height: AppSpacing.sm),
                        FractionallySizedBox(widthFactor: 0.3, child: SkeletonLine(height: 10)),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSpacing.md),
                  SkeletonLine(width: 44, height: 13),
                ],
              ),
            ),
            if (i < count - 1) const Divider(height: 1, thickness: 1, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

/// [count] copies of [item] with a gap, sharing one moving highlight.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, required this.item, this.count = 4, this.gap = AppSpacing.md});

  final Widget item;
  final int count;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < count; i++) ...[
            item,
            if (i < count - 1) SizedBox(height: gap),
          ],
        ],
      ),
    );
  }
}

/// Crossfades between states (loading → content, empty → list, error →
/// content). Give each state a different [stateKey].
class BffFadeSwitcher extends StatelessWidget {
  const BffFadeSwitcher({super.key, required this.stateKey, required this.child});

  final Object stateKey;
  final Widget child;

  static const duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      // passthrough keeps the parent's constraints, so full-screen bodies still
      // fill and inline sections inside a ListView still size to content.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        fit: StackFit.passthrough,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}
