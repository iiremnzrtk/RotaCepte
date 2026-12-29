import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../guide/guide_playback.dart';
import '../data/place.dart';

/// Sesli rehber kontrolü. Mekânın kaydı yoksa yalnızca süre ilerler.
class AudioGuideControl extends ConsumerStatefulWidget {
  const AudioGuideControl({required this.place, super.key});

  final Place place;

  @override
  ConsumerState<AudioGuideControl> createState() => _AudioGuideControlState();
}

class _AudioGuideControlState extends ConsumerState<AudioGuideControl> {
  late final GuidePlayback _playback = ref.read(guidePlaybackProvider.notifier);

  @override
  void initState() {
    super.initState();
    _playback;
  }

  @override
  void dispose() {
    // Kontrol ekrandan kalkınca ses de durur. Durum, ağaç kurulurken değiştirilemez.
    final placeId = widget.place.id;
    unawaited(Future.microtask(() => _playback.stop(placeId)));
    super.dispose();
  }

  static String _clock(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final place = widget.place;
    final playback = ref.watch(guidePlaybackProvider);
    final current = playback.placeId == place.id ? playback : const GuidePlaybackState();
    final total = current.total ?? place.audioGuide;
    final fraction = total == null || total == Duration.zero
        ? 0.0
        : (current.position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.petrolTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton.filled(
            iconSize: 28,
            tooltip: current.playing ? l10n.pause : l10n.play,
            icon: Icon(current.playing ? Icons.pause : Icons.play_arrow),
            onPressed: () => _playback.toggle(place),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.audioGuide, style: text.titleMedium),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: fraction,
                    backgroundColor: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  total == null
                      ? _clock(current.position)
                      : '${_clock(current.position)} / ${_clock(total)}',
                ),
                if (place.audioGuideUrl == null) Text(l10n.audioSample, style: text.bodySmall),
                if (current.failed)
                  Semantics(liveRegion: true, child: Text(l10n.audioFailed, style: text.bodySmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
