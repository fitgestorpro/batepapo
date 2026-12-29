import 'package:flutter/material.dart';

/// Identidade visual do app: todas as cores moram aqui.
class Cores {
  static const indigo = Color(0xFF2E2A72);
  static const coral = Color(0xFFD9482B);
  static const fundo = Color(0xFFF5F4FA);
  static const balaoMeu = Color(0xFFE2DFFF);
}

final temaApp = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: Cores.indigo),
  scaffoldBackgroundColor: Cores.fundo,
  appBarTheme: const AppBarTheme(
    backgroundColor: Cores.indigo,
    foregroundColor: Colors.white,
  ),
);
