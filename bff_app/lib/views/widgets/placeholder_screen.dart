import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/bff_app_bar.dart';

/// A button on a placeholder screen that opens another route.
class NextLink {
  const NextLink(this.label, this.route);
  final String label;
  final String route;
}

/// Temporary screen. Each member replaces their placeholders with the real
/// screens, keeping the same route names.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.ids,
    required this.name,
    required this.owner,
    this.next = const [],
  });

  final String ids;
  final String name;
  final String owner;
  final List<NextLink> next;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BffAppBar(title: name),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(ids, style: AppText.h1.copyWith(color: AppColors.primary)),
          const SizedBox(height: 4),
          Text('To be built by $owner', style: AppText.caption),
          const SizedBox(height: 24),
          for (final link in next)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, link.route),
                child: Text(link.label),
              ),
            ),
        ],
      ),
    );
  }
}
