import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Tam ekran yükleme göstergesi. Sunucu uyanıyorsa [ServerWakeHint] belirir.
class ServerLoading extends StatelessWidget {
  const ServerLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [CircularProgressIndicator(), ServerWakeHint()],
      ),
    ),
  );
}

/// Bekleme uzarsa nedenini açıklar; kısa beklemede hiç görünmez.
class ServerWakeHint extends StatefulWidget {
  const ServerWakeHint({super.key});

  static const delay = Duration(seconds: 5);

  @override
  State<ServerWakeHint> createState() => _ServerWakeHintState();
}

class _ServerWakeHintState extends State<ServerWakeHint> {
  late final Timer _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(ServerWakeHint.delay, () => setState(() => _visible = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_visible
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(AppLocalizations.of(context).serverWaking, textAlign: TextAlign.center),
          ),
        );
}
