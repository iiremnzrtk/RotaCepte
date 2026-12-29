import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error_text.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/sign_in_prompt.dart';
import '../auth/auth_controller.dart';
import 'assistant_controller.dart';
import 'widgets/composer.dart';
import 'widgets/language_bar.dart';

class AssistantScreen extends ConsumerWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (ref.watch(signedInEmailProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tabAssistant)),
        body: const SignInPrompt(icon: Icons.forum_outlined),
      );
    }
    final state = ref.watch(assistantProvider);
    final controller = ref.read(assistantProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabAssistant)),
      body: Column(
        children: [
          Expanded(child: _Conversation(state)),
          Material(
            color: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                children: [
                  SegmentedButton<AssistantMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: AssistantMode.chat, label: Text(l10n.assistantModeChat)),
                      ButtonSegment(
                        value: AssistantMode.translate,
                        label: Text(l10n.assistantModeTranslate),
                      ),
                    ],
                    selected: {state.mode},
                    onSelectionChanged: state.busy
                        ? null
                        : (value) => controller.setMode(value.single),
                  ),
                  if (state.mode == AssistantMode.translate) const LanguageBar(),
                  const SizedBox(height: 8),
                  const Composer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Conversation extends ConsumerWidget {
  const _Conversation(this.state);

  final AssistantState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final chat = state.mode == AssistantMode.chat;
    // Liste ters çizilir: en yeni ileti her zaman altta görünür kalır.
    final items = <Widget>[
      if (state.problem case final problem?)
        _Notice(switch (problem) {
          VoiceProblem.microphoneDenied => l10n.microphoneDenied,
          VoiceProblem.nothingHeard => l10n.nothingHeard,
          VoiceProblem.noVoiceForLanguage => l10n.noVoice,
          _ => apiErrorText(l10n, problem),
        }),
      if (state.error case final error?)
        _Notice(
          apiErrorText(l10n, error),
          onRetry: state.busy ? null : ref.read(assistantProvider.notifier).retry,
        ),
      if (state.sending)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Semantics(
            liveRegion: true,
            child: Text(
              chat ? l10n.assistantTyping : l10n.translating,
              style: text.bodyMedium?.copyWith(color: AppColors.muted),
            ),
          ),
        ),
      for (final message in state.messages.reversed) _Bubble(message),
      if (state.messages.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            chat ? l10n.assistantEmpty : l10n.translateEmpty,
            style: text.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      if (ref.watch(apiClientProvider) == null)
        Text(
          l10n.sampleData,
          style: text.bodySmall?.copyWith(color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
    ];
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      itemCount: items.length,
      itemBuilder: (_, index) => items[index],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(message, style: const TextStyle(color: AppColors.error)),
        ),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(AppLocalizations.of(context).retry)),
      ],
    ),
  );
}

class _Bubble extends ConsumerWidget {
  const _Bubble(this.message);

  final AssistantMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = message.fromUser;
    final speaking = ref.watch(assistantProvider.select((s) => s.speakingId == message.id));
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsetsDirectional.only(
          top: 6,
          bottom: 6,
          start: mine ? 40 : 0,
          end: mine ? 0 : 24,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: mine ? AppColors.petrolTint : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: mine ? null : Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: mine ? l10n.youSaid : l10n.assistantSaid,
              child: SelectableText(message.text, style: Theme.of(context).textTheme.bodyLarge),
            ),
            if (message.sources.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final source in message.sources)
                    ActionChip(
                      avatar: const Icon(Icons.place_outlined),
                      label: Text(source.name),
                      onPressed: () => context.push(Routes.place(source.id)),
                    ),
                ],
              ),
            ],
            if (!mine)
              TextButton.icon(
                onPressed: () => ref.read(assistantProvider.notifier).toggleSpeech(message),
                icon: Icon(speaking ? Icons.stop : Icons.volume_up_outlined),
                label: Text(speaking ? l10n.stopListening : l10n.listen),
              ),
          ],
        ),
      ),
    );
  }
}
