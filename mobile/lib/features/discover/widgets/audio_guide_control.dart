import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Sesli rehber kontrolü. Ses kaydı Faz 5'ten gelene kadar yalnızca süre ilerler.
class AudioGuideControl extends StatefulWidget {
  const AudioGuideControl({required this.duration, super.key});

  final Duration duration;

  @override
  State<AudioGuideControl> createState() => _AudioGuideControlState();
}

class _AudioGuideControlState extends State<AudioGuideControl> {
  Timer? _timer;
  int _seconds = 0;

  bool get _playing => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() => setState(() {
    if (_playing) {
      _stop();
      return;
    }
    if (_seconds >= widget.duration.inSeconds) _seconds = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _seconds++;
        if (_seconds >= widget.duration.inSeconds) _stop();
      });
    });
  });

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  String _clock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = widget.duration.inSeconds;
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
            tooltip: _playing ? l10n.pause : l10n.play,
            icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            onPressed: _toggle,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.audioGuide, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: _seconds / total,
                    backgroundColor: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${_clock(_seconds)} / ${_clock(total)}'),
                Text(l10n.audioSample, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
