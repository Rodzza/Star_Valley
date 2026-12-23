/// Endereço do servidor das contas. Tudo aqui é público e vai dentro do APK: quem protege os dados são as regras do
/// banco (`supabase/migrations`). A chave secreta (`sb_secret_…` ou `service_role`) nunca entra no app nem no repositório.
abstract final class AccountConfig {
  static const url = 'https://lqpxmghwequoqgnoawgr.supabase.co';
  static const publishableKey = 'sb_publishable_kAV57CnBSZfTrLjWFE4bdw_fLUJwUJ9';

  /// ID do cliente **Web** no Google Cloud (`….apps.googleusercontent.com`). Vazio = o botão do Google não aparece.
  /// Passo a passo em `docs/conta-online.md`.
  static const googleWebClientId = '';
}
