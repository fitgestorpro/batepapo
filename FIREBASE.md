# Como ligar o app ao Firebase (plano grátis)

1. Em console.firebase.google.com, crie um projeto.
2. Authentication > Método de login: ative "E-mail/senha".
3. Firestore Database: crie o banco em modo de produção.
4. Na aba Regras, cole o conteúdo de `firestore.rules` e publique.
5. Configurações do projeto > Seus apps > Android, com o pacote
   `com.northland.batepapo`. Baixe o `google-services.json`.
6. Copie dele para `lib/firebase_config.dart`:
   - apiKey: `current_key`
   - appId: `mobilesdk_app_id`
   - messagingSenderId: `project_number`
   - projectId: `project_id`
7. Envie ao GitHub e instale o novo APK em dois celulares.
8. Crie uma conta em cada um e adicione a outra pelo e-mail.
9. (Só na etapa das fotos, com o plano Blaze) No Storage,
   publique as regras do arquivo `storage.rules`.
