import 'package:material_ui/material_ui.dart';

import '../data/place.dart';
import 'place_labels.dart';

/// Kapak fotoğrafı; fotoğraf yoksa ya da yüklenmezse kategori simgesi.
class PlaceCover extends StatelessWidget {
  const PlaceCover(
    this.place, {
    required this.height,
    required this.iconSize,
    required this.radius,
    this.width,
    super.key,
  });

  final Place place;
  final double? width;
  final double height;
  final double iconSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final style = place.category.style;
    final icon = Center(
      child: Icon(style.icon, size: iconSize, color: style.color),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: style.tint,
        child: switch (place.coverUrl) {
          final url? => Image.network(
            '${url.removeFragment()}',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => icon,
          ),
          null => icon,
        },
      ),
    );
  }
}
