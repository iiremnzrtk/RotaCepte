import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../data/place.dart';

class TransitStopTile extends StatelessWidget {
  const TransitStopTile(this.stop, {this.transferTo, super.key});

  final TransitStop stop;

  /// Haritada bu duraktan aktarma çizilen hat.
  final TransitStop? transferTo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, type) = switch (stop.type) {
      TransitType.bus => (Icons.directions_bus, l10n.bus),
      TransitType.metro => (Icons.subway, l10n.metro),
      TransitType.train => (Icons.train, l10n.train),
    };
    final note = stop.transferNote?.of(Localizations.localeOf(context).languageCode);
    final access = switch (transferTo) {
      final target? => l10n.transferTo(target.line),
      null => l10n.walkMinutes(stop.walkMinutes),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.petrol),
      title: Text('$type ${stop.line}'),
      subtitle: Text(['${stop.stop}, $access', ?note].join('\n')),
    );
  }
}
