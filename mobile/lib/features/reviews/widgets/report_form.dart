import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/form_sheet.dart';
import '../data/review_repository.dart';

/// Uygunsuz yorumu bildirir; gönderilince `true` ile kapanır.
class ReportForm extends ConsumerStatefulWidget {
  const ReportForm(this.reviewId, {super.key});

  final String reviewId;

  @override
  ConsumerState<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<ReportForm> with FormSubmit {
  final _details = TextEditingController();
  String? _reason;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final details = _details.text.trim();
    final reason = details.isEmpty ? _reason! : '$_reason: $details';
    final sent = await submit(
      () => ref.read(reviewRepositoryProvider).report(widget.reviewId, reason),
      describe: (l10n, error) => switch (error) {
        ApiException(statusCode: 409) => l10n.reportExists,
        _ => manageErrorText(l10n, error),
      },
    );
    if (sent && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(l10n.reportTitle),
        RadioGroup<String>(
          groupValue: _reason,
          onChanged: (reason) => setState(() => _reason = reason),
          child: Column(
            children: [
              for (final reason in [
                l10n.reportInsult,
                l10n.reportSpam,
                l10n.reportPhoto,
                l10n.reportFalse,
                l10n.reportOther,
              ])
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  value: reason,
                  title: Text(reason),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _details,
          // Sebep metniyle birlikte 255 karakter sınırına sığar.
          maxLength: 200,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(labelText: l10n.reportDetails),
        ),
        const SizedBox(height: 12),
        SubmitArea(
          label: l10n.reportSend,
          busy: busy,
          error: submitError,
          onSubmit: _reason == null ? null : _submit,
        ),
      ],
    );
  }
}
