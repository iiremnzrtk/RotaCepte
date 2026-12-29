import '../../l10n/app_localizations.dart';
import 'api_client.dart';

/// Yapay zekâ isteklerindeki hatanın kullanıcıya gösterilen açıklaması.
String apiErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(statusCode: 401) => l10n.errorSession,
  ApiException(statusCode: 429) => l10n.errorTooMany,
  ApiException(statusCode: >= 500) => l10n.errorAiUnavailable,
  _ => l10n.errorGeneric,
};
