// ============================================================
// main.dart — a PORTA DE ENTRADA do app.
// ------------------------------------------------------------
// Todo app Flutter começa pela função main().
// Ela liga o app e mostra a primeira tela
// (a lista de conversas).
// ============================================================

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_config.dart';
import 'firebase_config.dart';
import 'online/entrada.dart';
import 'repositorio.dart';
import 'telas/lista_conversas.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (firebaseOpcoes.projectId.isNotEmpty) {
    await Firebase.initializeApp(options: firebaseOpcoes);
  }
  // Traz de volta as conversas salvas no aparelho
  // (persistência local do modo demonstração).
  await repositorio.carregar();
  // runApp = "coloque este app na tela do celular".
  runApp(const BatePapoApp());
}

/// O app inteiro (a "casca" que segura todas as telas).
class BatePapoApp extends StatelessWidget {
  const BatePapoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // O nome vem do arquivo de configuração (lugar único!).
      title: AppConfig.nomeApp,

      // Não mostrar a faixinha vermelha "DEBUG" no canto.
      debugShowCheckedModeBanner: false,

      theme: temaApp,

      // Primeira tela ao abrir o app:
      home: firebaseOpcoes.projectId.isEmpty
          ? const ListaConversas()
          : const Entrada(),
    );
  }
}
