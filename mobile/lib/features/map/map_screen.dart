import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/coming_soon.dart';

/// İçerik Faz 7'de gelir.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMap)),
      body: ComingSoon(icon: Icons.map_outlined, title: l10n.mapSoon, body: l10n.mapSoonBody),
    );
  }
}
