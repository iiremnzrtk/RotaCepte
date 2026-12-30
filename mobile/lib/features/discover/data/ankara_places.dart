import 'ankara_bahceli_altindag.dart';
import 'ankara_catalog_builder.dart';
import 'ankara_kecioren_diger.dart';
import 'ankara_kizilay_tunali.dart';
import 'ankara_museums.dart';
import 'place.dart';

/// Ankara'daki tüm müzeler, tarihi yerler, Aspava restoranları, kafeler
/// ve berber/kuaförler (1000+ mekân).
final ankaraPlaces = <Place>[
  ...kizilayAndTunaliPlaces,
  ...bahceliAndAltindagPlaces,
  ...keciorenAndOuterAnkaraPlaces,
  ...ankaraMuseumPlaces,
  ...buildAnkaraDistrictCatalog(),
];
