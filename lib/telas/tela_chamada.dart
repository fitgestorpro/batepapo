// ============================================================
// TELA: CHAMADA (voz e vídeo)
// ------------------------------------------------------------
// A mesma tela serve pros dois modos do app:
// - DEMONSTRAÇÃO: a chamada é SIMULADA (ninguém do outro
//   lado) — "Chamando…" por uns 2 segundos e o cronômetro
//   começa a rodar. Mas a CÂMERA é de verdade: na chamada
//   de vídeo, a prévia mostra a sua câmera de verdade; se
//   a permissão for negada, aparece o avatar no lugar.
// - ONLINE: a chamada é de verdade, via WebRTC, com a
//   sinalização pelo Firestore (lib/online/chamada.dart).
//   Quem recebe vê esta tela em modo "recebendo", com os
//   botões Atender e Recusar.
// ============================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../online/chamada.dart';
import '../tema.dart';

/// O tipo da chamada: só voz ou com vídeo.
enum TipoChamada { voz, video }

class TelaChamada extends StatefulWidget {
  final String nomeContato;
  final TipoChamada tipo;

  /// ONLINE: o serviço de sinalização. Sem ele (null), a
  /// tela roda no modo demonstração (chamada simulada).
  final ServicoChamada? servico;

  /// ONLINE, quem LIGA: o uid de quem vai receber.
  final String? outroUid;

  /// ONLINE, quem RECEBE: o id e os dados da chamada que
  /// chegou (vindos do documento no Firestore).
  final String? chamadaId;
  final Map<String, dynamic>? dadosChamada;

  const TelaChamada({
    super.key,
    required this.nomeContato,
    required this.tipo,
    this.servico,
    this.outroUid,
    this.chamadaId,
    this.dadosChamada,
  });

  /// É uma chamada RECEBIDA (ainda não atendida)?
  bool get recebendo => chamadaId != null;

  @override
  State<TelaChamada> createState() => _TelaChamadaState();
}

class _TelaChamadaState extends State<TelaChamada> {
  /// Em que ponto a chamada está:
  /// 'recebendo' | 'chamando' | 'conversando'.
  String _fase = 'chamando';

  int _segundos = 0;
  Timer? _cronometro;
  Timer? _simulacao;

  bool _mudo = false;
  bool _vivaVoz = false;
  bool _cameraLigada = true;
  bool _saindo = false;

  /// Prévia da MINHA câmera e imagem do OUTRO (só vídeo).
  final RTCVideoRenderer _renderLocal = RTCVideoRenderer();
  final RTCVideoRenderer _renderRemoto = RTCVideoRenderer();
  bool _renderPronto = false;
  Future<void>? _preparandoRenders;

  /// O fluxo da outra pessoa já chegou?
  bool _remotoChegou = false;

  /// DEMO: o meu fluxo local (microfone e câmera).
  MediaStream? _fluxoDemo;
  bool _temCamera = false;

  bool get _video => widget.tipo == TipoChamada.video;
  bool get _online => widget.servico != null;

  /// O meu fluxo local, venha do demo ou do serviço online.
  MediaStream? get _meuFluxo =>
      _online ? widget.servico!.fluxoLocal : _fluxoDemo;

  @override
  void initState() {
    super.initState();
    if (_video) {
      _preparandoRenders = _prepararRenders();
    }
    final servico = widget.servico;
    if (servico != null) {
      // Liga os avisos do serviço nesta tela.
      servico.aoReceberFluxoRemoto = (fluxo) {
        if (!mounted) return;
        _renderRemoto.srcObject = fluxo;
        setState(() => _remotoChegou = true);
      };
      servico.aoAtender = () {
        if (mounted) _comecarConversa();
      };
      servico.aoOutroEncerrar = () {
        if (mounted) _sair();
      };
    }
    if (widget.recebendo) {
      // Chamada RECEBIDA: espera a pessoa decidir. Se quem
      // ligou desistir, o serviço avisa e a tela fecha.
      _fase = 'recebendo';
      servico?.acompanharRecebida(widget.chamadaId!);
    } else if (_online) {
      _ligarOnline();
    } else {
      _comecarDemo();
    }
  }

