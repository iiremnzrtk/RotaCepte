import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/season_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/server_wait.dart';
import '../../map/transit_guide_sheet.dart';
import '../data/place.dart';
import '../discover_providers.dart';
import '../widgets/city_illustrations.dart';
import '../widgets/place_card.dart';
import '../widgets/place_labels.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final _search = TextEditingController(text: ref.read(searchQueryProvider));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String query) => ref.read(searchQueryProvider.notifier).update(query);

  void _clearSearch() {
    _search.clear();
    _setQuery('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final places = ref.watch(filteredPlacesProvider);
    final allPlaces = ref.watch(placesProvider).value ?? const <Place>[];
    final season = ref.watch(seasonProvider);
    final palette = seasonPalettes[season]!;
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: palette.gradientStart,
        foregroundColor: Colors.white,
        onPressed: () => context.push(Routes.planner),
        icon: const Icon(Icons.auto_awesome),
        label: Text(l10n.planWithAi),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _header(context, l10n, palette),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  if (places.hasValue && !isLargeText) ...[
                    SliverToBoxAdapter(
                      child: _EditorialHeroCard(
                        palette: palette,
                        selectedSeason: season,
                        selectedCity: ref.watch(cityFilterProvider),
                        totalCount: allPlaces.length,
                        onSelectSeason: ref.read(seasonProvider.notifier).select,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: CityShowcaseStrip(
                        places: allPlaces,
                        selectedCity: ref.watch(cityFilterProvider),
                        palette: palette,
                        onSelectCity: (city) {
                          ref.read(cityFilterProvider.notifier).select(city);
                          if (city != null && city != 'Ankara') {
                            ref.read(districtFilterProvider.notifier).select(null);
                          }
                        },
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 6)),
                  ],
                  const SliverToBoxAdapter(child: _CategoryBar()),
                  if (places.hasValue &&
                      (ref.watch(cityFilterProvider) == null ||
                          ref.watch(cityFilterProvider) == 'Ankara') &&
                      isLargeText)
                    const SliverToBoxAdapter(child: _CityBar()),
                  if (places.hasValue &&
                      (ref.watch(cityFilterProvider) == null ||
                          ref.watch(cityFilterProvider) == 'Ankara'))
                    const SliverToBoxAdapter(child: _DistrictBar()),
            ...switch (places) {
              AsyncValue(value: final items?) when items.isNotEmpty => _results(items, l10n),
              AsyncValue(hasValue: true) => [
                _Message(
                  title: l10n.emptyTitle,
                  body: l10n.emptyBody,
                  action: l10n.clearFilters,
                  onAction: () {
                    _clearSearch();
                    ref.read(categoryFilterProvider.notifier).select(null);
                    ref.read(cityFilterProvider.notifier).select(null);
                    ref.read(districtFilterProvider.notifier).select(null);
                  },
                ),
              ],
              AsyncValue(hasError: true) => [
                _Message(
                  title: l10n.loadError,
                  action: l10n.retry,
                  onAction: () => ref.invalidate(placesProvider),
                ),
              ],
              _ => const [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: ServerLoading()),
                  ),
                ),
              ],
            },
          ],
        ),
      ),
        ],
      ),
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l10n, SeasonPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(l10n.homeTitle, style: Theme.of(context).textTheme.headlineMedium),
                ),
              ),
              IconButton(
                tooltip: 'Mevsim & Fiyat Planı',
                icon: Icon(palette.icon, color: palette.accent),
                onPressed: () => context.push(Routes.seasonal),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder(
            valueListenable: _search,
            builder: (context, value, _) => TextField(
              controller: _search,
              onChanged: _setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: l10n.searchHint,
                floatingLabelBehavior: FloatingLabelBehavior.never,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.clearSearch,
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _results(List<Place> items, AppLocalizations l10n) => [
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      sliver: SliverToBoxAdapter(
        child: Semantics(
          liveRegion: true,
          child: Text(
            l10n.placeCount(items.length),
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
      ),
    ),
    SliverPadding(
      // Alt boşluk, son kartın düğmenin altında kalmasını önler.
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            PlaceCard(place: items[index], onTap: () => context.go(Routes.place(items[index].id))),
      ),
    ),
  ];
}

class _CategoryBar extends ConsumerWidget {
  const _CategoryBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(categoryFilterProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final category in [null, ...PlaceCategory.values])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(category?.label(l10n) ?? l10n.categoryAll),
                selected: selected == category,
                onSelected: (_) => ref.read(categoryFilterProvider.notifier).select(category),
              ),
            ),
        ],
      ),
    );
  }
}

