// ============================================================
// MODELOS — as "fichas" que descrevem os dados do app.
// ------------------------------------------------------------
// Pense num modelo como um formulário em branco:
// ele define QUAIS informações cada coisa tem.
// Os dados nascem de exemplo e são salvos no próprio
// celular (persistência local); na Etapa 2 eles passam
// a vir também do servidor (Firebase).
// ============================================================

/// Uma mensagem dentro de uma conversa.
class Mensagem {
  /// O texto da mensagem (vazio quando é só foto).
  final String texto;

  /// true = fui EU que mandei (balão à direita, lilás).
  /// false = foi a OUTRA pessoa (balão à esquerda, branco).
  final bool minha;

  /// Horário em texto simples, ex.: "09:41".
  final String hora;

  /// Caminho da foto no aparelho (null = mensagem sem foto).
  final String? foto;

  const Mensagem({
    required this.texto,
    required this.minha,
    required this.hora,
    this.foto,
  });

  /// Vira um mapa simples, pra salvar no aparelho (JSON).
  Map<String, dynamic> paraJson() => {
        'texto': texto,
        'minha': minha,
        'hora': hora,
        'foto': foto,
      };

  /// Recria a mensagem a partir do mapa salvo.
  factory Mensagem.deJson(Map<String, dynamic> json) => Mensagem(
        texto: json['texto'] as String? ?? '',
        minha: json['minha'] as bool? ?? false,
        hora: json['hora'] as String? ?? '',
        foto: json['foto'] as String?,
      );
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

  /// Etapa do pedido (ferramenta do lojista):
  /// null = sem etiqueta; senão "Novo", "Em preparo"
  /// ou "Entregue".
  final String? etiqueta;

  const Conversa({
    required this.nomeContato,
    required this.horaUltima,
    required this.naoLidas,
    required this.mensagens,
    this.etiqueta,
  });

  /// Atalho: o que aparece embaixo do nome, na lista inicial.
  /// Foto sem texto aparece como "📷 Foto".
  String get ultimaMensagem {
    if (mensagens.isEmpty) return '';
    final ultima = mensagens.last;
    if (ultima.foto != null && ultima.texto.isEmpty) return '📷 Foto';
    return ultima.texto;
  }

  /// Marcador interno do copiar(): significa "não mexer".
  static const _naoMexer = Object();

  /// Cria uma cópia mudando só o que for informado.
  /// (A etiqueta usa o marcador porque null também é um
  /// valor válido: tirar a etiqueta.)
  Conversa copiar({
    String? horaUltima,
    int? naoLidas,
    List<Mensagem>? mensagens,
    Object? etiqueta = _naoMexer,
  }) =>
      Conversa(
        nomeContato: nomeContato,
        horaUltima: horaUltima ?? this.horaUltima,
        naoLidas: naoLidas ?? this.naoLidas,
        mensagens: mensagens ?? this.mensagens,
        etiqueta: etiqueta == _naoMexer
            ? this.etiqueta
            : etiqueta as String?,
      );

  /// Vira um mapa simples, pra salvar no aparelho (JSON).
  Map<String, dynamic> paraJson() => {
        'nomeContato': nomeContato,
        'horaUltima': horaUltima,
        'naoLidas': naoLidas,
        'etiqueta': etiqueta,
        'mensagens': mensagens.map((m) => m.paraJson()).toList(),
      };

  /// Recria a conversa a partir do mapa salvo.
  factory Conversa.deJson(Map<String, dynamic> json) => Conversa(
        nomeContato: json['nomeContato'] as String? ?? '',
        horaUltima: json['horaUltima'] as String? ?? '',
        naoLidas: json['naoLidas'] as int? ?? 0,
        etiqueta: json['etiqueta'] as String?,
        mensagens: (json['mensagens'] as List<dynamic>? ?? [])
            .map((m) => Mensagem.deJson(m as Map<String, dynamic>))
            .toList(),
      );

  /// Iniciais do avatar ("Maria Silva" vira "MS").
  String get iniciais {
    final partes = nomeContato.trim().split(RegExp(r'\s+'));
    if (partes.first.isEmpty) return '?';
    String letra(String p) => String.fromCharCode(p.runes.first).toUpperCase();
    if (partes.length == 1) return letra(partes.first);
    return letra(partes.first) + letra(partes.last);
  }
}

/// O perfil de quem está usando o app (a pessoa dona do
/// celular): nome, recado e foto. Salvo no próprio aparelho.
class PerfilUsuario {
  /// Nome da pessoa (vazio = ainda não preencheu).
  final String nome;

  /// Recado curto (o "status" que aparece embaixo do nome).
  final String recado;

  /// Caminho da foto no aparelho (null = sem foto).
  final String? foto;

  const PerfilUsuario({
    this.nome = '',
    this.recado = 'Olá! Estou usando o BatePapo.',
    this.foto,
  });

  /// Primeira letra do nome, pro avatar (ou "?" sem nome).
  String get inicial {
    final t = nome.trim();
    if (t.isEmpty) return '?';
    return String.fromCharCode(t.runes.first).toUpperCase();
  }

  /// Vira um mapa simples, pra salvar no aparelho (JSON).
  Map<String, dynamic> paraJson() => {
        'nome': nome,
        'recado': recado,
        'foto': foto,
      };

  /// Recria o perfil a partir do mapa salvo.
  factory PerfilUsuario.deJson(Map<String, dynamic> json) => PerfilUsuario(
        nome: json['nome'] as String? ?? '',
        recado: json['recado'] as String? ?? '',
        foto: json['foto'] as String?,
      );
}
