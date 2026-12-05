import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'contribute_state.dart';

/// Passed when opening any form from KE-14 "Edit and resubmit".
class ResubmitArgs {
  const ResubmitArgs({
    required this.submission,
    this.establishment,
  });

  final UserSubmission submission;
  final EstablishmentOption? establishment;
}

class _MealRowControllers {
  _MealRowControllers({
    required this.name,
    required this.price,
    this.currentPrice,
    this.isExisting = false,
  })  : nameCtrl = TextEditingController(text: name),
        priceCtrl = TextEditingController(text: price);

  final String name;
  final String price;
  final String? currentPrice;
  final bool isExisting;
  final TextEditingController nameCtrl;
  final TextEditingController priceCtrl;

  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
  }
}

/// KE-04 Update menu.
class UpdateMenuScreen extends StatefulWidget {
  const UpdateMenuScreen({super.key});

  @override
  State<UpdateMenuScreen> createState() => _UpdateMenuScreenState();
}

class _UpdateMenuScreenState extends State<UpdateMenuScreen> {
  final List<_MealRowControllers> _items = [];
  EstablishmentOption? _place;
  String? _resubmitId;
  String? _formError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ResubmitArgs) {
      _resubmitId = args.submission.id;
      _place = args.establishment ??
          EstablishmentOption(
            id: args.submission.establishmentId ?? '',
            name: args.submission.placeName,
            type: 'Karinderya',
            address: '',
            hours: '',
            contact: '',
            priceRange: '',
          );
      for (final row in args.submission.rows) {
        final rawPrice = row.submittedValue.replaceAll(RegExp(r'[^0-9.]'), '');
        _items.add(
          _MealRowControllers(
            name: row.label,
            price: rawPrice,
            currentPrice: row.currentValue,
            isExisting: row.currentValue != null && row.currentValue != '—',
          ),
        );
      }
    } else if (args is EstablishmentOption) {
      _place = args;
      for (final meal in args.meals) {
        final numeric = meal.price % 1 == 0
            ? meal.price.toInt().toString()
            : meal.price.toStringAsFixed(2);
        _items.add(
          _MealRowControllers(
            name: meal.name,
            price: numeric,
            currentPrice: meal.formattedPrice,
            isExisting: true,
          ),
        );
      }
    }

    if (_items.isEmpty) {
      _items.add(_MealRowControllers(name: '', price: '', currentPrice: '—'));
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _addDish() {
    setState(() {
      _formError = null;
      _items.add(_MealRowControllers(name: '', price: '', currentPrice: '—'));
    });
  }

  void _removeDish(int index) {
    setState(() {
      _items[index].dispose();
      _items.removeAt(index);
    });
  }

  void _continueToReview() {
    FocusScope.of(context).unfocus();
    final place = _place;
    if (place == null) return;

    final rows = <ContributionPayloadRow>[];
    for (final item in _items) {
      final dishName = item.nameCtrl.text.trim();
      final priceNum = double.tryParse(item.priceCtrl.text.trim());
      if (dishName.isEmpty || priceNum == null || priceNum <= 0) {
        setState(() => _formError = 'Please enter a dish name and valid price for every item.');
        return;
      }

      final formatted = priceNum % 1 == 0
          ? '₱${priceNum.toInt()}'
          : '₱${priceNum.toStringAsFixed(2)}';
      final current = item.currentPrice ?? '—';
      final changed = !item.isExisting || current != formatted;

      rows.add(
        ContributionPayloadRow(
          label: dishName,
          currentValue: current,
          submittedValue: formatted,
          changed: changed,
        ),
      );
    }

    if (!rows.any((r) => r.changed)) {
      setState(() => _formError = 'Add at least one new dish or update a price before continuing.');
      return;
    }

    Navigator.pushNamed(
      context,
      Routes.reviewSubmission,
      arguments: ContributionDraft(
        kind: ContributionKind.menuUpdate,
        placeName: place.name,
        establishmentId: place.id,
        resubmitSubmissionId: _resubmitId,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Update menu'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              _place?.name ?? 'Establishment',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Add new meals or edit existing menu items.',
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < _items.length; i++) ...[
              BffCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _items[i].isExisting ? 'Existing item' : 'New dish',
                            style: AppText.caption.copyWith(
                              color: _items[i].isExisting ? AppColors.textMuted : AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!_items[i].isExisting && _items.length > 1)
                          GestureDetector(
                            onTap: () => _removeDish(i),
                            child: Text(
                              'Remove',
                              style: AppText.caption.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    BffInput(
                      label: 'Dish name',
                      hint: 'e.g. Longsilog',
                      controller: _items[i].nameCtrl,
                      onChanged: (_) {
                        if (_formError != null) setState(() => _formError = null);
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    BffInput(
                      label: 'Price',
                      hint: '75',
                      prefixText: '₱ ',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      controller: _items[i].priceCtrl,
                      onChanged: (_) {
                        if (_formError != null) setState(() => _formError = null);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            BffButton(
              label: '+ Add dish',
              kind: BffButtonKind.secondary,
              onPressed: _addDish,
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              BffErrorText(_formError!),
            ],
            const SizedBox(height: AppSpacing.xl),
            BffButton(label: 'Continue', onPressed: _continueToReview),
          ],
        ),
      ),
    );
  }
}

/// KE-05 Update prices.
class UpdatePricesScreen extends StatefulWidget {
  const UpdatePricesScreen({super.key});

  @override
  State<UpdatePricesScreen> createState() => _UpdatePricesScreenState();
}

class _UpdatePricesScreenState extends State<UpdatePricesScreen> {
  final List<_MealRowControllers> _items = [];
  EstablishmentOption? _place;
  String? _resubmitId;
  String? _formError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ResubmitArgs) {
      _resubmitId = args.submission.id;
      _place = args.establishment ??
          EstablishmentOption(
            id: args.submission.establishmentId ?? '',
            name: args.submission.placeName,
            type: 'Karinderya',
            address: '',
            hours: '',
            contact: '',
            priceRange: '',
          );
      for (final row in args.submission.rows) {
        final rawPrice = row.submittedValue.replaceAll(RegExp(r'[^0-9.]'), '');
        _items.add(
          _MealRowControllers(
            name: row.label,
            price: rawPrice,
            currentPrice: row.currentValue ?? '₱0',
            isExisting: true,
          ),
        );
      }
    } else if (args is EstablishmentOption) {
      _place = args;
      for (final meal in args.meals) {
        final numeric = meal.price % 1 == 0
            ? meal.price.toInt().toString()
            : meal.price.toStringAsFixed(2);
        _items.add(
          _MealRowControllers(
            name: meal.name,
            price: numeric,
            currentPrice: meal.formattedPrice,
            isExisting: true,
          ),
        );
      }
    }

    if (_items.isEmpty) {
      _items.add(
        _MealRowControllers(
          name: 'Regular Meal',
          price: '',
          currentPrice: '₱65',
          isExisting: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _continueToReview() {
    FocusScope.of(context).unfocus();
    final place = _place;
    if (place == null) return;

    final rows = <ContributionPayloadRow>[];
    var anyChanged = false;

    for (final item in _items) {
      final priceNum = double.tryParse(item.priceCtrl.text.trim());
      if (priceNum == null || priceNum <= 0) {
        setState(() => _formError = 'Please enter a valid price for ${item.name}.');
        return;
      }

      final formatted = priceNum % 1 == 0
          ? '₱${priceNum.toInt()}'
          : '₱${priceNum.toStringAsFixed(2)}';
      final current = item.currentPrice ?? '₱0';
      final changed = current != formatted;
      if (changed) anyChanged = true;

      rows.add(
        ContributionPayloadRow(
          label: item.name,
          currentValue: current,
          submittedValue: formatted,
          changed: changed,
        ),
      );
    }

    if (!anyChanged) {
      setState(() => _formError = 'Change at least one price before continuing.');
      return;
    }

    Navigator.pushNamed(
      context,
      Routes.reviewSubmission,
      arguments: ContributionDraft(
        kind: ContributionKind.priceChange,
        placeName: place.name,
        establishmentId: place.id,
        resubmitSubmissionId: _resubmitId,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Update prices'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              _place?.name ?? 'Establishment',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Enter the updated prices for any meals that changed.',
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final item in _items) ...[
              BffCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          'Current: ${item.currentPrice ?? '—'}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    BffInput(
                      label: 'New price',
                      hint: '70',
                      prefixText: '₱ ',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      controller: item.priceCtrl,
                      onChanged: (_) {
                        if (_formError != null) setState(() => _formError = null);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_formError != null) ...[
              BffErrorText(_formError!),
              const SizedBox(height: AppSpacing.md),
            ],
            const SizedBox(height: AppSpacing.sm),
            BffButton(label: 'Continue', onPressed: _continueToReview),
          ],
        ),
      ),
    );
  }
}

/// KE-06 Update info.
class UpdateInfoScreen extends StatefulWidget {
  const UpdateInfoScreen({super.key});

  @override
  State<UpdateInfoScreen> createState() => _UpdateInfoScreenState();
}

class _UpdateInfoScreenState extends State<UpdateInfoScreen> {
  final _addressCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();

  EstablishmentOption? _place;
  String? _resubmitId;
  String? _formError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ResubmitArgs) {
      _resubmitId = args.submission.id;
      _place = args.establishment ??
          EstablishmentOption(
            id: args.submission.establishmentId ?? '',
            name: args.submission.placeName,
            type: 'Karinderya',
            address: '',
            hours: '',
            contact: '',
            priceRange: '',
          );
      for (final row in args.submission.rows) {
        final key = row.label.toLowerCase();
        if (key == 'address' || key == 'location') _addressCtrl.text = row.submittedValue;
        if (key == 'hours') _hoursCtrl.text = row.submittedValue;
        if (key == 'contact') _contactCtrl.text = row.submittedValue;
      }
    } else if (args is EstablishmentOption) {
      _place = args;
      _addressCtrl.text = args.address;
      _hoursCtrl.text = args.hours;
      _contactCtrl.text = args.contact;
    }
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _hoursCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  void _continueToReview() {
    FocusScope.of(context).unfocus();
    final place = _place;
    if (place == null) return;

    final address = _addressCtrl.text.trim();
    final hours = _hoursCtrl.text.trim();
    final contact = _contactCtrl.text.trim();

    if (address.isEmpty && hours.isEmpty && contact.isEmpty) {
      setState(() => _formError = 'Please fill in at least one field.');
      return;
    }

    final rows = <ContributionPayloadRow>[
      ContributionPayloadRow(
        label: 'Address',
        currentValue: place.address.isEmpty ? '—' : place.address,
        submittedValue: address.isEmpty ? '—' : address,
        changed: address != place.address,
      ),
      ContributionPayloadRow(
        label: 'Hours',
        currentValue: place.hours.isEmpty ? '—' : place.hours,
        submittedValue: hours.isEmpty ? '—' : hours,
        changed: hours != place.hours,
      ),
      ContributionPayloadRow(
        label: 'Contact',
        currentValue: place.contact.isEmpty ? '—' : place.contact,
        submittedValue: contact.isEmpty ? '—' : contact,
        changed: contact != place.contact,
      ),
    ];

    if (!rows.any((r) => r.changed)) {
      setState(() => _formError = 'Update at least one detail before continuing.');
      return;
    }

    Navigator.pushNamed(
      context,
      Routes.reviewSubmission,
      arguments: ContributionDraft(
        kind: ContributionKind.businessInfo,
        placeName: place.name,
        establishmentId: place.id,
        resubmitSubmissionId: _resubmitId,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Update info'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              _place?.name ?? 'Establishment',
              style: AppText.h3.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Correct the address, operating hours, or phone number.',
              style: AppText.body.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            BffInput(
              label: 'Address / street',
              hint: 'e.g. P. Noval St., Sampaloc',
              controller: _addressCtrl,
              onChanged: (_) {
                if (_formError != null) setState(() => _formError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Opening hours',
              hint: 'e.g. 7:00 AM – 8:00 PM',
              controller: _hoursCtrl,
              onChanged: (_) {
                if (_formError != null) setState(() => _formError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Contact number',
              hint: 'e.g. 0917 123 4567',
              keyboardType: TextInputType.phone,
              controller: _contactCtrl,
              onChanged: (_) {
                if (_formError != null) setState(() => _formError = null);
              },
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              BffErrorText(_formError!),
            ],
            const SizedBox(height: AppSpacing.xl),
            BffButton(label: 'Continue', onPressed: _continueToReview),
          ],
        ),
      ),
    );
  }
}

/// KE-07 New establishment + KE-08 Validation error state (with Pin location on map).
class NewListingScreen extends StatefulWidget {
  const NewListingScreen({super.key});

  @override
  State<NewListingScreen> createState() => _NewListingScreenState();
}

class _NewListingScreenState extends State<NewListingScreen> {
  static const _placeTypes = ['Karinderya', 'Food stall', 'Small restaurant', 'Cafe / Drinks'];
  static const LatLng _ustCenter = LatLng(14.6091, 120.9896);

  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _minPriceCtrl = TextEditingController();
  final _maxPriceCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _sampleDishCtrl = TextEditingController();

  String _selectedType = _placeTypes.first;
  String? _resubmitId;
  LatLng? _pinnedLatLng;

  String? _nameError;
  String? _locationError;
  String? _pinError;
  String? _priceError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is ResubmitArgs) {
      _resubmitId = args.submission.id;
      _nameCtrl.text = args.submission.placeName;
      double? parsedLat;
      double? parsedLng;

      for (final row in args.submission.rows) {
        final key = row.label.toLowerCase();
        if (key == 'type' && _placeTypes.contains(row.submittedValue)) {
          _selectedType = row.submittedValue;
        } else if (key == 'location' || key == 'address') {
          _locationCtrl.text = row.submittedValue;
        } else if (key == 'latitude' || key == 'lat') {
          parsedLat = double.tryParse(row.submittedValue);
        } else if (key == 'longitude' || key == 'lng') {
          parsedLng = double.tryParse(row.submittedValue);
        } else if (key == 'hours') {
          _hoursCtrl.text = row.submittedValue;
        } else if (key == 'contact') {
          _contactCtrl.text = row.submittedValue;
        } else if (key == 'sample dish') {
          _sampleDishCtrl.text = row.submittedValue;
        } else if (key == 'price range') {
          final nums = RegExp(r'\d+').allMatches(row.submittedValue).map((m) => m.group(0)!).toList();
          if (nums.isNotEmpty) _minPriceCtrl.text = nums.first;
          if (nums.length > 1) _maxPriceCtrl.text = nums[1];
        }
      }

      if (parsedLat != null && parsedLng != null) {
        _pinnedLatLng = LatLng(parsedLat, parsedLng);
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    _hoursCtrl.dispose();
    _contactCtrl.dispose();
    _sampleDishCtrl.dispose();
    super.dispose();
  }

  Future<void> _openPinPicker() async {
    FocusScope.of(context).unfocus();
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => _PinLocationMapScreen(
          initialCenter: _pinnedLatLng ?? _ustCenter,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pinnedLatLng = picked;
      _pinError = null;
    });
  }

  void _continueToReview() {
    FocusScope.of(context).unfocus();

    final name = _nameCtrl.text.trim();
    final location = _locationCtrl.text.trim();
    final minPrice = int.tryParse(_minPriceCtrl.text.trim());
    final maxPrice = int.tryParse(_maxPriceCtrl.text.trim());
    final pin = _pinnedLatLng;

    String? nameErr;
    String? locErr;
    String? pinErr;
    String? priceErr;

    if (name.isEmpty) nameErr = 'Please enter the establishment name';
    if (location.isEmpty) locErr = 'Please enter the street or landmark near UST';
    if (pin == null) pinErr = 'Please pin the establishment location on the map';

    if (minPrice == null || maxPrice == null || minPrice <= 0 || maxPrice < minPrice) {
      priceErr = 'Enter a valid min and max price (e.g. 35 to 95)';
    }

    if (nameErr != null || locErr != null || pinErr != null || priceErr != null) {
      setState(() {
        _nameError = nameErr;
        _locationError = locErr;
        _pinError = pinErr;
        _priceError = priceErr;
      });
      return;
    }

    final rows = <ContributionPayloadRow>[
      ContributionPayloadRow(label: 'Name', submittedValue: name),
      ContributionPayloadRow(label: 'Type', submittedValue: _selectedType),
      ContributionPayloadRow(label: 'Location', submittedValue: location),
      ContributionPayloadRow(
        label: 'Latitude',
        submittedValue: pin!.latitude.toStringAsFixed(6),
      ),
      ContributionPayloadRow(
        label: 'Longitude',
        submittedValue: pin.longitude.toStringAsFixed(6),
      ),
      ContributionPayloadRow(label: 'Price range', submittedValue: '₱$minPrice–₱$maxPrice'),
      if (_hoursCtrl.text.trim().isNotEmpty)
        ContributionPayloadRow(label: 'Hours', submittedValue: _hoursCtrl.text.trim()),
      if (_contactCtrl.text.trim().isNotEmpty)
        ContributionPayloadRow(label: 'Contact', submittedValue: _contactCtrl.text.trim()),
      if (_sampleDishCtrl.text.trim().isNotEmpty)
        ContributionPayloadRow(label: 'Sample dish', submittedValue: _sampleDishCtrl.text.trim()),
    ];

    Navigator.pushNamed(
      context,
      Routes.reviewSubmission,
      arguments: ContributionDraft(
        kind: ContributionKind.newListing,
        placeName: name,
        resubmitSubmissionId: _resubmitId,
        rows: rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pin = _pinnedLatLng;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'New establishment'),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            BffInput(
              label: 'Establishment name *',
              hint: 'e.g. Lutong Bahay ni Lola',
              controller: _nameCtrl,
              errorText: _nameError,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Type *',
              style: AppText.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            BffChipGroup(
              children: [
                for (final type in _placeTypes)
                  BffChip(
                    label: type,
                    selected: _selectedType == type,
                    onTap: () => setState(() => _selectedType = type),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Address / landmark near UST *',
              hint: 'e.g. P. Noval St., Sampaloc',
              controller: _locationCtrl,
              errorText: _locationError,
              onChanged: (_) {
                if (_locationError != null) setState(() => _locationError = null);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Map pin *',
              style: AppText.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            BffCard(
              onTap: _openPinPicker,
              borderColor: _pinError != null ? AppColors.error : AppColors.border,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.place_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pin == null ? 'Pin location on map' : 'Location pinned',
                          style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          pin == null
                              ? 'Tap to drop a pin near UST so it appears on Map'
                              : '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)} (Tap to adjust)',
                          style: AppText.caption.copyWith(
                            color: pin == null ? AppColors.textMuted : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
                ],
              ),
            ),
            if (_pinError != null) ...[
              const SizedBox(height: 6),
              BffErrorText(_pinError!),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: BffInput(
                    label: 'Min price *',
                    hint: '35',
                    prefixText: '₱ ',
                    keyboardType: TextInputType.number,
                    controller: _minPriceCtrl,
                    onChanged: (_) {
                      if (_priceError != null) setState(() => _priceError = null);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: BffInput(
                    label: 'Max price *',
                    hint: '95',
                    prefixText: '₱ ',
                    keyboardType: TextInputType.number,
                    controller: _maxPriceCtrl,
                    onChanged: (_) {
                      if (_priceError != null) setState(() => _priceError = null);
                    },
                  ),
                ),
              ],
            ),
            if (_priceError != null) ...[
              const SizedBox(height: 6),
              BffErrorText(_priceError!),
            ],
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Opening hours (optional)',
              hint: 'e.g. 7:00 AM – 8:00 PM',
              controller: _hoursCtrl,
            ),
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Contact number (optional)',
              hint: 'e.g. 0917 123 4567',
              keyboardType: TextInputType.phone,
              controller: _contactCtrl,
            ),
            const SizedBox(height: AppSpacing.md),
            BffInput(
              label: 'Best-selling meal & price (optional)',
              hint: 'e.g. Adobo + Rice - ₱65',
              controller: _sampleDishCtrl,
            ),
            const SizedBox(height: AppSpacing.xl),
            BffButton(label: 'Continue', onPressed: _continueToReview),
          ],
        ),
      ),
    );
  }
}

/// Interactive map pin picker using Bryan's flutter_map + OpenStreetMap setup.
class _PinLocationMapScreen extends StatefulWidget {
  const _PinLocationMapScreen({required this.initialCenter});

  final LatLng initialCenter;

  @override
  State<_PinLocationMapScreen> createState() => _PinLocationMapScreenState();
}

class _PinLocationMapScreenState extends State<_PinLocationMapScreen> {
  final fm.MapController _mapController = fm.MapController();
  late LatLng _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialCenter;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.screen,
        appBar: const BffAppBar(title: 'Pin location'),
        body: Stack(
          children: [
            fm.FlutterMap(
              mapController: _mapController,
              options: fm.MapOptions(
                initialCenter: _selected,
                initialZoom: 16.5,
                onTap: (_, point) => setState(() => _selected = point),
              ),
              children: [
                fm.TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.bff.app',
                ),
                fm.MarkerLayer(
                  markers: [
                    fm.Marker(
                      point: _selected,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_pin,
                        size: 44,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              left: AppSpacing.screenPadding,
              right: AppSpacing.screenPadding,
              top: AppSpacing.md,
              child: BffCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.touch_app_outlined, size: 18, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Tap anywhere on the map to move the pin.',
                        style: AppText.caption.copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.screenPadding,
              right: AppSpacing.screenPadding,
              bottom: AppSpacing.xl,
              child: BffCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Selected coordinates',
                      style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_selected.latitude.toStringAsFixed(6)}, ${_selected.longitude.toStringAsFixed(6)}',
                      style: AppText.bodyMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    BffButton(
                      label: 'Confirm location',
                      onPressed: () => Navigator.pop(context, _selected),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}