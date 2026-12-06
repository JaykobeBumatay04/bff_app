import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';

/// Local building blocks for the Contribute screens (KE-01 to KE-14).
/// Kept here (not in core/widgets) so other features are unaffected.

const Color _errorTint = Color(0xFFFFF5F5);
const Color _infoTint = Color(0xFFE7F5FF);
const Color _mapBlock = Color(0xFFE9ECEF);

/// "Karinderya · P. Noval St." from a type and a full address.
String placeSubtitle(String type, String address) {
  final street = address.split(',').first.trim();
  if (street.isEmpty) return type;
  if (type.isEmpty) return street;
  return '$type · $street';
}

/// Rounded light-orange tile with an orange icon (KE-01, KE-03).
class ContributeIconTile extends StatelessWidget {
  const ContributeIconTile(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 22, color: AppColors.primary),
    );
  }
}

/// Stand-alone option card: icon tile, bold title, muted subtitle, chevron.
class ContributeOptionCard extends StatelessWidget {
  const ContributeOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BffCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          ContributeIconTile(icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption.copyWith(fontSize: 13, height: 18 / 13)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

/// Light-orange header with photo placeholder, place name and "Type · Street".
class PlaceHeaderCard extends StatelessWidget {
  const PlaceHeaderCard({super.key, required this.name, this.type = '', this.address = ''});

  final String name;
  final String type;
  final String address;

  @override
  Widget build(BuildContext context) {
    final subtitle = placeSubtitle(type, address);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          const PhotoBox(width: 40, height: 40, label: ''),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppText.bodyMedium.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.caption.copyWith(fontSize: 13)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bold section heading used above chips, map pin, lists.
class ContributeSectionTitle extends StatelessWidget {
  const ContributeSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700));
  }
}

/// Screen heading + muted subtitle (KE-01, KE-09).
class ContributeHeading extends StatelessWidget {
  const ContributeHeading({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.h3.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.xs),
        Text(subtitle, style: AppText.body.copyWith(color: AppColors.textMuted)),
      ],
    );
  }
}

/// Dashed orange outline button with a "+" (KE-04 Add dish).
class DashedAddButton extends StatelessWidget {
  const DashedAddButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add, size: 20, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Text(label, style: AppText.button.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppSpacing.radiusMd),
    ).deflate(0.6);
    final path = Path()..addRRect(rrect);
    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Compact search field with a leading search icon (KE-02).
class ContributeSearchField extends StatelessWidget {
  const ContributeSearchField({super.key, required this.controller, required this.hint, this.onChanged});

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: AppText.body,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
      ),
    );
  }
}

/// Small price input box. [highlighted] gives the orange border + bold text
/// used for prices that differ from the current one (KE-05).
class PriceBox extends StatelessWidget {
  const PriceBox({
    super.key,
    required this.controller,
    this.hint,
    this.highlighted = false,
    this.priceStyle = false,
    this.onChanged,
    this.width = 96,
  });

  final TextEditingController controller;
  final String? hint;
  final bool highlighted;

  /// Green bold text like AppText.price (KE-04 menu rows).
  final bool priceStyle;
  final ValueChanged<String>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    final TextStyle style;
    if (priceStyle) {
      style = AppText.price.copyWith(fontSize: 15);
    } else if (highlighted) {
      style = AppText.body.copyWith(fontSize: 15, fontWeight: FontWeight.w700);
    } else {
      style = AppText.body.copyWith(fontSize: 15);
    }
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      borderSide: highlighted
          ? const BorderSide(color: AppColors.primary, width: 1.5)
          : const BorderSide(color: AppColors.border),
    );
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: style,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          hintText: hint,
          prefixText: '₱',
          prefixStyle: style,
          enabledBorder: border,
        ),
      ),
    );
  }
}

enum NoteTone { info, error, success }

/// Tinted note card: icon + bold colored title + body (KE-12/13/14).
class ContributeNoteCard extends StatelessWidget {
  const ContributeNoteCard({super.key, required this.tone, required this.title, required this.message});

  final NoteTone tone;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (tone) {
      NoteTone.info => (_infoTint, AppColors.info, Icons.info_outline),
      NoteTone.error => (_errorTint, AppColors.error, Icons.info_outline),
      NoteTone.success => (AppColors.secondaryLight, AppColors.secondary, Icons.check_circle_outline),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppSpacing.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppText.bodyMedium.copyWith(color: fg, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: AppText.body.copyWith(fontSize: 15, height: 22 / 15)),
        ],
      ),
    );
  }
}

/// Light-red banner at the top of a form with errors (KE-08).
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(color: _errorTint, borderRadius: BorderRadius.circular(AppSpacing.radiusMd)),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.bodyMedium.copyWith(color: AppColors.error, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Map-style preview tile that opens the pin picker (KE-07 / KE-08).
class MapPinTile extends StatelessWidget {
  const MapPinTile({super.key, required this.pin, required this.onTap, this.hasError = false});

  final LatLng? pin;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final pin = this.pin;
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(
          color: hasError ? AppColors.error : AppColors.border,
          width: hasError ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 112,
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _MapGridPainter())),
              Center(
                child: pin == null
                    ? Text(
                        'Tap to set pin',
                        style: AppText.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : const Padding(
                        padding: EdgeInsets.only(bottom: 18),
                        child: Icon(Icons.location_on_outlined, size: 34, color: AppColors.primary),
                      ),
              ),
              if (pin != null)
                Positioned(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Align(
                    alignment: Alignment.center,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)} · Tap to adjust',
                        style: AppText.caption.copyWith(fontSize: 11, color: AppColors.primary),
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

/// Gray blocks separated by white "streets", like the mockup map tile.
class _MapGridPainter extends CustomPainter {
  const _MapGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _mapBlock;
    const street = 8.0;
    final cols = [0.0, size.width * 0.25, size.width * 0.72, size.width];
    final rows = [0.0, size.height * 0.27, size.height * 0.7, size.height];
    for (var c = 0; c < cols.length - 1; c++) {
      for (var r = 0; r < rows.length - 1; r++) {
        final left = cols[c] + (c == 0 ? 0 : street / 2);
        final right = cols[c + 1] - (c == cols.length - 2 ? 0 : street / 2);
        final top = rows[r] + (r == 0 ? 0 : street / 2);
        final bottom = rows[r + 1] - (r == rows.length - 2 ? 0 : street / 2);
        canvas.drawRect(Rect.fromLTRB(left, top, right, bottom), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
