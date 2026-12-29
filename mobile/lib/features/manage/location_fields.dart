import 'package:material_ui/material_ui.dart';

import '../../core/geo/geo_point.dart';
import '../../l10n/app_localizations.dart';

/// Enlem ve boylam alanlarının değeri. [value] doğrulamadan sonra okunur.
class LocationInput {
  LocationInput(GeoPoint? point)
    : latitude = TextEditingController(text: point?.latitude.toString()),
      longitude = TextEditingController(text: point?.longitude.toString());

  final TextEditingController latitude;
  final TextEditingController longitude;

  GeoPoint get value => GeoPoint(_parse(latitude.text)!, _parse(longitude.text)!);

  void dispose() {
    latitude.dispose();
    longitude.dispose();
  }

  static double? _parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));
}

class LocationFields extends StatelessWidget {
  const LocationFields(this.input, {super.key});

  final LocationInput input;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        _field(input.latitude, l10n.latitude, 90, l10n),
        const SizedBox(height: 16),
        _field(input.longitude, l10n.longitude, 180, l10n),
      ],
    );
  }

  static Widget _field(
    TextEditingController controller,
    String label,
    double limit,
    AppLocalizations l10n,
  ) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
    decoration: InputDecoration(labelText: label),
    validator: (value) => switch (LocationInput._parse(value!)) {
      final number? when number.abs() <= limit => null,
      _ => l10n.errorCoordinate(limit.toInt()),
    },
  );
}
