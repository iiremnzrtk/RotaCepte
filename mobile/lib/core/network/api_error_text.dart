import '../../l10n/app_localizations.dart';
import 'api_client.dart';

/// Yapay zekâ isteklerindeki hatanın kullanıcıya gösterilen açıklaması.
String apiErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(statusCode: 401) => l10n.errorSession,
  ApiException(statusCode: 429) => l10n.errorTooMany,
  ApiException(statusCode: >= 500) => l10n.errorAiUnavailable,
  _ => l10n.errorGeneric,
};

/// Yorum, işletme ve yönetim isteklerindeki hatanın açıklaması.
String manageErrorText(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(statusCode: 401) => l10n.errorSession,
  ApiException(statusCode: 403) => l10n.errorForbidden,
  ApiException(statusCode: 404) => l10n.errorNotFound,
  ApiException(statusCode: 400 || 409 || 422) => l10n.errorRejected,
  ApiException(statusCode: 429) => l10n.errorTooMany,
  _ => l10n.errorGeneric,
};
