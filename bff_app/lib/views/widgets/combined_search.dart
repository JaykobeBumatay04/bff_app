import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';

enum SearchField { none, craving, budget }

const double _pillHeight = 46;

/// How far the active pill slides over the inactive one (RJ-01/02).
const double _overlap = 14;

/// The craving + budget search bar.
/// - active: none -> two equal pills (Home).
/// - active: craving or budget -> that pill grows, overlaps the other one and
///   becomes a text field (Search screen).
///
/// Only the pill draws a border: light normally, orange when focused, red on
/// error. The text field inside has no border or fill of its own.
class CombinedSearch extends StatelessWidget {
  const CombinedSearch({
    super.key,
    this.active = SearchField.none,
    this.craving = '',
    this.budget = '',
    this.cravingController,
    this.budgetController,
    this.onTapCraving,
    this.onTapBudget,
    this.onSubmitted,
    this.budgetError = false,
  });

  final SearchField active;
  final String craving;
  final String budget;
  final TextEditingController? cravingController;
  final TextEditingController? budgetController;
  final VoidCallback? onTapCraving;
  final VoidCallback? onTapBudget;
  final ValueChanged<String>? onSubmitted;
  final bool budgetError;

  @override
  Widget build(BuildContext context) {
    final cravingText = craving.isEmpty
        ? (active == SearchField.none ? "What's your craving?" : 'Craving')
        : craving;
    final budgetText = budget.isEmpty
        ? (active == SearchField.none ? 'Enter your Budget' : 'Budget')
        : '₱$budget';

    switch (active) {
      case SearchField.none:
        return Row(
          children: [
            Expanded(
              child: _Pill(
                text: cravingText,
                filled: craving.isNotEmpty,
                onTap: onTapCraving,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Pill(
                text: budgetText,
                filled: budget.isNotEmpty,
                onTap: onTapBudget,
              ),
            ),
          ],
        );
      case SearchField.craving:
        return _OverlapRow(
          activeOnLeft: true,
          active: _ActivePill(
            icon: Icons.restaurant,
            hint: "What's your craving?",
            controller: cravingController,
            onSubmitted: onSubmitted,
          ),
          inactive: _Pill(
            text: budgetText,
            filled: budget.isNotEmpty,
            onTap: onTapBudget,
            extraLeft: _overlap,
          ),
        );
      case SearchField.budget:
        return _OverlapRow(
          activeOnLeft: false,
          active: _ActivePill(
            icon: Icons.account_balance_wallet_outlined,
            hint: 'Enter your Budget',
            prefix: '₱',
            controller: budgetController,
            number: true,
            error: budgetError,
            onSubmitted: onSubmitted,
          ),
          inactive: _Pill(
            text: cravingText,
            filled: craving.isNotEmpty,
            onTap: onTapCraving,
            extraRight: _overlap,
          ),
        );
    }
  }
}

/// Lays out a 70 / 30 split where the active pill sits on top of the
/// inactive one's inner edge.
class _OverlapRow extends StatelessWidget {
  const _OverlapRow({
    required this.activeOnLeft,
    required this.active,
    required this.inactive,
  });

  final bool activeOnLeft;
  final Widget active;
  final Widget inactive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _pillHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final activeWidth = width * 0.7;
          final inactiveWidth = width - activeWidth + _overlap;
          return Stack(
            children: [
              Positioned(
                top: 0,
                bottom: 0,
                width: inactiveWidth,
                left: activeOnLeft ? null : 0,
                right: activeOnLeft ? 0 : null,
                child: inactive,
              ),
              Positioned(
                top: 0,
                bottom: 0,
                width: activeWidth,
                left: activeOnLeft ? 0 : null,
                right: activeOnLeft ? null : 0,
                child: active,
              ),
            ],
          );
        },
      ),
    );
  }
}

const double _textSize = 15;
const double _labelSize =
    14; // inactive pills: fits "What's your craving?" on Home
const double _lineHeight = 1.2;

/// Upward shift for the active pill's text field only (see _ActivePill).
const double _fieldNudge = -2.5;

/// One text style for everything inside the pills (typed text, hint, ₱
/// prefix, inactive label). Even leading splits the extra space equally above
/// and below the glyphs; Poppins otherwise carries extra bottom space that
/// pushes the text below the icon's center.
TextStyle _pillText({
  double size = _textSize,
  Color color = AppColors.textPrimary,
  FontWeight? weight,
}) {
  return AppText.body.copyWith(
    fontSize: size,
    height: _lineHeight,
    leadingDistribution: TextLeadingDistribution.even,
    color: color,
    fontWeight: weight,
  );
}

/// Forces every line to exactly size × 1.2, centered the same way, so the
/// field, its hint and the labels all get an identical line box.
StrutStyle _pillStrut({double size = _textSize}) {
  return StrutStyle(
    fontFamily: _pillText(size: size).fontFamily,
    fontSize: size,
    height: _lineHeight,
    leadingDistribution: TextLeadingDistribution.even,
    forceStrutHeight: true,
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.filled,
    this.onTap,
    this.extraLeft = 0,
    this.extraRight = 0,
  });

  final String text;
  final bool filled;
  final VoidCallback? onTap;

  /// Extra padding on the side hidden under the active pill.
  final double extraLeft;
  final double extraRight;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.screen,
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: _pillHeight,
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.only(
            left: 14 + extraLeft,
            right: 12 + extraRight,
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            strutStyle: _pillStrut(size: _labelSize),
            style: _pillText(
              size: _labelSize,
              color: filled ? AppColors.textPrimary : AppColors.textMuted,
              weight: filled ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivePill extends StatefulWidget {
  const _ActivePill({
    required this.icon,
    required this.hint,
    this.prefix,
    this.controller,
    this.number = false,
    this.error = false,
    this.onSubmitted,
  });

  final IconData icon;
  final String hint;
  final String? prefix;
  final TextEditingController? controller;
  final bool number;
  final bool error;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_ActivePill> createState() => _ActivePillState();
}

class _ActivePillState extends State<_ActivePill> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color borderColor;
    final double borderWidth;
    if (widget.error) {
      borderColor = AppColors.error;
      borderWidth = 2;
    } else if (_focus.hasFocus) {
      borderColor = AppColors.primary;
      borderWidth = 2;
    } else {
      borderColor = AppColors.border;
      borderWidth = 1.5;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: Container(
        height: _pillHeight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(widget.icon, size: 18, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              // Poppins glyphs sit low in their line box; nudge the field
              // (hint, typed text, cursor, ₱) up so it centers on the icon.
              // Paint-only shift: layout and tap area stay the same.
              child: Transform.translate(
                offset: const Offset(0, _fieldNudge),
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: widget.number
                      ? TextInputType.number
                      : TextInputType.text,
                  textInputAction: TextInputAction.search,
                  textAlignVertical: TextAlignVertical.center,
                  onSubmitted: widget.onSubmitted,
                  cursorColor: AppColors.primary,
                  style: _pillText(),
                  strutStyle: _pillStrut(),
                  decoration: InputDecoration(
                    isDense: true,
                    // Collapsed layout: no reserved label space above the text.
                    isCollapsed: true,
                    filled: false,
                    // ₱ sits inside the field so it shares the text's size and
                    // baseline. It shows once the field is focused or has text.
                    prefixText: widget.prefix,
                    prefixStyle: _pillText(),
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: _pillText(color: AppColors.textMuted),
                    hintMaxLines: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
