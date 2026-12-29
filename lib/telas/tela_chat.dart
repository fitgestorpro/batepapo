// ============================================================
// TELA: CHAT (a conversa aberta com uma pessoa)
// ------------------------------------------------------------
// Mostra os balões de mensagem e o campo de digitar.
// Balão à DIREITA (lilás) = mensagem minha.
// Balão à ESQUERDA (branco) = mensagem da outra pessoa.
// Por enquanto, enviar mensagem só coloca ela na tela
// (ainda não vai pra nenhum servidor — isso é a Fase 1).
// ============================================================

import 'package:flutter/material.dart';

import '../modelos.dart';
import '../repositorio.dart';
import '../tema.dart';

class TelaChat extends StatefulWidget {
  final String nomeContato;

  const TelaChat({super.key, required this.nomeContato});

  @override
  State<TelaChat> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  final TextEditingController _campoTexto = TextEditingController();
  final ScrollController _rolagem = ScrollController();

  @override
  void dispose() {
    _campoTexto.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  void _enviar() {
    final texto = _campoTexto.text.trim();
    if (texto.isEmpty) return;
    repositorio.enviar(widget.nomeContato, texto);
    _campoTexto.clear();
    // A lista é invertida: a posição 0 é a mensagem mais nova.
    if (_rolagem.hasClients) _rolagem.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior com o nome do contato.
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Cores.coral,
              child: Text(
                repositorio.porNome(widget.nomeContato).iniciais,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.nomeContato,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: repositorio,
              builder: (context, _) {
                final mensagens =
                    repositorio.porNome(widget.nomeContato).mensagens;
                if (mensagens.isEmpty) {
                  return const Center(
                    child: Text(
                      'Nenhuma mensagem ainda.\nEnvie a primeira!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _rolagem,
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: mensagens.length,
                  itemBuilder: (context, i) =>
                      _balao(mensagens[mensagens.length - 1 - i]),
                );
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
          // Lilás pras minhas, branco pras do outro.
          color: minha ? Cores.balaoMeu : Colors.white,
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
                // Texto longo quebra em várias linhas (até 5),
                // em vez de rolar pro lado.
                minLines: 1,
                maxLines: 5,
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
              backgroundColor: Cores.indigo,
              child: IconButton(
                tooltip: 'Enviar',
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
