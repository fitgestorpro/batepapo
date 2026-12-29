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

// ============================================================
// ETIQUETAS DE PEDIDO — a conversa do lojista anda por etapas:
// Novo -> Em preparo -> Entregue.
// ============================================================

/// As etapas possíveis de um pedido.
const etiquetasPedido = ['Novo', 'Em preparo', 'Entregue'];

/// A cor de cada etapa.
Color corEtiqueta(String etiqueta) {
  switch (etiqueta) {
    case 'Novo':
      return const Color(0xFFB07D10); // âmbar escuro
    case 'Em preparo':
      return const Color(0xFFD9482B); // coral
    case 'Entregue':
      return const Color(0xFF2E7D32); // verde escuro
    default:
      return Colors.grey;
  }
}

/// O selinho colorido com o nome da etapa.
class SeloEtiqueta extends StatelessWidget {
  final String etiqueta;

  const SeloEtiqueta({super.key, required this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: corEtiqueta(etiqueta),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        etiqueta,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