  Future<void> _prepararRenders() async {
    try {
      await _renderLocal.initialize();
      await _renderRemoto.initialize();
      if (mounted) setState(() => _renderPronto = true);
    } catch (_) {
      // Sem suporte a vídeo neste aparelho: a tela segue
      // com os avatares.
    }
  }

  /// ONLINE, quem liga: dispara a chamada de verdade.
  Future<void> _ligarOnline() async {
    final servico = widget.servico!;
    try {
      if (_video) await _preparandoRenders;
      await servico.ligar(
        paraUid: widget.outroUid!,
        nomePara: widget.nomeContato,
        video: _video,
        renderLocal: _video ? _renderLocal : null,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível iniciar a chamada')));
      _sair();
    }
  }

  /// DEMO: abre o microfone (e a câmera, no vídeo) de
  /// verdade e simula a "conexão" depois de ~2 segundos.
  Future<void> _comecarDemo() async {
    try {
      final restricoes = <String, dynamic>{'audio': true};
      if (_video) {
        restricoes['video'] = {'facingMode': 'user'};
      }
      final fluxo =
          await navigator.mediaDevices.getUserMedia(restricoes);
      if (!mounted) {
        // A tela já fechou: libera a câmera na hora.
        for (final trilha in fluxo.getTracks()) {
          await trilha.stop();
        }
        await fluxo.dispose();
        return;
      }
      _fluxoDemo = fluxo;
      if (_video) {
        await _preparandoRenders;
        _renderLocal.srcObject = fluxo;
      }
      setState(() => _temCamera = fluxo.getVideoTracks().isNotEmpty);
    } catch (_) {
      // Sem permissão de câmera/microfone: a chamada
      // simulada segue com o avatar, sem travar.
    }
    _simulacao = Timer(const Duration(seconds: 2), () {
      if (mounted) _comecarConversa();
    });
  }

  /// A chamada "conectou": troca o estado e liga o
  /// cronômetro.
  void _comecarConversa() {
    if (_fase == 'conversando') return;
    setState(() => _fase = 'conversando');
    _cronometro?.cancel();
    _cronometro = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _segundos++);
    });
  }

  /// ONLINE, quem recebe: ATENDER a chamada.
  Future<void> _atender() async {
    final servico = widget.servico!;
    try {
      if (_video) await _preparandoRenders;
      await servico.atender(
        chamadaId: widget.chamadaId!,
        dados: widget.dadosChamada!,
        renderLocal: _video ? _renderLocal : null,
      );
      // O aoAtender do serviço já chamou _comecarConversa.
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível atender a chamada')));
      _sair();
    }
  }

  /// ONLINE, quem recebe: RECUSAR a chamada.
  Future<void> _recusar() async {
    await widget.servico?.recusar(widget.chamadaId!);
    _sair();
  }

  /// Para as trilhas locais e fecha a conexão (o serviço
  /// online também avisa o servidor, pra tela do outro
  /// lado fechar junto).
  Future<void> _limpar() async {
    _cronometro?.cancel();
    _simulacao?.cancel();
    final fluxo = _fluxoDemo;
    _fluxoDemo = null;
    if (fluxo != null) {
      try {
        for (final trilha in fluxo.getTracks()) {
          await trilha.stop();
        }
        await fluxo.dispose();
      } catch (_) {}
    }
    await widget.servico?.encerrar();
  }

  /// Botão ENCERRAR: limpa tudo e volta pra conversa.
  Future<void> _encerrar() async {
    await _limpar();
    _sair();
  }

  void _sair() {
    if (_saindo || !mounted) return;
    _saindo = true;
    Navigator.of(context).pop();
  }


  @override
  void dispose() {
    _cronometro?.cancel();
    _simulacao?.cancel();
    // Rede de segurança: se a tela fechar por outro
    // caminho (botão voltar, por exemplo), libera a
    // câmera e encerra a chamada do mesmo jeito.
    final fluxo = _fluxoDemo;
    if (fluxo != null) {
      for (final trilha in fluxo.getTracks()) {
        trilha.stop();
      }
      fluxo.dispose();
    }
    widget.servico?.encerrar();
    _renderLocal.srcObject = null;
    _renderRemoto.srcObject = null;
    _renderLocal.dispose();
    _renderRemoto.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------
  // Botões de controle (mudo, câmera, viva-voz...)
  // ----------------------------------------------------------

  void _alternarMudo() {
    setState(() => _mudo = !_mudo);
    final ligado = !_mudo;
    if (_online) {
      widget.servico!.definirMicrofone(ligado);
    } else {
      for (final trilha in _fluxoDemo?.getAudioTracks() ?? []) {
        trilha.enabled = ligado;
      }
    }
  }

  void _alternarCamera() {
    setState(() => _cameraLigada = !_cameraLigada);
    if (_online) {
      widget.servico!.definirCamera(_cameraLigada);
    } else {
      for (final trilha in _fluxoDemo?.getVideoTracks() ?? []) {
        trilha.enabled = _cameraLigada;
      }
    }
  }

  Future<void> _trocarCamera() async {
    final videos = _meuFluxo?.getVideoTracks() ?? [];
    if (videos.isEmpty) return;
    try {
      await Helper.switchCamera(videos.first);
    } catch (_) {
      // Aparelho com uma câmera só: nada a trocar.
    }
  }

  Future<void> _alternarVivaVoz() async {
    setState(() => _vivaVoz = !_vivaVoz);
    try {
      await Helper.setSpeakerphoneOn(_vivaVoz);
    } catch (_) {
      // Sem suporte no aparelho: segue como está.
    }
  }

  // ----------------------------------------------------------
  // Desenho da tela
  // ----------------------------------------------------------

  /// Iniciais do avatar ("Maria Silva" vira "MS").
  String get _iniciais {
    final partes = widget.nomeContato.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty || partes.first.isEmpty) return '?';
    String letra(String p) => String.fromCharCode(p.runes.first).toUpperCase();
    if (partes.length == 1) return letra(partes.first);
    return letra(partes.first) + letra(partes.last);
  }

  /// O textinho de estado: "Chamando…", o aviso de
  /// recebida ou o cronômetro da conversa (mm:ss).
  String get _textoEstado {
    switch (_fase) {
      case 'recebendo':
        return _video
            ? 'Chamada de vídeo recebida'
            : 'Chamada de voz recebida';
      case 'conversando':
        final m = (_segundos ~/ 60).toString().padLeft(2, '0');
        final s = (_segundos % 60).toString().padLeft(2, '0');
        return '$m:$s';
      default:
        return 'Chamando…';
    }
  }

  Widget _avatarGrande({double raio = 54}) {
    return CircleAvatar(
      radius: raio,
      backgroundColor: Cores.coral,
      child: Text(
        _iniciais,
        style: TextStyle(
          color: Colors.white,
          fontSize: raio * 0.62,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Tela de chamada é escura, como nos outros apps.
      backgroundColor: Cores.textoBarra,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _video ? _areaVideo() : _areaVoz()),
            _controles(),
          ],
        ),
      ),
    );
  }

  /// Voz: avatar grande, nome e estado, tudo no centro.
  Widget _areaVoz() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _avatarGrande(),
        const SizedBox(height: 20),
        Text(
          widget.nomeContato,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _textoEstado,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ],
    );
  }

  /// Vídeo: a imagem do OUTRO ocupa a área toda (no demo,
  /// fundo escuro com o avatar); a MINHA câmera fica na
  /// janelinha do canto.
  Widget _areaVideo() {
    return Stack(
      children: [
        Positioned.fill(
          child: _remotoChegou && _renderPronto
              ? RTCVideoView(
                  _renderRemoto,
                  objectFit:
                      RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                )
              : Container(
                  color: Colors.black26,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _avatarGrande(raio: 44),
                      const SizedBox(height: 14),
                      Text(
                        widget.nomeContato,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _textoEstado,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        // A janelinha com a MINHA câmera (ou o meu avatar,
        // se a câmera estiver desligada/sem permissão).
        Positioned(
          right: 14,
          top: 14,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 104,
              height: 148,
              child: _cameraLigada && _temCameraLocal && _renderPronto
                  ? RTCVideoView(
                      _renderLocal,
                      mirror: true,
                      objectFit:
                          RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    )
                  : Container(
                      color: Colors.black38,
                      child: Center(child: _avatarGrande(raio: 26)),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  /// A minha câmera está disponível? (demo: a captura
  /// local funcionou; online: o serviço já capturou).
  bool get _temCameraLocal {
    if (_fase == 'recebendo') return false;
    if (_online) return widget.servico!.fluxoLocal != null;
    return _temCamera;
  }

  /// A fileira de botões de baixo: muda conforme o tipo
  /// da chamada e o estado (recebendo = Atender/Recusar).
  Widget _controles() {
    if (_fase == 'recebendo') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _botaoRedondo(
              icone: Icons.call_end,
              tooltip: 'Recusar',
              cor: Colors.red,
              tamanho: 64,
              aoTocar: _recusar,
            ),
            _botaoRedondo(
              icone: _video ? Icons.videocam : Icons.call,
              tooltip: 'Atender',
              cor: const Color(0xFF2E7D32),
              tamanho: 64,
              aoTocar: _atender,
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_video)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                '${widget.nomeContato} • $_textoEstado',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (_video) ...[
                _botaoRedondo(
                  icone: Icons.switch_camera,
                  tooltip: 'Trocar câmera',
                  aoTocar: _trocarCamera,
                ),
                _botaoRedondo(
                  icone: _cameraLigada ? Icons.videocam : Icons.videocam_off,
                  tooltip: _cameraLigada
                      ? 'Desligar a câmera'
                      : 'Ligar a câmera',
                  ativo: !_cameraLigada,
                  aoTocar: _alternarCamera,
                ),
              ],
              _botaoRedondo(
                icone: _mudo ? Icons.mic_off : Icons.mic,
                tooltip: _mudo ? 'Ligar o microfone' : 'Silenciar',
                ativo: _mudo,
                aoTocar: _alternarMudo,
              ),
              if (!_video)
                _botaoRedondo(
                  icone: Icons.volume_up,
                  tooltip: _vivaVoz
                      ? 'Desligar o viva-voz'
                      : 'Ligar o viva-voz',
                  ativo: _vivaVoz,
                  aoTocar: _alternarVivaVoz,
                ),
              _botaoRedondo(
                icone: Icons.call_end,
                tooltip: 'Encerrar',
                cor: Colors.red,
                tamanho: 64,
                aoTocar: _encerrar,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Um botão redondo da chamada. "Ativo" (mudo ligado,
  /// câmera desligada, viva-voz ligado) fica BRANCO.
  Widget _botaoRedondo({
    required IconData icone,
    required String tooltip,
    required VoidCallback aoTocar,
    Color? cor,
    bool ativo = false,
    double tamanho = 56,
  }) {
    final fundo = cor ?? (ativo ? Colors.white : Colors.white24);
    final frente =
        cor != null ? Colors.white : (ativo ? Colors.black87 : Colors.white);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fundo,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: aoTocar,
          child: SizedBox(
            width: tamanho,
            height: tamanho,
            child: Icon(icone, color: frente, size: tamanho * 0.48),
          ),
        ),
      ),
    );
  }
}
