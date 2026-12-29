import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/place.dart';

extension TransitTypeUi on TransitType {
  IconData get icon => switch (this) {
    TransitType.bus => Icons.directions_bus,
    TransitType.metro => Icons.subway,
    TransitType.train => Icons.train,
  };

  String label(AppLocalizations l10n) => switch (this) {
    TransitType.bus => l10n.bus,
    TransitType.metro => l10n.metro,
    TransitType.train => l10n.train,
  };
}

class TransitStopTile extends StatelessWidget {
  const TransitStopTile(this.stop, {this.transferTo, super.key});

  final TransitStop stop;

  /// Haritada bu duraktan aktarma çizilen hat.
  final TransitStop? transferTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final note = stop.transferNote?.of(Localizations.localeOf(context).languageCode);
    final access = switch (transferTo) {
      final target? => l10n.transferTo(target.line),
      null => l10n.walkMinutes(stop.walkMinutes),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(stop.type.icon, color: AppColors.petrol),
      title: Text('${stop.type.label(l10n)} ${stop.line}'),
      subtitle: Text(['${stop.stop}, $access', ?note].join('\n')),
    );
  }
}
