// ============================================================
// MODELOS — as "fichas" que descrevem os dados do app.
// ------------------------------------------------------------
// Pense num modelo como um formulário em branco:
// ele define QUAIS informações cada coisa tem.
// Por enquanto os dados são de exemplo (fictícios);
// na Fase 1 eles virão do servidor (Firebase).
// ============================================================

/// Uma mensagem dentro de uma conversa.
class Mensagem {
  /// O texto da mensagem.
  final String texto;

  /// true = fui EU que mandei (balão à direita, verde).
  /// false = foi a OUTRA pessoa (balão à esquerda, branco).
  final bool minha;

  /// Horário em texto simples, ex.: "09:41".
  final String hora;

  const Mensagem({
    required this.texto,
    required this.minha,
    required this.hora,
  });
}

/// Uma conversa da lista inicial (uma pessoa + as mensagens dela).
class Conversa {
  /// Nome do contato.
  final String nomeContato;

  /// Horário da última mensagem, ex.: "09:41" ou "Ontem".
  final String horaUltima;

  /// Quantas mensagens ainda não foram lidas (0 = nenhuma).
  final int naoLidas;

  /// As mensagens dessa conversa.
  final List<Mensagem> mensagens;

  const Conversa({
    required this.nomeContato,
    required this.horaUltima,
    required this.naoLidas,
    required this.mensagens,
  });

  /// Atalho: o texto da última mensagem da conversa
  /// (é o que aparece embaixo do nome, na lista inicial).
  String get ultimaMensagem =>
      mensagens.isEmpty ? '' : mensagens.last.texto;

  /// Atalho: as iniciais do nome, pra desenhar a bolinha
  /// do avatar (ex.: "Maria Silva" vira "MS").
  String get iniciais {
    final partes = nomeContato.trim().split(' ');
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }
}
