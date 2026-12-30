import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/server_wait.dart';
import '../data/place.dart';
import '../discover_providers.dart';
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
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.planner),
        icon: const Icon(Icons.add),
        label: Text(l10n.planWithAi),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _header(context, l10n),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: _CategoryBar()),
                  if (places.hasValue) ...[
                    const SliverToBoxAdapter(child: _CityBar()),
                    if (ref.watch(cityFilterProvider) == null ||
                        ref.watch(cityFilterProvider) == 'Ankara')
                      const SliverToBoxAdapter(child: _DistrictBar()),
                  ],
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

  Widget _header(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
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
                icon: const Icon(Icons.wb_sunny_outlined, color: AppColors.petrol),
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

  static const _cities = <String?>[null, 'Ankara', 'Bartın', 'İzmir', 'Kocaeli'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(cityFilterProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          for (final city in _cities)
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
    'Kızılay',
    'Tunalı',
    'Bahçelievler',
    'Altındağ',
    'Keçiören',
    'Çukurambar',
    'Batıkent',
    'Eryaman',
    'Gölbaşı',
    'Mamak',
    'Sincan',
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

class _SeasonalBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Material(
        color: AppColors.petrolTint,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.push(Routes.seasonal),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.wb_sunny_outlined, color: AppColors.petrol),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bu Mevsim Ankara & Akıllı Fiyat Planı',
                        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                      Text(
                        'Mevsime göre öneriler, rota ve bütçe hesaplayıcı',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.petrol),
              ],
            ),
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
