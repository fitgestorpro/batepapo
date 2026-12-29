// ============================================================
// TELA: CHAT (a conversa aberta com uma pessoa)
// ------------------------------------------------------------
// Mostra os balões de mensagem e o campo de digitar.
// Balão à DIREITA (verde claro) = mensagem minha.
// Balão à ESQUERDA (branco) = mensagem da outra pessoa.
// Por enquanto, enviar mensagem só coloca ela na tela
// (ainda não vai pra nenhum servidor — isso é a Fase 1).
// ============================================================

import 'package:flutter/material.dart';

import '../modelos.dart';

class TelaChat extends StatefulWidget {
  /// A conversa que foi tocada na lista.
  final Conversa conversa;

  const TelaChat({super.key, required this.conversa});

  @override
  State<TelaChat> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  // Cópia das mensagens que a gente pode ir aumentando
  // conforme o usuário envia mensagens novas.
  late final List<Mensagem> _mensagens =
      List<Mensagem>.from(widget.conversa.mensagens);

  // Controla o texto do campo de digitar.
  final TextEditingController _campoTexto = TextEditingController();

  @override
  void dispose() {
    _campoTexto.dispose();
    super.dispose();
  }

  /// Envia a mensagem digitada: ela entra na lista
  /// e aparece na tela como um balão à direita.
  void _enviar() {
    final texto = _campoTexto.text.trim();
    if (texto.isEmpty) return; // Nada digitado? Não envia.

    setState(() {
      _mensagens.add(
        Mensagem(texto: texto, minha: true, hora: 'agora'),
      );
    });
    _campoTexto.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Fundo clarinho, estilo papel de parede de chat.
      backgroundColor: const Color(0xFFECE5DD),

      // Barra superior com o nome do contato.
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF25D366),
              child: Text(
                widget.conversa.iniciais,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(widget.conversa.nomeContato),
          ],
        ),
      ),

      body: Column(
        children: [
          // Área das mensagens (ocupa a tela toda menos o campo).
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _mensagens.length,
              itemBuilder: (context, indice) {
                return _balao(_mensagens[indice]);
              },
            ),
          ),

          // Campo de digitar + botão de enviar.
          _campoDigitar(),
        ],
      ),
    );
  }

  /// Monta UM balão de mensagem.
  Widget _balao(Mensagem mensagem) {
    final minha = mensagem.minha;
    return Align(
      // Minha mensagem gruda na direita; a do outro, na esquerda.
      alignment: minha ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          // Verde claro pra minhas, branco pras do outro.
          color: minha ? const Color(0xFFDCF8C6) : Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              mensagem.texto,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 2),
            Text(
              mensagem.hora,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  /// A barrinha de baixo: campo de texto + botão redondo de enviar.
  Widget _campoDigitar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _campoTexto,
                decoration: InputDecoration(
                  hintText: 'Mensagem',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                // Apertar "enter" no teclado também envia.
                onSubmitted: (_) => _enviar(),
              ),
            ),
            const SizedBox(width: 6),
            CircleAvatar(
              backgroundColor: const Color(0xFF075E54),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                onPressed: _enviar,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
