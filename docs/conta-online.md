# Conta e backup online

A conta é opcional: sem ela, o app funciona inteiro e sem internet. Com ela, a pessoa guarda um backup online e
restaura em outro celular. O conteúdo é o mesmo do backup em arquivo, sem os retratos. O limite é 1 MB por conta.

- **App:** `flutter_app/lib/account/` e `flutter_app/lib/screens/account_screen.dart`.
- **Servidor:** projeto "Stardew Notes" no Supabase (São Paulo). O banco está em `supabase/migrations/`.
- **Chaves:** `config.dart` só tem valores públicos. A chave secreta do Supabase e a senha de e-mail ficam no painel,
  nunca no repositório.

## 1. Envio de e-mails (necessário para outras pessoas criarem conta)

O e-mail padrão do Supabase só entrega para membros da sua organização, e não deixa mudar os textos. Para liberar:

1. Crie um Gmail só para o app (o endereço aparece para quem recebe) e ative a verificação em duas etapas.
2. Em <https://myaccount.google.com/apppasswords>, crie uma senha de app.
3. No painel do Supabase: **Authentication › Emails › SMTP Settings**. Ative o SMTP próprio com servidor
   `smtp.gmail.com`, porta `587`, usuário e remetente iguais ao Gmail do app, e a senha de app.
4. Em **Authentication › Emails › Templates**, troque o conteúdo de **Confirm sign up** e de **Reset password** para usar
   o código, sem link:

   ```html
   <h2>Stardew Notes</h2>
   <p>Seu código é: <strong>{{ .Token }}</strong></p>
   <p>Se você não pediu este código, ignore este e-mail.</p>
   ```
5. Na configuração do provedor **Email**, deixe **Confirm email** ligado e o mínimo da senha em **8**.

Antes disso, dá para testar só com o e-mail da sua conta do Supabase: o e-mail traz um link em vez do código. Toque nele
(a página que abre pode dar erro, mas o e-mail é confirmado), volte ao app e escolha "Já confirmei, quero entrar".
"Esqueci a senha" só funciona depois dos passos acima.

## 2. Login com Google

O código está pronto; o botão aparece quando `googleWebClientId` for preenchido.

1. No [Google Cloud](https://console.cloud.google.com/auth/clients), crie um projeto e preencha a tela de consentimento.
2. Crie um cliente **Android** para cada versão do app, com o pacote e o SHA-1 da chave que assina:
   - teste: `com.rodzza.stvalleytracker.flutter`, com o SHA-1 de `ci/debug.keystore`;
   - loja: `com.rodzza.stvalleytracker`, com o SHA-1 da **chave de assinatura do app** mostrado no Play Console.
3. Crie um cliente **Web**. Copie o ID e a chave secreta dele.
4. No Supabase, em **Authentication › Sign In / Providers › Google**, ative e cole o ID e a chave secreta do cliente Web.
5. Ponha só o **ID** do cliente Web em `googleWebClientId`, em `flutter_app/lib/account/config.dart`. O ID é público; a
   chave secreta não vai para o repositório.

SHA-1 da chave de teste: `89:84:7D:BC:86:B5:A5:95:AD:95:75:EE:66:E3:79:3A:ED:4F:0A:43`

## 3. Antes de publicar na Google Play

- Passos da seção 1, com o mínimo da senha em 8 também no servidor (o padrão dele aceita 6).
- Proteção contra robôs: o Supabase já limita tentativas e envios, mas não há CAPTCHA no cadastro.

- Política de privacidade com o e-mail e o backup, em página pública e com link no app.
- [Exclusão de conta](https://support.google.com/googleplay/android-developer/answer/13327111): o app já apaga a conta
  em **Minha conta › Apagar minha conta**. Falta uma página na web para pedir a exclusão sem o app.
- Declarar e-mail e dados do app no formulário de segurança dos dados.
- No plano grátis, o Supabase pausa projetos com pouco uso em 7 dias. Pausado, a conta não funciona até você reativar
  no painel; o resto do app continua.

## Segurança

- Cada conta só lê e grava o próprio backup (RLS). Sem entrar, nada é acessível. A data é sempre a do servidor.
- Trocar a senha encerra as outras sessões. Apagar a conta apaga o backup junto.
- A sessão fica fora do backup do app e da cópia automática do Android.
- `delete_my_account()` aparece como aviso no painel do Supabase. É intencional: só apaga quem chama.
- O cadastro avisa quando o e-mail já tem conta. O próprio Supabase responde diferente nesse caso.
