import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../auth_controller.dart';
import '../widgets/auth_layout.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final languageCode = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
            languageCode: languageCode,
          );
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthLayout(
      title: l10n.registerTitle,
      children: [
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: InputDecoration(labelText: l10n.name),
                  validator: (value) => (value ?? '').trim().isEmpty ? l10n.errorName : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: l10n.email),
                  validator: (value) => validateEmail(value, l10n),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  autofillHint: AutofillHints.newPassword,
                  helperText: l10n.passwordHelp,
                ),
                const SizedBox(height: 16),
                FormField<bool>(
                  initialValue: false,
                  validator: (value) => value == true ? null : l10n.errorKvkk,
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CheckboxListTile(
                        value: field.value,
                        onChanged: field.didChange,
                        isError: field.hasError,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.kvkkConsent),
                      ),
                      TextButton(
                        onPressed: () => context.push(Routes.kvkk),
                        child: Text(l10n.kvkkRead),
                      ),
                      if (field.hasError)
                        Text(field.errorText!, style: const TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
                if (_error != null) FormErrorText(authErrorMessage(_error!, l10n)),
                const SizedBox(height: 24),
                SubmitButton(label: l10n.registerTitle, busy: _busy, onPressed: _submit),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy ? null : () => context.go(Routes.login),
          child: Text(l10n.haveAccount),
        ),
      ],
    );
  }
}