class _CityBar extends ConsumerWidget {
  const _CityBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(cityFilterProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          for (final city in <String?>[null, ...cities])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: city == null
                    ? null
                    : const Icon(Icons.location_city, size: 16),
                label: Text(city ?? 'Tüm şehirler'),
                selected: selected == city,
                onSelected: (_) {
                  ref.read(cityFilterProvider.notifier).select(city);
                  if (city != null && city != 'Ankara') {
                    ref.read(districtFilterProvider.notifier).select(null);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _DistrictBar extends ConsumerWidget {
  const _DistrictBar();

  static const _districts = <String?>[
    null,
    'Çankaya',
    'Etimesgut',
    'Yenimahalle',
    'Altındağ',
    'Gölbaşı',
    'Keçiören',
    'Sincan',
    'Mamak',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(districtFilterProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          for (final district in _districts)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(district ?? 'Tüm semtler'),
                selected: selected == district,
                onSelected: (_) => ref.read(districtFilterProvider.notifier).select(district),
              ),
            ),
        ],
      ),
    );
  }
}

class _EditorialHeroCard extends StatelessWidget {
  const _EditorialHeroCard({
    required this.palette,
    required this.selectedSeason,
    required this.selectedCity,
    required this.totalCount,
    required this.onSelectSeason,
  });

  final SeasonPalette palette;
  final AppSeason selectedSeason;
  final String? selectedCity;
  final int totalCount;
  final ValueChanged<AppSeason> onSelectSeason;

  String get _backdropAsset => switch ((selectedCity, selectedSeason)) {
    ('Bartın', _) => 'assets/images/amasra_sahil.jpg',
    ('Eskişehir', _) => 'assets/images/eskisehir_masal_satosu.jpg',
    ('İzmir', _) => 'assets/images/izmir_deniz.jpg',
    ('Kocaeli', _) => 'assets/images/kocaeli_korfez.jpg',
    ('Ankara', _) => 'assets/images/anitkabir.jpg',
    (_, AppSeason.summer) => 'assets/images/izmir_deniz.jpg',
    (_, AppSeason.spring) => 'assets/images/amasra_sahil.jpg',
    (_, AppSeason.autumn) => 'assets/images/segmenler_parki.jpg',
    (_, AppSeason.winter) => 'assets/images/ankara_kalesi.jpg',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.gradientStart, palette.gradientEnd],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Opacity(
                  opacity: 0.22,
                  child: Image.asset(
                    _backdropAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                ),
              ),
              Positioned(
                right: -10,
                bottom: 0,
                left: 0,
                child: Opacity(
                  opacity: 0.28,
                  child: CitySketchIllustration(
                    city: selectedCity,
                    strokeColor: Colors.white,
                    height: 82,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(palette.icon, size: 15, color: Colors.white),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            selectedCity == null
                                ? 'Denizden Başkente · $totalCount Mekân'
                                : '$selectedCity · ${palette.label} Rotası',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      palette.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final s in AppSeason.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(seasonPalettes[s]!.label),
                                selected: s == selectedSeason,
                                onSelected: (_) => onSelectSeason(s),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ActionChip(
                            avatar: const Icon(Icons.alt_route, size: 15),
                            label: const Text('Ulaşım & Fiyatlar'),
                            onPressed: () => showTransitGuideSheet(context),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.action, required this.onAction, this.body});

  final String title;
  final String? body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 56, 32, 96),
        child: Column(
          children: [
            Text(title, style: text.titleLarge, textAlign: TextAlign.center),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(body!, style: text.bodyLarge, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 20),
            OutlinedButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
