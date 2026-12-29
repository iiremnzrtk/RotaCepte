import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/coming_soon.dart';

/// İçerik Faz 8'de gelir.
class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabAssistant)),
      body: ComingSoon(
        icon: Icons.forum_outlined,
        title: l10n.assistantSoon,
        body: l10n.assistantSoonBody,
      ),
    );
  }
}
