import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../discover/widgets/place_labels.dart';
import '../../map/map_providers.dart';
import '../../profile/saved_routes.dart';
import '../data/pack_store.dart';
import '../offline_controller.dart';

/// Rotanın paketini indirme, ilerleme, haritada açma ve silme denetimleri.
class PackActions extends ConsumerWidget {
  const PackActions(this.route, {required this.downloadLabel, super.key});

  final SavedRoute route;
  final String downloadLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(packStoreProvider) == null) return Text(l10n.offlineUnsupported);
    final language = Localizations.localeOf(context).languageCode;
    final offline = ref.watch(offlineProvider).value;
    if (offline == null) return const SizedBox.shrink();
    final pack = offline.packs[route.id];
    final progress = offline.progress[route.id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            label: Text(downloadLabel),
          ),
      ],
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
