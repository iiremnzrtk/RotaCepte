import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/server_wait.dart';
import '../data/auth_repository.dart';

/// Dil, giriş ve kayıt ekranlarının ortak düzeni.
class AuthLayout extends StatelessWidget {
  const AuthLayout({required this.title, required this.children, this.body, super.key});

  final String title;
  final String? body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                Row(
                  children: [
                    const Icon(Icons.near_me, color: AppColors.petrol),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'RotaCepte',
                        style: text.titleMedium?.copyWith(color: AppColors.petrol),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Semantics(header: true, child: Text(title, style: text.headlineMedium)),
                if (body != null) ...[
                  const SizedBox(height: 8),
                  Text(body!, style: text.bodyLarge?.copyWith(color: AppColors.muted)),
                ],
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.autofillHint,
    this.helperText,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String autofillHint;
  final String? helperText;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      autofillHints: [widget.autofillHint],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: l10n.password,
        helperText: widget.helperText,
        suffixIcon: IconButton(
          tooltip: _hidden ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: (value) => (value ?? '').length < 8 ? l10n.errorPassword : null,
    );
  }
}

/// Gönderim hatası; ekran okuyucu belirdiği anda okur.
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(message, style: const TextStyle(color: AppColors.error)),
      ),
    );
  }
}

class SubmitButton extends StatelessWidget {
  const SubmitButton({required this.label, required this.busy, required this.onPressed, super.key});

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: busy ? null : onPressed,
          child: busy
              ? SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, semanticsLabel: label),
                )
              : Text(label),
        ),
        if (busy) const ServerWakeHint(),
      ],
    );
  }
}

String? validateEmail(String? value, AppLocalizations l10n) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim()) ? null : l10n.errorEmail;

String authErrorMessage(Object error, AppLocalizations l10n) => switch (error) {
  AuthException(error: AuthError.emailTaken) => l10n.errorEmailTaken,
  AuthException(error: AuthError.invalidCredentials) => l10n.errorCredentials,
  _ => l10n.errorGeneric,
};
