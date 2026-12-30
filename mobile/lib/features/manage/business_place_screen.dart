import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error_text.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/form_sheet.dart';
import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../discover/widgets/place_labels.dart';
import '../reviews/reviews_controller.dart';
import '../reviews/widgets/reviews_section.dart';
import 'data/business_repository.dart';
import 'manage_providers.dart';

/// Tek mekânın çalışma saatleri, spesiyalleri ve yorum yanıtları. Yönetici de açar.
class BusinessPlaceScreen extends ConsumerWidget {
  const BusinessPlaceScreen({required this.placeId, super.key});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(businessPlaceProvider(placeId));
    final place = detail.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(place?.name.of(Localizations.localeOf(context).languageCode) ?? ''),
      ),
      body: SafeArea(
        child: place != null
            ? ReviewAutoRefresh(
                placeId: placeId,
                child: RefreshIndicator(
                  onRefresh: () => pullToRefreshReviews(context, ref, placeId),
                  // Kaydedilmemiş alanlar kaydırınca silinmesin diye tembel liste değil.
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SheetTitle(l10n.openingHours),
                        _HoursEditor(place),
                        const SizedBox(height: 32),
                        SheetTitle(l10n.specials),
                        _SpecialsEditor(place),
                        const SizedBox(height: 32),
                        SheetTitle(l10n.reviews),
                        ReviewsSection(placeId: placeId, manage: true),
                      ],
                    ),
                  ),
                ),
              )
            : Center(
                child: detail.isLoading
                    ? const CircularProgressIndicator()
                    : Text(detail.hasError ? l10n.loadError : l10n.placeNotFound),
              ),
      ),
    );
  }
}

String _businessError(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(statusCode: 403) => l10n.notYourPlace,
  _ => manageErrorText(l10n, error),
};

mixin _PlaceEditor<T extends ConsumerStatefulWidget> on ConsumerState<T>, FormSubmit<T> {
  Future<void> save(String placeId, Future<void> Function(BusinessRepository) action) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await submit(
      () => action(ref.read(businessRepositoryProvider)),
      describe: _businessError,
    );
    if (!saved) return;
    ref.invalidate(placeDetailProvider(placeId));
    ref.invalidate(placesProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
  }
}

class _HoursEditor extends ConsumerStatefulWidget {
  const _HoursEditor(this.place);

  final Place place;

  @override
  ConsumerState<_HoursEditor> createState() => _HoursEditorState();
}

class _HoursEditorState extends ConsumerState<_HoursEditor> with FormSubmit, _PlaceEditor {
  static const _default = OpeningHours(9 * 60, 18 * 60);

  late final Set<int> _open = widget.place.hours.keys.toSet();

  /// Kapalı günün saatleri de tutulur; gün yeniden açılınca geri gelir.
  late final Map<int, OpeningHours> _hours = {
    for (var day = 1; day <= 7; day++) day: widget.place.hours[day] ?? _default,
  };

  Future<void> _pick(int day, {required bool opening}) async {
    final l10n = AppLocalizations.of(context);
    final current = _hours[day]!;
    final minute = opening ? current.openMinute : current.closeMinute;
    final time = await showTimePicker(
      context: context,
      helpText: opening ? l10n.opensAt : l10n.closesAt,
      initialTime: TimeOfDay(hour: minute ~/ 60 % 24, minute: minute % 60),
    );
    if (time == null || !mounted) return;
    final picked = time.hour * 60 + time.minute;
    setState(
      () => _hours[day] = opening
          ? OpeningHours(picked, current.closeMinute)
          : OpeningHours(current.openMinute, picked),
    );
  }

