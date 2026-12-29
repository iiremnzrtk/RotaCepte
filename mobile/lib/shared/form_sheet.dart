import 'package:material_ui/material_ui.dart';

import '../core/network/api_error_text.dart';
import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';

/// Sunucuya gönderilen formların bekleme ve hata durumu.
mixin FormSubmit<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? submitError;

  /// İşlem başarılıysa ve ekran hâlâ açıksa `true` döner.
  Future<bool> submit(
    Future<void> Function() action, {
    String Function(AppLocalizations l10n, Object error) describe = manageErrorText,
  }) async {
    if (busy) return false;
    setState(() {
      busy = true;
      submitError = null;
    });
    try {
      await action();
      if (!mounted) return false;
      setState(() => busy = false);
      return true;
    } catch (error) {
      debugPrint('İşlem tamamlanamadı: $error');
      if (mounted) {
        setState(() {
          busy = false;
          submitError = describe(AppLocalizations.of(context), error);
        });
      }
      return false;
    }
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.error),
    ),
  );
}

/// Hata satırı ve beklerken kapanan kaydetme düğmesi.
class SubmitArea extends StatelessWidget {
  const SubmitArea({
    required this.label,
    required this.busy,
    required this.error,
    required this.onSubmit,
    super.key,
  });

  final String label;
  final bool busy;
  final String? error;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (error case final error?) ...[ErrorText(error), const SizedBox(height: 12)],
      FilledButton(
        onPressed: busy ? null : onSubmit,
        child: busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 3))
            : Text(label, textAlign: TextAlign.center),
      ),
    ],
  );
}

/// Klavyenin üstünde kalan, uzun içerikte kayan alt sayfa.
Future<T?> showFormSheet<T>(BuildContext context, Widget form) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  showDragHandle: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), child: form),
  ),
);

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
