// ============================================================
// TELA: CHAT (a conversa aberta com uma pessoa)
// ------------------------------------------------------------
// Mostra os balões de mensagem e o campo de digitar.
// Balão à DIREITA (lilás) = mensagem minha.
// Balão à ESQUERDA (branco) = mensagem da outra pessoa.
// Dá pra anexar foto da galeria e marcar a conversa com
// etiqueta de pedido (Novo, Em preparo, Entregue).
// Tudo fica salvo no aparelho; o envio pra outra pessoa
// de verdade é a Etapa 2 (servidor).
// ============================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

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

  /// Anexa uma foto da galeria: copia o arquivo pra pasta
  /// do app (pra não sumir) e manda como mensagem.
  Future<void> _anexarFoto() async {
    final avisos = ScaffoldMessenger.of(context);
    try {
      final escolhida =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (escolhida == null) return; // Ele desistiu: nada muda.
      final pasta = await getApplicationDocumentsDirectory();
      final destino = File(
          '${pasta.path}/foto_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(escolhida.path).copy(destino.path);
      repositorio.enviarFoto(widget.nomeContato, destino.path);
      if (_rolagem.hasClients) _rolagem.jumpTo(0);
    } catch (_) {
      avisos.showSnackBar(
        const SnackBar(content: Text('Não deu pra anexar a foto')),
      );
    }
  }

  /// Abre a cartelinha pra escolher a etiqueta do pedido.
  void _escolherEtiqueta() {
    final atual = repositorio.porNome(widget.nomeContato).etiqueta;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Etiqueta do pedido',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            for (final opcao in <String?>[null, ...etiquetasPedido])
              ListTile(
                leading: Icon(
                  opcao == null ? Icons.label_off : Icons.label,
                  color: opcao == null ? Colors.grey : corEtiqueta(opcao),
                ),
                title: Text(opcao ?? 'Sem etiqueta'),
                trailing:
                    atual == opcao ? const Icon(Icons.check) : null,
                onTap: () {
                  repositorio.definirEtiqueta(widget.nomeContato, opcao);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior: avatar, nome, etiqueta e o botão
      // de etiqueta.
      appBar: AppBar(
        titleSpacing: 0,
        title: ListenableBuilder(
          listenable: repositorio,
          builder: (context, _) {
            final conversa = repositorio.porNome(widget.nomeContato);
            return Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Cores.coral,
                  child: Text(
                    conversa.iniciais,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.nomeContato,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (conversa.etiqueta != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: SeloEtiqueta(etiqueta: conversa.etiqueta!),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Etiqueta do pedido',
            icon: const Icon(Icons.label_outline),
            onPressed: _escolherEtiqueta,
          ),
        ],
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

          // Campo de digitar + botões.
          _campoDigitar(),
        ],
      ),
    );
  }

  /// Monta UM balão de mensagem (texto e/ou foto, com a
  /// horinha embaixo).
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
            if (mensagem.foto != null)
              Padding(
                padding: EdgeInsets.only(bottom: mensagem.texto.isEmpty ? 0 : 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(mensagem.foto!),
                    width: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(
                      width: 220,
                      height: 120,
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                ),
              ),
            if (mensagem.texto.isNotEmpty)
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

  /// A barrinha de baixo: anexar foto, campo de texto e o
  /// botão redondo de enviar.
  Widget _campoDigitar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Anexar foto',
              icon: const Icon(Icons.photo, color: Cores.indigo),
              onPressed: _anexarFoto,
            ),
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
