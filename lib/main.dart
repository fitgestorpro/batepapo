// ============================================================
// main.dart — a PORTA DE ENTRADA do app.
// ------------------------------------------------------------
// Todo app Flutter começa pela função main().
// Ela liga o app e mostra a primeira tela
// (a lista de conversas).
// ============================================================

import 'package:flutter/material.dart';

import 'app_config.dart';
import 'telas/lista_conversas.dart';

void main() {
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

      // As cores do app: verde-escuro, no estilo dos apps
      // de mensagem (igual à referência do WhatsApp).
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF075E54),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF075E54),
          foregroundColor: Colors.white,
        ),
        useMaterial3: true,
      ),

      // Primeira tela ao abrir o app:
      home: const ListaConversas(),
    );
  }
}
