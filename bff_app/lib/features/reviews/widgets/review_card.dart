import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/app_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../models/review.dart';

/// One review in the list (CO-01, CO-07): avatar, name, stars, time,
/// comment and an optional 72×72 photo. Flat, with a divider below.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final Review review;

  static const double _avatarSize = 36;
  static const double _photoSize = 72;

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    String ago(int n, String unit) => '$n $unit${n == 1 ? '' : 's'} ago';

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return ago(diff.inMinutes, 'min');
    if (diff.inDays < 1) return ago(diff.inHours, 'hour');
    if (diff.inDays < 7) return ago(diff.inDays, 'day');
    if (diff.inDays < 30) return ago(diff.inDays ~/ 7, 'week');
    if (diff.inDays < 365) return ago(diff.inDays ~/ 30, 'month');
    return ago(diff.inDays ~/ 365, 'year');
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    String currentAuthId = '';
    try {
      currentAuthId = Supabase.instance.client.auth.currentUser?.id ?? '';
    } catch (_) {}

    final isMine = currentAuthId.isNotEmpty && review.userId == currentAuthId;
    final appName = AppState.instance.currentUser?.name.trim() ?? '';
    final baseName = (isMine && review.userName == 'Thomasian' && appName.isNotEmpty)
        ? appName
        : review.userName;
    final displayName = isMine ? '$baseName (You)' : baseName;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: _avatarSize,
                height: _avatarSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isMine ? AppColors.primary : AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _initials(baseName),
                  style: AppText.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isMine ? AppColors.textOnPrimary : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        StarRating(rating: review.rating.toDouble(), size: 13),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _timeAgo(review.createdAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(review.comment, style: AppText.body.copyWith(fontSize: 15, height: 21 / 15)),
          if (review.hasLocalPhoto) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: Image.memory(
                review.photoBytes!,
                width: _photoSize,
                height: _photoSize,
                fit: BoxFit.cover,
              ),
            ),
          ] else if (review.hasNetworkPhoto) ...[
            const SizedBox(height: AppSpacing.sm),
            PhotoBox(
              width: _photoSize,
              height: _photoSize,
              imageUrl: review.photoUrl,
              label: '',
              radius: AppSpacing.radiusSm,
            ),
          ],
        ],
      ),
    );
  }
}
