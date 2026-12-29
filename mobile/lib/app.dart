import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/settings/locale_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/guide/guide_notifier.dart';
import 'l10n/app_localizations.dart';

class RotaCepteApp extends ConsumerWidget {
  const RotaCepteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(guideNotificationTapsProvider, (_, tap) {
      if (tap.value case final placeId?) ref.read(routerProvider).go(Routes.place(placeId));
    });
    return MaterialApp.router(
      title: 'RotaCepte',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
