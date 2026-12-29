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

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import '../modelos.dart';
import '../repositorio.dart';
import '../tema.dart';
import 'tela_chamada.dart';

class TelaChat extends StatefulWidget {
  final String nomeContato;

  const TelaChat({super.key, required this.nomeContato});

  @override
  State<TelaChat> createState() => _TelaChatState();
}

class _TelaChatState extends State<TelaChat> {
  final TextEditingController _campoTexto = TextEditingController();
  final ScrollController _rolagem = ScrollController();

  /// Gravador de mensagem de voz.
  final AudioRecorder _gravador = AudioRecorder();
  bool _gravando = false;

  @override
  void dispose() {
    _campoTexto.dispose();
    _rolagem.dispose();
    _gravador.dispose();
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

  /// Anexa um VÍDEO da galeria: copia pra pasta do app
  /// e manda como mensagem.
  Future<void> _anexarVideo() async {
    final avisos = ScaffoldMessenger.of(context);
    try {
      final escolhido =
          await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (escolhido == null) return;
      final pasta = await getApplicationDocumentsDirectory();
      final extensao = escolhido.path.split('.').last;
      final destino = File(
          '${pasta.path}/video_${DateTime.now().millisecondsSinceEpoch}.$extensao');
      await File(escolhido.path).copy(destino.path);
      repositorio.enviarVideo(widget.nomeContato, destino.path);
      if (_rolagem.hasClients) _rolagem.jumpTo(0);
    } catch (_) {
      avisos.showSnackBar(
        const SnackBar(content: Text('Não deu pra anexar o vídeo')),
      );
    }
  }

  /// Menu do clipe: anexar FOTO ou VÍDEO.
  void _menuAnexar() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo, color: Cores.indigo),
              title: const Text('Foto da galeria'),
              onTap: () {
                Navigator.pop(context);
                _anexarFoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam, color: Cores.indigo),
              title: const Text('Vídeo da galeria'),
              onTap: () {
                Navigator.pop(context);
                _anexarVideo();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Microfone: toca pra começar a gravar a mensagem de
  /// voz; toca de novo pra parar e ENVIAR.
  Future<void> _alternarGravacao() async {
    final avisos = ScaffoldMessenger.of(context);
    try {
      if (_gravando) {
        final caminho = await _gravador.stop();
        setState(() => _gravando = false);
        if (caminho != null) {
          repositorio.enviarAudio(widget.nomeContato, caminho);
          if (_rolagem.hasClients) _rolagem.jumpTo(0);
        }
        return;
      }
      if (!await _gravador.hasPermission()) {
        avisos.showSnackBar(const SnackBar(
            content: Text('Sem permissão do microfone')));
        return;
      }
      final pasta = await getApplicationDocumentsDirectory();
      final caminho =
          '${pasta.path}/voz_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _gravador.start(const RecordConfig(), path: caminho);
      setState(() => _gravando = true);
    } catch (_) {
      setState(() => _gravando = false);
      avisos.showSnackBar(
        const SnackBar(content: Text('Não deu pra gravar o áudio')),
      );
    }
  }

  /// Abre a tela de CHAMADA (voz ou vídeo). No modo
  /// demonstração a chamada é simulada, mas a prévia da
  /// câmera é de verdade.
  void _abrirChamada(TipoChamada tipo) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TelaChamada(nomeContato: widget.nomeContato, tipo: tipo),
      ),
    );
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
      // Fundo branco no chat, estilo iPhone.
      backgroundColor: Colors.white,
      // Barra superior estilo iPhone: foto e nome da
      // pessoa no CENTRO da barra.
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: 78,
        title: ListenableBuilder(
          listenable: repositorio,
          builder: (context, _) {
            final conversa = repositorio.porNome(widget.nomeContato);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: Cores.coral,
                  child: Text(
                    conversa.iniciais,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        widget.nomeContato,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (conversa.verificado) ...[
                      const SizedBox(width: 4),
                      const SeloVerificado(tamanho: 13),
                    ],
                  ],
                ),
                if (conversa.etiqueta != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: SeloEtiqueta(etiqueta: conversa.etiqueta!),
                  ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Ligar',
            icon: const Icon(Icons.call),
            onPressed: () => _abrirChamada(TipoChamada.voz),
          ),
          IconButton(
            tooltip: 'Chamada de vídeo',
            icon: const Icon(Icons.videocam),
            onPressed: () => _abrirChamada(TipoChamada.video),
          ),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment:
            minha ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            decoration: BoxDecoration(
              // Estilo iPhone: o MEU balão é índigo com texto
              // branco; o do outro, cinza claro com texto
              // escuro. Bem redondos (raio 20).
              color: minha ? Cores.balaoMeu : Cores.balaoOutro,
              borderRadius: BorderRadius.circular(20),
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
            if (mensagem.video != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: BalaoVideo(caminho: mensagem.video!),
              ),
            if (mensagem.audio != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: BalaoAudio(caminho: mensagem.audio!),
              ),
            if (mensagem.texto.isNotEmpty)
              Text(
                mensagem.texto,
                style: TextStyle(
                  fontSize: 16,
                  color: minha ? Colors.white : Cores.textoBarra,
                ),
              ),
            const SizedBox(height: 2),
            // Só a horinha dentro do balão. O status
            // (Entregue/Lida) vai ESCRITO embaixo do
            // balão, estilo iPhone.
            Text(
              mensagem.hora,
              style: TextStyle(
                fontSize: 11,
                color: minha ? Colors.white70 : Colors.grey.shade600,
              ),
            ),
              ],
            ),
          ),
          // Nas MINHAS mensagens, o status escrito embaixo
          // do balão (enviada não mostra nada).
          if (minha)
            Padding(
              padding: const EdgeInsets.only(right: 4, bottom: 3),
              child: StatusMensagem(status: mensagem.status),
            ),
        ],
      ),
    );
  }

  /// A barrinha de baixo: anexar (foto/vídeo), campo de
  /// texto e o botão redondo — que é MICROFONE com o campo
  /// vazio (mensagem de voz) e ENVIAR com texto digitado.
  /// Gravando, a barra mostra o aviso de gravação.
  Widget _campoDigitar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: _gravando
            ? Row(
                children: [
                  const Icon(Icons.fiber_manual_record, color: Colors.red),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Gravando... toque no microfone pra enviar'),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.red,
                    child: IconButton(
                      tooltip: 'Parar e enviar o áudio',
                      icon: const Icon(Icons.mic,
                          color: Colors.white, size: 20),
                      onPressed: _alternarGravacao,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  IconButton(
                    tooltip: 'Anexar foto ou vídeo',
                    icon: Icon(Icons.attach_file, color: Colors.grey.shade600),
                    onPressed: _menuAnexar,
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
                        fillColor: Cores.fundo,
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
                  // O botão troca conforme o campo: com texto,
                  // enviar; sem texto, microfone.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _campoTexto,
                    builder: (context, valor, _) {
                      final temTexto = valor.text.trim().isNotEmpty;
                      return CircleAvatar(
                        backgroundColor: Cores.indigo,
                        child: IconButton(
                          tooltip: temTexto ? 'Enviar' : 'Gravar áudio',
                          icon: Icon(
                            temTexto ? Icons.send : Icons.mic,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed:
                              temTexto ? _enviar : _alternarGravacao,
                        ),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }
}

/// Balão de VÍDEO: player embutido com botão de tocar/
/// pausar. Se o arquivo sumiu, mostra o aviso no lugar.
class BalaoVideo extends StatefulWidget {
  final String caminho;

  const BalaoVideo({super.key, required this.caminho});

  @override
  State<BalaoVideo> createState() => _BalaoVideoState();
}

class _BalaoVideoState extends State<BalaoVideo> {
  VideoPlayerController? _controle;
  bool _pronto = false;
  bool _falhou = false;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    try {
      final c = VideoPlayerController.file(File(widget.caminho));
      _controle = c;
      await c.initialize();
      if (!mounted) return;
      setState(() => _pronto = true);
    } catch (_) {
      if (mounted) setState(() => _falhou = true);
    }
  }

  @override
  void dispose() {
    _controle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_falhou) {
      return const SizedBox(
        width: 220,
        height: 120,
        child: Icon(Icons.broken_image, color: Colors.grey),
      );
    }
    if (!_pronto || _controle == null) {
      return const SizedBox(
        width: 220,
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final c = _controle!;
    return SizedBox(
      width: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio == 0
                  ? 16 / 9
                  : c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
          ),
          IconButton(
            iconSize: 52,
            icon: Icon(
              c.value.isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_fill,
              color: Colors.white70,
            ),
            onPressed: () => setState(() {
              c.value.isPlaying ? c.pause() : c.play();
            }),
          ),
        ],
      ),
    );
  }
}

/// Balão de ÁUDIO (mensagem de voz): botão de tocar/
/// pausar e o nome "Mensagem de voz".
class BalaoAudio extends StatefulWidget {
  final String caminho;

  const BalaoAudio({super.key, required this.caminho});

  @override
  State<BalaoAudio> createState() => _BalaoAudioState();
}

class _BalaoAudioState extends State<BalaoAudio> {
  final AudioPlayer _tocador = AudioPlayer();
  bool _tocando = false;

  @override
  void initState() {
    super.initState();
    _tocador.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _tocando = false);
    });
  }

  @override
  void dispose() {
    _tocador.dispose();
    super.dispose();
  }

  Future<void> _alternar() async {
    if (_tocando) {
      await _tocador.pause();
      setState(() => _tocando = false);
      return;
    }
    await _tocador.play(DeviceFileSource(widget.caminho));
    setState(() => _tocando = true);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: Row(
        children: [
          IconButton(
            tooltip: _tocando ? 'Pausar' : 'Ouvir',
            icon: Icon(
              _tocando ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
            onPressed: _alternar,
          ),
          const Expanded(
            child: Text(
              'Mensagem de voz',
              style: TextStyle(color: Colors.white),
            ),
          ),
          const Icon(Icons.mic, size: 18, color: Colors.white70),
        ],
      ),
    );
  }
}
