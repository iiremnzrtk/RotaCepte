import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../offline/widgets/pack_actions.dart';
import '../profile/saved_routes.dart';
import 'data/route_plan.dart';

/// Rotanın gün gün programı ve çevrimdışı kaydetme düğmesi.
class RouteScreen extends ConsumerWidget {
  const RouteScreen({required this.routeId, super.key});

  final String routeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final route = ref.watch(routeProvider(routeId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.routeTitle)),
      body: switch (route) {
        AsyncValue(:final value?) => _RouteBody(value),
        AsyncValue(hasError: true) => _Message(
          l10n.routesLoadError,
          onRetry: () => ref.invalidate(savedRoutesProvider),
        ),
        AsyncValue(isLoading: true) => const Center(child: CircularProgressIndicator()),
        _ => _Message(l10n.routeNotFound),
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(AppLocalizations.of(context).retry)),
          ],
        ],
      ),
    ),
  );
}

class _RouteBody extends StatelessWidget {
  const _RouteBody(this.route);

  final SavedRoute route;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final days = route.plan?.days ?? const <PlanDay>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Semantics(
          header: true,
          child: Text(
            route.name.of(Localizations.localeOf(context).languageCode),
            style: text.headlineSmall,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.routeSummary(route.days, route.stops),
          style: text.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        if (route.plan?.summary case final summary? when summary.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(summary, style: text.bodyLarge),
        ],
        // Kayıtlı mekânı olmayan programın haritası çizilemez.
        if (route.placeIds.isNotEmpty) ...[
          const SizedBox(height: 16),
          PackActions(route, downloadLabel: l10n.saveOffline),
        ],
        if (days.isEmpty) ...[const SizedBox(height: 24), Text(l10n.routeNoPlan)],
        for (final day in days) ...[
          const SizedBox(height: 28),
          Semantics(header: true, child: Text(l10n.dayTitle(day.number), style: text.titleLarge)),
          if (route.plan?.startDate case final start?)
            Text(
              MaterialLocalizations.of(context)
                  .formatFullDate(DateTime(start.year, start.month, start.day + day.number - 1)),
              style: text.bodyMedium,
            ),
          if (day.theme.isNotEmpty)
            Text(day.theme, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 12),
          for (final stop in day.stops) _StopCard(stop),
        ],
      ],
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard(this.stop);

  final PlanStop stop;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final placeId = stop.placeId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: placeId == null ? null : () => context.push(Routes.place(placeId)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stop.time}, ${l10n.durationMinutes(stop.minutes)}',
                        style: text.bodyMedium?.copyWith(color: AppColors.petrol),
                      ),
                      Text(stop.name, style: text.titleMedium),
                      if (stop.activity.isNotEmpty) Text(stop.activity),
                      if (stop.note case final note? when note.isNotEmpty)
                        Text(note, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
                if (placeId != null) const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
