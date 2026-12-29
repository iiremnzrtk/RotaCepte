import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../profile/saved_routes.dart';
import 'data/pack_store.dart';
import 'offline_controller.dart';
import 'widgets/pack_actions.dart';

class OfflineScreen extends ConsumerWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final supported = ref.watch(packStoreProvider) != null;
    final offline = ref.watch(offlineProvider);
    final signedIn = ref.watch(signedInEmailProvider) != null;
    final saved = ref.watch(savedRoutesProvider);
    final packs = offline.value?.packs ?? const {};
    // Misafirin kayıtlı rotası yoktur ama önceden indirdikleri açılabilir.
    final routes = {
      for (final pack in packs.values) pack.route.id: pack.route,
      for (final route in saved.value ?? const <SavedRoute>[])
        if (route.placeIds.isNotEmpty) route.id: route,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.offlinePacks)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(supported ? l10n.offlineBody : l10n.offlineUnsupported),
          const SizedBox(height: 16),
          if (offline.hasError)
            Text(l10n.errorGeneric)
          else if (!offline.hasValue)
            const Center(child: CircularProgressIndicator())
          else if (supported) ...[
            for (final route in routes.values) _PackCard(route),
            if (saved.hasError)
              Text(l10n.routesLoadError)
            else if (saved.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (routes.isEmpty)
              Text(signedIn ? l10n.offlineEmpty : l10n.guestBody),
          ],
        ],
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard(this.route);

  final SavedRoute route;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(route.name.of(language), style: text.titleMedium),
          Text(
            l10n.routeSummary(route.days, route.stops),
            style: text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          PackActions(route, downloadLabel: l10n.download),
          if (route.plan != null)
            TextButton(
              onPressed: () => context.push(Routes.route(route.id)),
              child: Text(l10n.viewPlan),
            ),
        ],
      ),
    );
  }
}
