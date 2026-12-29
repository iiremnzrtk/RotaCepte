import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/form_sheet.dart';
import '../discover/data/place.dart';
import '../discover/widgets/transit_stop_tile.dart';
import 'data/admin_repository.dart';
import 'location_fields.dart';

/// Ulaşım hattı ekleme veya düzenleme; kaydedilince `true` ile kapanır.
class LineForm extends ConsumerStatefulWidget {
  const LineForm({required this.placeId, this.line, super.key});

  final String placeId;
  final ManagedLine? line;

  @override
  ConsumerState<LineForm> createState() => _LineFormState();
}

class _LineFormState extends ConsumerState<LineForm> with FormSubmit {
  final _form = GlobalKey<FormState>();
  late final LineInput? _initial = widget.line?.data;
  late TransitType _type = _initial?.type ?? TransitType.bus;
  late final _code = TextEditingController(text: _initial?.code);
  late final _stop = TextEditingController(text: _initial?.stop);
  late final _transfer = TextEditingController(text: _initial?.transferNote);
  late final _location = LocationInput(_initial?.location);

  @override
  void dispose() {
    _code.dispose();
    _stop.dispose();
    _transfer.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repository = ref.read(adminRepositoryProvider);
    final input = LineInput(
      type: _type,
      code: _code.text.trim(),
      stop: _stop.text.trim(),
      location: _location.value,
      transferNote: _transfer.text.trim(),
    );
    final saved = await submit(
      () => switch (widget.line) {
        null => repository.createLine(widget.placeId, input),
        final line => repository.updateLine(line, input),
      },
    );
    if (saved && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? required(String? value) => value!.trim().isEmpty ? l10n.errorRequired : null;
    const gap = SizedBox(height: 16);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(widget.line == null ? l10n.addLine : l10n.editLine),
          Wrap(
            spacing: 8,
            children: [
              for (final type in TransitType.values)
                ChoiceChip(
                  label: Text(type.label(l10n)),
                  selected: type == _type,
                  onSelected: (_) => setState(() => _type = type),
                ),
            ],
          ),
          gap,
          TextFormField(
            controller: _code,
            maxLength: 30,
            decoration: InputDecoration(labelText: l10n.lineCode),
            validator: required,
          ),
          gap,
          TextFormField(
            controller: _stop,
            maxLength: 100,
            decoration: InputDecoration(labelText: l10n.lineStop),
            validator: required,
          ),
          gap,
          LocationFields(_location),
          gap,
          TextFormField(
            controller: _transfer,
            maxLength: 255,
            decoration: InputDecoration(labelText: l10n.lineTransfer),
          ),
          const SizedBox(height: 12),
          SubmitArea(label: l10n.saveLine, busy: busy, error: submitError, onSubmit: _submit),
        ],
      ),
    );
  }
}
