import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../assistant_controller.dart';

/// Diller kendi adlarıyla yazılır, arayüz diline çevrilmez.
const _languages = {
  'tr': 'Türkçe',
  'en': 'English',
  'de': 'Deutsch',
  'fr': 'Français',
  'es': 'Español',
  'ar': 'العربية',
  'ru': 'Русский',
};

/// Çeviri yönü: iki dil ve yer değiştirme düğmesi.
class LanguageBar extends ConsumerWidget {
  const LanguageBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(assistantProvider);
    final controller = ref.read(assistantProvider.notifier);
    final enabled = !state.busy;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: _LanguageMenu(
              label: l10n.translateFrom,
              value: state.from,
              onSelected: enabled ? controller.setFrom : null,
            ),
          ),
          IconButton(
            tooltip: l10n.swapLanguages,
            onPressed: enabled ? controller.swapLanguages : null,
            icon: const Icon(Icons.swap_horiz),
          ),
          Expanded(
            child: _LanguageMenu(
              label: l10n.translateTo,
              value: state.to,
              onSelected: enabled ? controller.setTo : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.label, required this.value, required this.onSelected});

  final String label;
  final String value;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final MapEntry(key: code, value: name) in _languages.entries)
        MenuItemButton(
          onPressed: onSelected == null ? null : () => onSelected!(code),
          child: Text(name),
        ),
    ],
    builder: (context, menu, _) => Semantics(
      label: label,
      child: OutlinedButton(
        onPressed: onSelected == null ? null : () => menu.isOpen ? menu.close() : menu.open(),
        child: Text(_languages[value]!, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}
