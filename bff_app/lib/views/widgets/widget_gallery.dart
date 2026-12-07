import 'package:flutter/material.dart';

import 'package:bff_app/core/theme/app_colors.dart';
import 'package:bff_app/core/theme/app_spacing.dart';
import 'package:bff_app/core/theme/app_text.dart';
import 'package:bff_app/views/widgets/widgets.dart';

/// Shows every shared widget on one page. Open it at /gallery
/// (in Chrome: add #/gallery to the end of the URL).
class WidgetGallery extends StatefulWidget {
  const WidgetGallery({super.key});

  @override
  State<WidgetGallery> createState() => _WidgetGalleryState();
}

class _WidgetGalleryState extends State<WidgetGallery> {
  int _stars = 0;
  bool _chipOn = true;
  BffTab _tab = BffTab.home;
  SearchField _search = SearchField.none;
  final _craving = TextEditingController(text: 'silog');
  final _budget = TextEditingController(text: '100');
  final _password = TextEditingController(text: 'User1234');

  @override
  void dispose() {
    _craving.dispose();
    _budget.dispose();
    _password.dispose();
    super.dispose();
  }

  Widget _section(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.h3),
          const SizedBox(height: AppSpacing.md),
          ...children.expand((w) => [w, const SizedBox(height: AppSpacing.md)]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BffAppBar(title: 'BFF widget gallery'),
      bottomNavigationBar: BffBottomNav(current: _tab, onTap: (t) => setState(() => _tab = t)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          _section('Logo', [
            Row(children: [
              const BffLogo(size: 88),
              const SizedBox(width: AppSpacing.lg),
              Container(color: AppColors.primary, padding: const EdgeInsets.all(8), child: const BffLogo(size: 72, mark: true)),
            ]),
          ]),
          _section('App bar', [
            SizedBox(
              height: kToolbarHeight,
              child: BffAppBar(
                title: 'Create account',
                showBack: true,
                onBack: () {},
                actions: [IconButton(icon: const Icon(Icons.more_vert), tooltip: 'More', onPressed: () {})],
              ),
            ),
          ]),
          _section('Buttons', [
            BffButton(label: 'Log in', onPressed: () {}),
            BffButton(label: 'Save place', icon: Icons.bookmark_border, kind: BffButtonKind.secondary, onPressed: () {}),
            BffButton(label: 'Reject', icon: Icons.close, kind: BffButtonKind.danger, onPressed: () {}),
            const BffButton(label: 'Disabled', onPressed: null),
            Row(children: [
              Expanded(child: BffButton(label: 'Clear', kind: BffButtonKind.secondary, onPressed: () {})),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: BffButton(label: 'Apply', onPressed: () {})),
            ]),
          ]),
          _section('Inputs (tap the eye to show the password)', [
            const BffInput(label: 'Email', hint: 'you@email.com'),
            BffInput(label: 'Password', hint: 'Enter your password', controller: _password, obscureText: true),
            const BffInput(label: 'Password', hint: 'Enter your password', obscureText: true, errorText: 'Wrong email or password'),
            const BffInput(label: 'Your review', hint: 'Share what you ate and how it was', maxLines: 3),
          ]),
          _section('Combined search (tap the pills)', [
            CombinedSearch(
              active: _search,
              craving: _craving.text,
              budget: _budget.text,
              cravingController: _craving,
              budgetController: _budget,
              onTapCraving: () => setState(() => _search = SearchField.craving),
              onTapBudget: () => setState(() => _search = SearchField.budget),
              onSubmitted: (_) => setState(() => _search = SearchField.none),
            ),
          ]),
          _section('Chips and badges', [
            BffChipGroup(children: [
              BffChip(label: 'Silog', selected: _chipOn, onTap: () => setState(() => _chipOn = !_chipOn)),
              const BffChip(label: 'Ulam'),
              const BffChip(label: 'Karinderya'),
            ]),
            const Wrap(spacing: 8, runSpacing: 8, children: [
              StatusBadge(SubmissionStatus.pending),
              StatusBadge(SubmissionStatus.approved),
              StatusBadge(SubmissionStatus.changesRequested),
              StatusBadge(SubmissionStatus.rejected),
            ]),
          ]),
          _section('Stars', [
            const StarRating(rating: 4.5, size: 16),
            StarRating(rating: _stars.toDouble(), size: 36, spacing: 8, onChanged: (v) => setState(() => _stars = v)),
          ]),
          _section('Cards', [
            MealCard(mealName: 'Tapsilog', placeName: "Kuya's Silogan", price: 85, rating: 4.8, distance: '500 m', onTap: () {}),
            PlaceCard(name: "Aling Nena's Karinderya", type: 'Karinderya', distance: '350 m', rating: 4.5, priceRange: '₱20–₱89', onTap: () {}),
          ]),
          _section('List group', [
            BffGroup(children: [
              BffListRow(icon: Icons.add, title: 'Contribute', subtitle: 'Add or update an establishment', onTap: () {}),
              BffListRow(icon: Icons.list, title: 'My submissions', subtitle: 'Track the status of your submissions', onTap: () {}),
              BffListRow(icon: Icons.logout, title: 'Log out', danger: true, onTap: () {}),
            ]),
          ]),
          _section('Sheet, dialog, toast', [
            BffButton(
              label: 'Open bottom sheet',
              kind: BffButtonKind.secondary,
              onPressed: () => showBffSheet(context, title: 'Smart filters', child: const BffChipGroup(children: [BffChip(label: 'Rice meals'), BffChip(label: 'Drinks')])),
            ),
            BffButton(
              label: 'Open dialog',
              kind: BffButtonKind.secondary,
              onPressed: () => showBffDialog(context, icon: Icons.location_on_outlined, title: 'Allow BFF to access this device’s location?', message: 'We use it to show nearby karinderyas.', cancelLabel: 'Don’t allow', confirmLabel: 'Allow'),
            ),
            BffButton(label: 'Show toast', kind: BffButtonKind.secondary, onPressed: () => showBffToast(context, 'Saved to favorites')),
          ]),
          _section('Empty state', [
            EmptyState(icon: Icons.bookmark_border, title: 'No saved items yet', message: 'Tap Save on a meal or place to keep it here.', buttonLabel: 'Find meals', onButton: () {}),
          ]),
        ],
      ),
    );
  }
}