  void _copyMonday() => setState(() {
    for (var day = 2; day <= 7; day++) {
      _open.add(day);
      _hours[day] = _hours[1]!;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = weekdayNames(Localizations.localeOf(context).languageCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var day = 1; day <= 7; day++) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(names[day - 1]),
            subtitle: Text(_open.contains(day) ? _hours[day]!.text(l10n) : l10n.closed),
            value: _open.contains(day),
            onChanged: busy
                ? null
                : (open) => setState(() => open ? _open.add(day) : _open.remove(day)),
          ),
          if (_open.contains(day))
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: busy ? null : () => _pick(day, opening: true),
                  child: Text(l10n.opensAt, semanticsLabel: '${names[day - 1]}, ${l10n.opensAt}'),
                ),
                TextButton(
                  onPressed: busy ? null : () => _pick(day, opening: false),
                  child: Text(l10n.closesAt, semanticsLabel: '${names[day - 1]}, ${l10n.closesAt}'),
                ),
                if (day == 1)
                  TextButton(
                    onPressed: busy ? null : _copyMonday,
                    child: Text(l10n.copyMondayHours),
                  ),
              ],
            ),
        ],
        const SizedBox(height: 12),
        SubmitArea(
          label: l10n.saveHours,
          busy: busy,
          error: submitError,
          onSubmit: () => save(
            widget.place.id,
            (repository) => repository.updateHours(widget.place.id, {
              for (final day in _open) day: _hours[day]!,
            }),
          ),
        ),
      ],
    );
  }
}

class _SpecialDraft {
  _SpecialDraft([Special? special, String language = 'tr'])
    : name = TextEditingController(text: special?.name.of(language)),
      description = TextEditingController(text: special?.description),
      price = TextEditingController(
        text: special?.priceTry == null ? '' : formatPrice(special!.priceTry!, language),
      );

  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController price;

  void dispose() {
    name.dispose();
    description.dispose();
    price.dispose();
  }
}

class _SpecialsEditor extends ConsumerStatefulWidget {
  const _SpecialsEditor(this.place);

  final Place place;

  @override
  ConsumerState<_SpecialsEditor> createState() => _SpecialsEditorState();
}

class _SpecialsEditorState extends ConsumerState<_SpecialsEditor> with FormSubmit, _PlaceEditor {
  static final _price = RegExp(r'^\d{1,6}([.,]\d{1,2})?$');

  final _form = GlobalKey<FormState>();
  late final List<_SpecialDraft> _drafts;

  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final language = Localizations.localeOf(context).languageCode;
    _drafts = [for (final special in widget.place.specials) _SpecialDraft(special, language)];
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _remove(_SpecialDraft draft) {
    setState(() => _drafts.remove(draft));
    // Alanlar bu karenin sonunda ağaçtan çıkar.
    WidgetsBinding.instance.addPostFrameCallback((_) => draft.dispose());
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await save(
      widget.place.id,
      (repository) => repository.updateSpecials(widget.place.id, [
        for (final draft in _drafts)
          Special(
            LocalizedText.same(draft.name.text.trim()),
            num.tryParse(draft.price.text.trim().replaceAll(',', '.')),
            description: draft.description.text.trim(),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_drafts.isEmpty) Text(l10n.specialsEmpty),
          for (final draft in _drafts)
            Padding(
              key: ObjectKey(draft),
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: draft.name,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: l10n.specialName),
                    validator: (value) => value!.trim().isEmpty ? l10n.errorRequired : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: draft.description,
                    maxLength: 255,
                    decoration: InputDecoration(labelText: l10n.descriptionOptional),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: draft.price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: l10n.specialPrice),
                    validator: (value) => value!.trim().isEmpty || _price.hasMatch(value.trim())
                        ? null
                        : l10n.errorPrice,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: busy ? null : () => _remove(draft),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.removeSpecial),
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: busy ? null : () => setState(() => _drafts.add(_SpecialDraft())),
              icon: const Icon(Icons.add),
              label: Text(l10n.addSpecial),
            ),
          ),
          const SizedBox(height: 8),
          SubmitArea(label: l10n.saveSpecials, busy: busy, error: submitError, onSubmit: _submit),
        ],
      ),
    );
  }
}
