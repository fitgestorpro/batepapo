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

/// O selinho da etiqueta, que aparece embaixo do nome
/// na barra do chat e na lista de conversas.
class SeloEtiqueta extends StatelessWidget {
  final String etiqueta;

  const SeloEtiqueta({super.key, required this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: corEtiqueta(etiqueta).withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        etiqueta,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: corEtiqueta(etiqueta),
        ),
      ),
    );
  }
}


// ============================================================
// SELO DE VERIFICADO — a estrelinha azul de conta
// verificada, que aparece ao lado do nome.
// ============================================================

/// Selo azul de conta verificada.
class SeloVerificado extends StatelessWidget {
  final double tamanho;

  const SeloVerificado({super.key, this.tamanho = 18});

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.verified, size: tamanho, color: Colors.blue);
  }
}

/// O status da MINHA mensagem, ESCRITO — estilo iPhone
/// (decisão do dono em 29/12/2026: nada de tiques do
/// WhatsApp). Enviada não mostra nada; entregue mostra
/// "Entregue"; lida mostra "Lida" — em letrinha cinza
/// embaixo do balão.
class StatusMensagem extends StatelessWidget {
  final String status;

  const StatusMensagem({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'lida':
        return Text('Lida',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600));
      case 'entregue':
        return Text('Entregue',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600));
      default:
        return const SizedBox.shrink();
    }
  }
}
