import 'package:flutter/material.dart';

/// The BFF logo (steam pin + bowl).
/// - BffLogo(size: 88): orange rounded app-icon tile (Login).
/// - BffLogo(size: 168, mark: true): white mark only, for orange backgrounds (Splash).
class BffLogo extends StatelessWidget {
  const BffLogo({super.key, this.size = 88, this.mark = false});

  final double size;
  final bool mark;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      mark ? 'assets/images/bff_logo_mark.png' : 'assets/images/bff_logo.png',
      width: size,
      height: size,
      semanticLabel: 'BFF logo',
    );
  }
}
