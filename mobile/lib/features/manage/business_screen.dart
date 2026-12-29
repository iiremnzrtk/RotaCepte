import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_router.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_controller.dart';
import 'managed_place_list.dart';

/// İşletme sahibinin mekân seçimi. API mekânın sahibini bildirmediğinden bütün
/// mekânlar listelenir, yetkiyi kaydederken sunucu denetler.
class BusinessScreen extends ConsumerWidget {
  const BusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userId = ref.watch(signedInUserProvider)?.id ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.businessTitle)),
      body: SafeArea(
        child: ManagedPlaceList(
          header: Text(l10n.businessBody(userId)),
          onTap: (place) => context.push(Routes.businessPlace(place.id)),
        ),
      ),
    );
  }
}
