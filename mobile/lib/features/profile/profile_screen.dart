import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/settings/locale_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/data/auth_repository.dart';
import '../offline/offline_controller.dart';
import 'saved_routes.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(authControllerProvider).value;
    final user = session is SignedIn ? session.user : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (user != null) _UserHeader(user) else const _GuestHeader(),
          const SizedBox(height: 28),
          _Heading(l10n.language),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'tr', label: Text('Türkçe')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {Localizations.localeOf(context).languageCode},
            onSelectionChanged: (value) => ref.read(localeProvider.notifier).select(value.single),
          ),
          if (user?.role case UserRole.business) ...[
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined, color: AppColors.petrol),
              title: Text(l10n.businessTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.business),
            ),
          ],
          if (user?.role case UserRole.admin) ...[
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.petrol),
              title: Text(l10n.adminTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.admin),
            ),
          ],
          if (user != null) ...[
            const SizedBox(height: 28),
            _Heading(l10n.savedRoutes),
            ...switch (ref.watch(savedRoutesProvider)) {
              AsyncValue(isLoading: true, hasValue: false) => const [
                Center(child: CircularProgressIndicator()),
              ],
              AsyncValue(hasError: true) => [
                Text(l10n.routesLoadError),
                TextButton(
                  onPressed: () => ref.invalidate(savedRoutesProvider),
                  child: Text(l10n.retry),
                ),
              ],
              AsyncValue(value: []) => [Text(l10n.routesEmpty)],
              AsyncValue(:final value) => [
                for (final route in value ?? const <SavedRoute>[])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.route, color: AppColors.petrol),
                    title: Text(route.name.of(Localizations.localeOf(context).languageCode)),
                    subtitle: Text(l10n.routeSummary(route.days, route.stops)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(Routes.route(route.id)),
                  ),
              ],
            },
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.download_for_offline_outlined),
            title: Text(l10n.offlinePacks),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.offline),
          ),
          const SizedBox(height: 20),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.kvkkTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.kvkk),
          ),
          if (user != null) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout),
              title: Text(l10n.logout),
              onTap: () => ref.read(authControllerProvider.notifier).logout(),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              iconColor: AppColors.error,
              textColor: AppColors.error,
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.deleteAccount),
              onTap: () => _confirmDelete(context, ref),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    final offline = ref.read(offlineProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTitle),
        content: Text(l10n.deleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      // Kayıtlı rotalar hesapla birlikte silinir, indirilmiş kopyaları da kalmaz.
      await offline.deleteAll();
      await controller.deleteAccount();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _UserHeader extends StatelessWidget {
  const _UserHeader(this.user);

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        const CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.petrol,
          foregroundColor: Colors.white,
          child: Icon(Icons.person, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: text.titleLarge),
              Text(user.email, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.guestName, style: text.titleLarge),
        const SizedBox(height: 4),
        Text(l10n.guestBody, style: text.bodyLarge),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(onPressed: () => context.go(Routes.login), child: Text(l10n.loginTitle)),
            OutlinedButton(
              onPressed: () => context.go(Routes.register),
              child: Text(l10n.registerTitle),
            ),
          ],
        ),
      ],
    );
  }
}
