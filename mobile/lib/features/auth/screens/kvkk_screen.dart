import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Geçici metin. İrem'in `docs/kvkk-aydinlatma-metni.md` dosyası gelince değişir.
class KvkkScreen extends StatelessWidget {
  const KvkkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.kvkkTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(l10n.kvkkDraft, style: text.bodyMedium?.copyWith(color: AppColors.terracotta)),
          const SizedBox(height: 16),
          Text(l10n.kvkkBody, style: text.bodyLarge),
        ],
      ),
    );
  }
}
