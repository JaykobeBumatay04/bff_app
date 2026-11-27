import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

enum SearchField { none, craving, budget }

/// The craving + budget search bar.
/// - active: none -> two equal pills (Home).
/// - active: craving or budget -> that pill grows and becomes a text field (Search screen).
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
    final cravingText = craving.isEmpty ? (active == SearchField.none ? "What's your craving?" : 'Craving') : craving;
    final budgetText = budget.isEmpty ? (active == SearchField.none ? 'Enter your Budget' : 'Budget') : '₱$budget';

    switch (active) {
      case SearchField.none:
        return Row(
          children: [
            Expanded(child: _Pill(text: cravingText, filled: craving.isNotEmpty, onTap: onTapCraving)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _Pill(text: budgetText, filled: budget.isNotEmpty, onTap: onTapBudget)),
          ],
        );
      case SearchField.craving:
        return Row(
          children: [
            Expanded(
              flex: 7,
              child: _ActivePill(
                icon: Icons.restaurant,
                hint: "What's your craving?",
                controller: cravingController,
                onSubmitted: onSubmitted,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(flex: 3, child: _Pill(text: budgetText, filled: budget.isNotEmpty, onTap: onTapBudget)),
          ],
        );
      case SearchField.budget:
        return Row(
          children: [
            Expanded(flex: 3, child: _Pill(text: cravingText, filled: craving.isNotEmpty, onTap: onTapCraving)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 7,
              child: _ActivePill(
                icon: Icons.account_balance_wallet_outlined,
                hint: 'Enter your Budget',
                prefix: '₱',
                controller: budgetController,
                number: true,
                error: budgetError,
                onSubmitted: onSubmitted,
              ),
            ),
          ],
        );
    }
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.filled, this.onTap});

  final String text;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.screen,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              fontSize: 13,
              color: filled ? AppColors.textPrimary : AppColors.textMuted,
              fontWeight: filled ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivePill extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final color = error ? AppColors.error : AppColors.primary;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          if (prefix != null) Text(prefix!, style: AppText.bodyMedium),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: number ? TextInputType.number : TextInputType.text,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              style: AppText.bodyMedium,
              decoration: InputDecoration.collapsed(hintText: hint, hintStyle: AppText.body.copyWith(color: AppColors.textMuted)),
            ),
          ),
        ],
      ),
    );
  }
}
