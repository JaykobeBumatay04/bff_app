import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';

/// Labeled text field with the BFF error style (red border + red message).
///
/// With [obscureText], the field gets an eye button on the right that
/// shows or hides the text.
class BffInput extends StatefulWidget {
  const BffInput({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.onChanged,
    this.prefixText,
    this.textInputAction,
    this.onSubmitted,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final String? prefixText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<BffInput> createState() => _BffInputState();
}

class _BffInputState extends State<BffInput> {
  /// Whether the text is currently hidden. Only used when obscureText is true.
  late bool _hidden = widget.obscureText;

  @override
  void didUpdateWidget(BffInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) _hidden = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final errorText = widget.errorText;
    final hasError = errorText != null && errorText.isNotEmpty;
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      borderSide: const BorderSide(color: AppColors.error, width: 1.5),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: AppText.caption.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: widget.controller,
          obscureText: widget.obscureText && _hidden,
          keyboardType: widget.keyboardType,
          // Password fields stay single-line even while the text is shown.
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          textInputAction: widget.textInputAction,
          style: AppText.body,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixText: widget.prefixText,
            enabledBorder: hasError ? errorBorder : null,
            focusedBorder: hasError ? errorBorder : null,
            suffixIcon: widget.obscureText
                ? IconButton(
                    icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    color: AppColors.textMuted,
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          BffErrorText(errorText),
        ],
      ],
    );
  }
}

/// Red info icon + message, used under fields and forms.
class BffErrorText extends StatelessWidget {
  const BffErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline, size: 14, color: AppColors.error),
        ),
        const SizedBox(width: 6),
        Expanded(child: Text(message, style: AppText.caption.copyWith(color: AppColors.error))),
      ],
    );
  }
}
