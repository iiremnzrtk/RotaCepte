import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/locale_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/auth_layout.dart';

class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final selected = _selected ?? Localizations.localeOf(context).languageCode;
    // Metin, onaydan önce seçilen dile geçer.
    return Localizations.override(
      context: context,
      locale: Locale(selected),
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return AuthLayout(
            title: l10n.chooseLanguageTitle,
            body: l10n.chooseLanguageBody,
            children: [
              for (final (code, label) in const [('tr', 'Türkçe'), ('en', 'English')]) ...[
                _LanguageOption(
                  label: label,
                  selected: code == selected,
                  onTap: () => setState(() => _selected = code),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.read(localeProvider.notifier).select(selected),
                child: Text(l10n.continueAction),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? AppColors.petrolTint : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.petrol : AppColors.outline,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          minTileHeight: 60,
          title: Text(label, style: Theme.of(context).textTheme.titleMedium),
          trailing: selected ? const Icon(Icons.check, color: AppColors.petrol) : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
