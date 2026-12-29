import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../assistant_controller.dart';

/// Yazı alanı ve mikrofon. Kayıt sürerken yerini süre ve kayıt düğmeleri alır.
class Composer extends ConsumerStatefulWidget {
  const Composer({super.key});

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final _text = TextEditingController();

  AssistantController get _controller => ref.read(assistantProvider.notifier);

  String get _language => Localizations.localeOf(context).languageCode;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    if (_text.text.trim().isEmpty || ref.read(assistantProvider).busy) return;
    _controller.send(_text.text, language: _language);
    _text.clear();
  }

  static String _clock(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(assistantProvider);
    return switch (state.voice) {
      VoicePhase.recording => Row(
        children: [
          IconButton(
            tooltip: l10n.cancelRecording,
            onPressed: _controller.cancelRecording,
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
          ),
          Expanded(
            child: Text(l10n.recording(_clock(state.recorded)), textAlign: TextAlign.center),
          ),
          IconButton.filled(
            tooltip: l10n.finishRecording,
            onPressed: () => _controller.finishRecording(language: _language),
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      VoicePhase.transcribing => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Semantics(liveRegion: true, child: Text(l10n.transcribing)),
      ),
      VoicePhase.idle => _input(l10n, state),
    };
  }

  Widget _input(AppLocalizations l10n, AssistantState state) {
    final hint = state.mode == AssistantMode.chat ? l10n.assistantHint : l10n.translateHint;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _text,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            inputFormatters: [
              LengthLimitingTextInputFormatter(AssistantController.maxLength(state.mode)),
            ],
            decoration: InputDecoration(labelText: hint),
          ),
        ),
        const SizedBox(width: 4),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, value, _) => value.text.trim().isEmpty
              ? IconButton.filled(
                  tooltip: l10n.recordVoice,
                  onPressed: state.busy
                      ? null
                      : () => _controller.startRecording(language: _language),
                  icon: const Icon(Icons.mic),
                )
              : IconButton.filled(
                  tooltip: l10n.send,
                  onPressed: state.busy ? null : _send,
                  icon: const Icon(Icons.send),
                ),
        ),
      ],
    );
  }
}
