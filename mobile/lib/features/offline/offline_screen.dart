import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../discover/widgets/place_labels.dart';
import '../map/map_providers.dart';
import '../profile/saved_routes.dart';
import 'data/pack_store.dart';
import 'offline_controller.dart';

class OfflineScreen extends ConsumerWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final supported = ref.watch(packStoreProvider) != null;
    final offline = ref.watch(offlineProvider);
    final signedIn = ref.watch(authControllerProvider).value is SignedIn;
    final packs = offline.value?.packs ?? const {};
    // Misafirin kayıtlı rotası yoktur ama önceden indirdikleri açılabilir.
    final routes = {
      for (final pack in packs.values) pack.route.id: pack.route,
      if (signedIn)
        for (final route in ref.watch(savedRoutesProvider)) route.id: route,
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
          else if (supported && routes.isEmpty)
            Text(signedIn ? l10n.offlineEmpty : l10n.guestBody)
          else if (supported)
            for (final route in routes.values) _PackCard(route),
        ],
      ),
    );
  }
}

class _PackCard extends ConsumerWidget {
  const _PackCard(this.route);

  final SavedRoute route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    final offline = ref.watch(offlineProvider).requireValue;
    final pack = offline.packs[route.id];
    final progress = offline.progress[route.id];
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
          if (progress != null) ...[
            ExcludeSemantics(child: LinearProgressIndicator(value: progress)),
            const SizedBox(height: 8),
            Text(l10n.downloading((progress * 100).floor())),
          ] else if (pack != null) ...[
            Text(l10n.downloaded('${formatDecimal(pack.bytes / 1e6, language)} MB')),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () {
                    ref.read(mapViewProvider.notifier).openPack(pack);
                    context.go(Routes.map);
                  },
                  child: Text(l10n.openPack),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  onPressed: () => _confirmDelete(context, ref),
                  child: Text(l10n.deletePack),
                ),
              ],
            ),
          ] else
            OutlinedButton.icon(
              onPressed: () => _download(context, ref),
              icon: const Icon(Icons.download),
              label: Text(l10n.download),
            ),
        ],
      ),
    );
  }

  Future<void> _download(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(offlineProvider.notifier).download(route);
    } catch (error) {
      debugPrint('Paket indirilemedi: $error');
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadFailed)));
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final offline = ref.read(offlineProvider.notifier);
    final mapView = ref.read(mapViewProvider.notifier);
    final isOpen = ref.read(mapViewProvider).pack?.route.id == route.id;
    final name = route.name.of(Localizations.localeOf(context).languageCode);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deletePack),
        content: Text(l10n.deletePackBody(name)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deletePack),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await offline.delete(route.id);
      if (isOpen) mapView.openPack(null);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    }
  }
}
