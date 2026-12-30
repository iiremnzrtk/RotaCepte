import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_error_text.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/sign_in_prompt.dart';
import '../auth/auth_controller.dart';
import '../discover/data/place.dart';
import '../discover/discover_providers.dart';
import '../profile/saved_routes.dart';
import 'data/route_repository.dart';

const _maxDays = 14;

/// Adresi "ilçe, il" biçiminde olan mekânların illeri, mekânı çok olandan aza.
List<String> routeCities(List<Place> places) {
  final counts = <String, int>{};
  for (final place in places) {
    final parts = place.district.split(', ');
    if (parts.length > 1) counts.update(parts.last, (count) => count + 1, ifAbsent: () => 1);
  }
  return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
}

/// Üç adımlı sihirbaz: gün sayısı, bütçe, ilgi alanları.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  static const _steps = 3;

  int _step = 0;
  String? _city;
  int _days = 2;
  DateTime _start = DateUtils.dateOnly(DateTime.now().add(const Duration(days: 1)));
  int _budget = 2;
  final _interests = <int>{};
  bool _loading = false;
  Object? _error;

  static List<String> _interestLabels(AppLocalizations l10n) => [
    l10n.interestFood,
    l10n.interestHistory,
    l10n.interestMuseums,
    l10n.interestNature,
    l10n.interestArt,
    l10n.interestShopping,
    l10n.interestCare,
  ];

  void _back() => setState(() {
    _step--;
    _error = null;
  });

  Future<void> _pickStart() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
    );
    if (picked != null && mounted) setState(() => _start = picked);
  }

  Future<void> _create() async {
    final labels = _interestLabels(AppLocalizations.of(context));
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final route = await ref
          .read(savedRoutesProvider.notifier)
          .generate(
            PlanRequest(
              days: _days,
              budget: _budget,
              interests: [for (final index in _interests) labels[index]],
              languageCode: Localizations.localeOf(context).languageCode,
              city: _city,
              startDate: _start,
            ),
          );
      if (mounted) context.pushReplacement(Routes.route(route.id));
    } catch (error) {
      debugPrint('Rota oluşturulamadı: $error');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(signedInEmailProvider) != null;
    return PopScope(
      canPop: !signedIn || _step == 0 || _loading,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.planWithAi)),
        body: SafeArea(
          child: !signedIn
              ? const SignInPrompt(icon: Icons.route_outlined)
              : _loading
              ? _Loading(l10n.planLoading)
              : _wizard(l10n),
        ),
      ),
    );
  }

  Widget _wizard(AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    final last = _step == _steps - 1;
    final cities = routeCities(ref.watch(placesProvider).value ?? const []);
    final needsCity = cities.length > 1 && _city == null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey(_step),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: (_step + 1) / _steps,
                  backgroundColor: AppColors.petrolTint,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.planStep(_step + 1, _steps),
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(switch (_step) {
                  0 => l10n.planDaysTitle,
                  1 => l10n.planBudgetTitle,
                  _ => l10n.planInterestsTitle,
                }, style: text.headlineSmall),
              ),
              const SizedBox(height: 24),
              if (_step == 0 && cities.length > 1) ...[
                Text(l10n.planCityTitle, style: text.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final city in cities)
                      ChoiceChip(
                        label: Text(city),
                        selected: _city == city,
                        onSelected: (_) => setState(() => _city = city),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
              if (_step == 0) ...[
                Text(l10n.planStartTitle, style: text.titleMedium),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _pickStart,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(MaterialLocalizations.of(context).formatFullDate(_start)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              switch (_step) {
                0 => _DaysStep(days: _days, onChanged: (days) => setState(() => _days = days)),
                1 => _BudgetStep(
                  budget: _budget,
                  onChanged: (budget) => setState(() => _budget = budget),
                ),
                _ => _InterestsStep(
                  labels: _interestLabels(l10n),
                  selected: _interests,
                  onToggle: (index) => setState(() {
                    if (!_interests.remove(index)) _interests.add(index);
                  }),
                ),
              },
              if (_error case final error?) ...[
                const SizedBox(height: 20),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    apiErrorText(l10n, error),
                    style: text.bodyLarge?.copyWith(color: AppColors.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              if (_step > 0) ...[
                OutlinedButton(onPressed: _back, child: Text(l10n.back)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: needsCity
                      ? null
                      : last
                      ? _create
                      : () => setState(() => _step++),
                  child: Text(
                    last ? l10n.createPlan : l10n.continueAction,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    ),
  );
}

class _DaysStep extends StatelessWidget {
  const _DaysStep({required this.days, required this.onChanged});

  final int days;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        IconButton.outlined(
          tooltip: l10n.fewerDays,
          onPressed: days > 1 ? () => onChanged(days - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.planDaysValue(days),
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: l10n.moreDays,
          onPressed: days < _maxDays ? () => onChanged(days + 1) : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class _BudgetStep extends StatelessWidget {
  const _BudgetStep({required this.budget, required this.onChanged});

  final int budget;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RadioGroup<int>(
      groupValue: budget,
      onChanged: (value) => onChanged(value ?? budget),
      child: Column(
        children: [
          for (final (value, label) in [
            (1, l10n.budgetLow),
            (2, l10n.budgetMedium),
            (3, l10n.budgetHigh),
          ])
            RadioListTile<int>(
              contentPadding: EdgeInsets.zero,
              value: value,
              title: Text(label),
              secondary: ExcludeSemantics(child: Text('₺' * value)),
            ),
        ],
      ),
    );
  }
}

class _InterestsStep extends StatelessWidget {
  const _InterestsStep({required this.labels, required this.selected, required this.onToggle});

  final List<String> labels;
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(AppLocalizations.of(context).planInterestsBody),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (index, label) in labels.indexed)
            FilterChip(
              label: Text(label),
              selected: selected.contains(index),
              onSelected: (_) => onToggle(index),
            ),
        ],
      ),
    ],
  );
}
