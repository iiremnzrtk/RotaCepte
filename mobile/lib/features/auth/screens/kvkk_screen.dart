import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Metin `docs/kvkk-aydinlatma-metni.md` dosyasına dayanır. Konum ve yapay zekâ
/// bölümü uygulamanın gerçekte gönderdiği verileri anlatır, belgede yoktur.
class KvkkScreen extends StatelessWidget {
  const KvkkScreen({super.key});

  static const _heading = '## ';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.kvkkTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          for (final block in l10n.kvkkBody.split('\n\n'))
            if (block.startsWith(_heading))
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Semantics(
                  header: true,
                  child: Text(block.substring(_heading.length), style: text.titleLarge),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(block, style: text.bodyLarge),
              ),
        ],
      ),
    );
  }
}
