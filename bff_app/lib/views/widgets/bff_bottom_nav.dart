import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_text.dart';

enum BffTab { home, map, saved, account }

/// The 4-tab bottom navigation: Home, Map, Save, Account.
class BffBottomNav extends StatelessWidget {
  const BffBottomNav({super.key, required this.current, required this.onTap});

  final BffTab current;
  final ValueChanged<BffTab> onTap;

  static const _items = [
    (BffTab.home, Icons.home_outlined, 'Home'),
    (BffTab.map, Icons.map_outlined, 'Map'),
    (BffTab.saved, Icons.bookmark_border, 'Save'),
    (BffTab.account, Icons.person_outline, 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              for (final item in _items)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(item.$1),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.$2, size: 24, color: current == item.$1 ? AppColors.primary : AppColors.textMuted),
                          const SizedBox(height: 4),
                          Text(
                            item.$3,
                            style: AppText.caption.copyWith(
                              color: current == item.$1 ? AppColors.primary : AppColors.textMuted,
                              fontWeight: current == item.$1 ? FontWeight.w600 : FontWeight.w400,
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
