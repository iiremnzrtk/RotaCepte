import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/coming_soon.dart';

/// İçerik Faz 8'de gelir.
class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.planWithAi)),
      body: ComingSoon(
        icon: Icons.route_outlined,
        title: l10n.plannerSoon,
        body: l10n.plannerSoonBody,
      ),
    );
  }
}
