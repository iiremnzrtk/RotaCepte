import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/router/app_router.dart';
import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';

/// Hesap isteyen ekranlarda misafire gösterilir.
class SignInPrompt extends StatelessWidget {
  const SignInPrompt({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(icon, size: 48, color: AppColors.petrol),
            const SizedBox(height: 16),
            Text(
              l10n.aiSignInBody,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton(
                  onPressed: () => context.go(Routes.login),
                  child: Text(l10n.loginTitle),
                ),
                OutlinedButton(
                  onPressed: () => context.go(Routes.register),
                  child: Text(l10n.registerTitle),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
