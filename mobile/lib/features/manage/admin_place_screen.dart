import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_error_text.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/form_sheet.dart';
import '../discover/discover_providers.dart';
import '../discover/widgets/transit_stop_tile.dart';
import 'data/admin_repository.dart';
import 'line_form.dart';
import 'location_fields.dart';
import 'manage_providers.dart';

/// Mekân ekleme; [placeId] verilirse düzenleme ve ulaşım hatları.
class AdminPlaceScreen extends ConsumerWidget {
  const AdminPlaceScreen({this.placeId, super.key});

  final String? placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = placeId;
    final categories = ref.watch(managedCategoriesProvider);
    final place = id == null ? null : ref.watch(adminPlaceProvider(id));
    final ready = categories.hasValue && (place == null || place.hasValue);
    final failed = categories.hasError || (place?.hasError ?? false);
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? l10n.addPlace : l10n.editPlace)),
      body: SafeArea(
        child: ready
            // Kaydedilmemiş alanlar kaydırınca silinmesin diye tembel liste değil.
            ? SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PlaceForm(categories: categories.requireValue, place: place?.value),
                    if (place?.value case final place?) ...[
                      const SizedBox(height: 32),
                      OutlinedButton.icon(
                        onPressed: () => context.push(Routes.businessPlace(place.id)),
                        icon: const Icon(Icons.schedule),
                        label: Text(l10n.editHours),
                      ),
                      const SizedBox(height: 32),
                      _Lines(place),
                      const SizedBox(height: 32),
                      _DeletePlace(place),
                    ],
                  ],
                ),
              )
            : Center(
                child: failed
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.errorGeneric, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: () {
                              ref.invalidate(managedCategoriesProvider);
                              if (id != null) ref.invalidate(adminPlaceProvider(id));
                            },
                            child: Text(l10n.retry),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              ),
      ),
    );
  }
}

/// Değişen mekânı bütün ekranlarda yeniler.
void _placeChanged(WidgetRef ref, String id) {
  ref.invalidate(adminPlaceProvider(id));
  ref.invalidate(placeDetailProvider(id));
  ref.invalidate(placesProvider);
}

class _PlaceForm extends ConsumerStatefulWidget {
  const _PlaceForm({required this.categories, required this.place});

  final List<ManagedCategory> categories;
  final ManagedPlace? place;

  @override
  ConsumerState<_PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends ConsumerState<_PlaceForm> with FormSubmit {
  final _form = GlobalKey<FormState>();
  late final PlaceInput? _initial = widget.place?.data;
  late final _name = TextEditingController(text: _initial?.name);
  late final _description = TextEditingController(text: _initial?.description);
  late final _address = TextEditingController(text: _initial?.address);
  late final _cover = TextEditingController(text: _initial?.coverUrl);
  late final _location = LocationInput(_initial?.location);
  final _owner = TextEditingController();
  late int? _categoryId = _initial?.categoryId;
  late int _price = _initial?.priceLevel ?? 2;

  @override
  void dispose() {
    for (final controller in [_name, _description, _address, _cover, _owner]) {
      controller.dispose();
    }
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(adminRepositoryProvider);
    final input = PlaceInput(
      name: _name.text.trim(),
      categoryId: _categoryId!,
      location: _location.value,
      priceLevel: _price,
      description: _description.text.trim(),
      address: _address.text.trim(),
      coverUrl: _cover.text.trim(),
      ownerId: int.tryParse(_owner.text.trim()),
    );
    var id = widget.place?.id;
    final saved = await submit(() async {
      if (widget.place case final place?) {
        await repository.updatePlace(place, input);
      } else {
        id = await repository.createPlace(input);
      }
    });
    if (!saved || !mounted) return;
    _placeChanged(ref, id!);
    messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
    // Yeni mekânın ulaşım hatları düzenleme ekranında eklenir.
    if (widget.place == null) context.pushReplacement(Routes.adminPlace(id!));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: 16);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _name,
            maxLength: 150,
            decoration: InputDecoration(labelText: l10n.placeName),
            validator: (value) => value!.trim().isEmpty ? l10n.errorRequired : null,
          ),
          gap,
          DropdownButtonFormField<int>(
            initialValue: _categoryId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.placeCategory),
            items: [
              for (final category in widget.categories)
                DropdownMenuItem(value: category.id, child: Text(category.name)),
            ],
            onChanged: (id) => _categoryId = id,
            validator: (id) => id == null ? l10n.errorRequired : null,
          ),
          gap,
          TextFormField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: l10n.descriptionOptional),
          ),
          gap,
          TextFormField(
            controller: _address,
            maxLength: 255,
            decoration: InputDecoration(labelText: l10n.placeAddress),
          ),
          gap,
          LocationFields(_location),
          gap,
          Text(l10n.planPriceLevel),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              for (var level = 1; level <= 3; level++)
                ButtonSegment(
                  value: level,
                  label: Text('₺' * level, semanticsLabel: l10n.priceLevelLabel(level)),
                ),
            ],
            selected: {_price},
            onSelectionChanged: (value) => setState(() => _price = value.single),
          ),
          gap,
          TextFormField(
            controller: _cover,
            maxLength: 500,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: l10n.placeCover),
          ),
          gap,
          TextFormField(
            controller: _owner,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.placeOwner,
              helperText: l10n.placeOwnerHelp,
              helperMaxLines: 4,
            ),
            validator: (value) => value!.trim().isEmpty || (int.tryParse(value.trim()) ?? 0) > 0
                ? null
                : l10n.errorNumber,
          ),
          const SizedBox(height: 20),
          SubmitArea(label: l10n.savePlace, busy: busy, error: submitError, onSubmit: _submit),
        ],
      ),
    );
  }
}

class _Lines extends ConsumerWidget {
  const _Lines(this.place);

  final ManagedPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetTitle(l10n.transitLines),
        if (place.lines.isEmpty) Text(l10n.noTransit),
        for (final line in place.lines)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(line.data.type.icon, color: AppColors.petrol),
            title: Text('${line.data.type.label(l10n)} ${line.data.code}'),
            subtitle: Text(line.data.stop),
            onTap: () => _edit(context, ref, line),
            trailing: IconButton(
              tooltip: l10n.deleteLine(line.data.code),
              onPressed: () => _delete(context, ref, line),
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        TextButton.icon(
          onPressed: () => _edit(context, ref, null),
          icon: const Icon(Icons.add),
          label: Text(l10n.addLine),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, ManagedLine? line) async {
    final saved = await showFormSheet<bool>(context, LineForm(placeId: place.id, line: line));
    if ((saved ?? false) && context.mounted) _placeChanged(ref, place.id);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, ManagedLine line) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await confirmDelete(
      context,
      title: l10n.deleteLine(line.data.code),
      body: l10n.deleteLineBody,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(adminRepositoryProvider).deleteLine(line.id);
      if (context.mounted) _placeChanged(ref, place.id);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(manageErrorText(l10n, error))));
    }
  }
}

class _DeletePlace extends ConsumerStatefulWidget {
  const _DeletePlace(this.place);

  final ManagedPlace place;

  @override
  ConsumerState<_DeletePlace> createState() => _DeletePlaceState();
}

class _DeletePlaceState extends ConsumerState<_DeletePlace> with FormSubmit {
  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      title: l10n.deletePlace,
      body: l10n.deletePlaceBody(widget.place.data.name),
    );
    if (!confirmed || !mounted) return;
    final deleted = await submit(
      () => ref.read(adminRepositoryProvider).deletePlace(widget.place.id),
    );
    if (!deleted || !mounted) return;
    ref.invalidate(placesProvider);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (submitError case final error?) ...[ErrorText(error), const SizedBox(height: 12)],
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
          onPressed: busy ? null : _delete,
          child: Text(l10n.deletePlace),
        ),
      ],
    );
  }
}
