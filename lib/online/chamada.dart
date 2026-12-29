// ============================================================
// CHAMADAS ONLINE (voz e vídeo) — a "central telefônica"
// ------------------------------------------------------------
// Como funciona, em linguagem simples:
// - O ÁUDIO e o VÍDEO vão DIRETO de um aparelho pro outro
//   (WebRTC) — não passam pelo servidor.
// - O Firestore é só a "sinalização": é onde um aparelho
//   AVISA o outro que quer ligar, onde ficam a OFERTA e a
//   RESPOSTA da conexão e os CANDIDATOS ICE (os caminhos
//   de rede possíveis entre os dois aparelhos).
// - O servidor STUN público do Google ajuda os aparelhos
//   a se encontrarem na internet. Em redes difíceis pode
//   ser preciso um servidor TURN (etapa futura).
//
// Documento da chamada (coleção chamadas/{id}):
//   de, para, nomeDe, nomePara, tipo ('voz' | 'video'),
//   oferta, resposta, estado ('chamando' | 'atendida' |
//   'encerrada') e criadaEm (hora do servidor).
// Candidatos ICE: subcoleções candidatosDe (de quem liga)
// e candidatosPara (de quem recebe).
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class ServicoChamada {
  ServicoChamada({required this.meuUid, required this.meuNome});

  final String meuUid;
  final String meuNome;

  RTCPeerConnection? _conexao;
  MediaStream? _fluxoLocal;
  String? _chamadaId;
  bool _remotoAplicado = false;
  bool _encerrado = false;
  final List<StreamSubscription<dynamic>> _assinaturas = [];

  /// Avisos pra TELA da chamada (ela se inscreve ao abrir).
  /// Chegou o áudio/vídeo da outra pessoa:
  void Function(MediaStream fluxo)? aoReceberFluxoRemoto;

  /// A chamada foi atendida (vale pros dois lados):
  void Function()? aoAtender;

  /// A outra pessoa encerrou (ou recusou/cancelou):
  void Function()? aoOutroEncerrar;

  /// O meu próprio fluxo (pra tela mostrar a prévia e
  /// pros botões de mudo/câmera mexerem nas trilhas).
  MediaStream? get fluxoLocal => _fluxoLocal;

  /// STUN público do Google: ajuda os aparelhos a se
  /// acharem na internet (não carrega áudio nem vídeo).
  static const _configuracao = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
    ],
  };

  DocumentReference<Map<String, dynamic>> _doc(String id) =>
      FirebaseFirestore.instance.collection('chamadas').doc(id);

  /// Liga/desliga as trilhas locais (mudo e câmera).
  void definirMicrofone(bool ligado) {
    for (final trilha in _fluxoLocal?.getAudioTracks() ?? []) {
      trilha.enabled = ligado;
    }
  }

  void definirCamera(bool ligada) {
    for (final trilha in _fluxoLocal?.getVideoTracks() ?? []) {
      trilha.enabled = ligada;
    }
  }

  /// Troca entre a câmera da frente e a de trás.
  Future<void> trocarCamera() async {
    final videos = _fluxoLocal?.getVideoTracks() ?? [];
    if (videos.isEmpty) return;
    try {
      await Helper.switchCamera(videos.first);
    } catch (_) {
      // Aparelho com uma câmera só: nada a trocar.
    }
  }

  /// Viva-voz ligado/desligado.
  Future<void> definirVivaVoz(bool ligado) async {
    try {
      await Helper.setSpeakerphoneOn(ligado);
    } catch (_) {
      // Sem suporte no aparelho: segue no fone mesmo.
    }
  }

  /// Captura o microfone (e a câmera, se for vídeo).
  Future<MediaStream> _capturar(bool video) {
    final restricoes = <String, dynamic>{'audio': true};
    if (video) {
      restricoes['video'] = {'facingMode': 'user'};
    }
    return navigator.mediaDevices.getUserMedia(restricoes);
  }

  /// Cria a conexão WebRTC, liga os fios dos candidatos
  /// ICE e das trilhas, e joga o meu fluxo nela.
  Future<void> _prepararConexao({
    required bool video,
    required RTCVideoRenderer? renderLocal,
    required CollectionReference<Map<String, dynamic>>
        minhaColecaoCandidatos,
  }) async {
    _fluxoLocal = await _capturar(video);
    if (renderLocal != null) {
      renderLocal.srcObject = _fluxoLocal;
    }
    final conexao = await createPeerConnection(_configuracao);
    _conexao = conexao;
    conexao.onIceCandidate = (candidato) {
      () async {
        try {
          await minhaColecaoCandidatos.add(candidato.toMap());
        } catch (_) {
          // Candidato perdido no caminho: a conexão tenta
          // com os outros, não vale travar a chamada.
        }
      }();
    };
    conexao.onTrack = (evento) {
      if (evento.streams.isNotEmpty) {
        aoReceberFluxoRemoto?.call(evento.streams.first);
      }
    };
    for (final trilha in _fluxoLocal!.getTracks()) {
      await conexao.addTrack(trilha, _fluxoLocal!);
    }
  }

  /// Escuta os candidatos ICE que o OUTRO lado publicou.
  void _escutarCandidatos(
      CollectionReference<Map<String, dynamic>> colecao) {
    final sub = colecao.snapshots().listen((snap) {
      for (final mudanca in snap.docChanges) {
        if (mudanca.type != DocumentChangeType.added) continue;
        final dados = mudanca.doc.data();
        if (dados == null) continue;
        () async {
          try {
            await _conexao?.addCandidate(RTCIceCandidate(
              dados['candidate'] as String?,
              dados['sdpMid'] as String?,
              (dados['sdpMLineIndex'] as num?)?.toInt(),
            ));
          } catch (_) {
            // Candidato que chegou cedo demais ou inválido:
            // ignora e segue com os próximos.
          }
        }();
      }
    });
    _assinaturas.add(sub);
  }


  /// QUEM LIGA: captura a mídia, cria a OFERTA, grava o
  /// documento da chamada e fica escutando a resposta.
  /// Devolve o id da chamada criada.
  Future<String> ligar({
    required String paraUid,
    required String nomePara,
    required bool video,
    required RTCVideoRenderer? renderLocal,
  }) async {
    final ref = FirebaseFirestore.instance.collection('chamadas').doc();
    _chamadaId = ref.id;
    await _prepararConexao(
      video: video,
      renderLocal: renderLocal,
      minhaColecaoCandidatos: ref.collection('candidatosDe'),
    );
    final oferta = await _conexao!.createOffer();
    await _conexao!.setLocalDescription(oferta);
    await ref.set({
      'de': meuUid,
      'para': paraUid,
      'nomeDe': meuNome,
      'nomePara': nomePara,
      'tipo': video ? 'video' : 'voz',
      'oferta': {'sdp': oferta.sdp, 'type': oferta.type},
      'estado': 'chamando',
      'criadaEm': FieldValue.serverTimestamp(),
    });
    // Escuta o documento: a RESPOSTA do outro lado e o
    // estado (atendida / encerrada).
    final sub = ref.snapshots().listen((snap) {
      final dados = snap.data();
      if (dados == null) return;
      final resposta = dados['resposta'] as Map<String, dynamic>?;
      if (resposta != null && !_remotoAplicado) {
        _remotoAplicado = true;
        () async {
          try {
            await _conexao?.setRemoteDescription(RTCSessionDescription(
              resposta['sdp'] as String?,
              resposta['type'] as String?,
            ));
          } catch (_) {
            // Resposta inválida: a chamada não conecta,
            // mas nada trava — o usuário pode encerrar.
          }
        }();
      }
      if (dados['estado'] == 'atendida') {
        aoAtender?.call();
      }
      if (dados['estado'] == 'encerrada') {
        aoOutroEncerrar?.call();
      }
    });
    _assinaturas.add(sub);
    _escutarCandidatos(ref.collection('candidatosPara'));
    return ref.id;
  }

  /// QUEM RECEBE: fica de olho no documento da chamada que
  /// chegou — se quem ligou desistir antes de atender, a
  /// tela fecha sozinha. A mesma escuta continua valendo
  /// depois de atender (pra saber se o outro encerrou).
  void acompanharRecebida(String chamadaId) {
    _chamadaId = chamadaId;
    final sub = _doc(chamadaId).snapshots().listen((snap) {
      if (snap.data()?['estado'] == 'encerrada') {
        aoOutroEncerrar?.call();
      }
    });
    _assinaturas.add(sub);
  }

  /// QUEM RECEBE e ATENDE: captura a mídia, aplica a
  /// OFERTA de quem ligou, cria a RESPOSTA e grava.
  Future<void> atender({
    required String chamadaId,
    required Map<String, dynamic> dados,
    required RTCVideoRenderer? renderLocal,
  }) async {
    _chamadaId = chamadaId;
    final ref = _doc(chamadaId);
    await _prepararConexao(
      video: dados['tipo'] == 'video',
      renderLocal: renderLocal,
      minhaColecaoCandidatos: ref.collection('candidatosPara'),
    );
    final oferta = dados['oferta'] as Map<String, dynamic>?;
    if (oferta == null) {
      throw StateError('Chamada sem oferta');
    }
    await _conexao!.setRemoteDescription(RTCSessionDescription(
      oferta['sdp'] as String?,
      oferta['type'] as String?,
    ));
    _remotoAplicado = true;
    final resposta = await _conexao!.createAnswer();
    await _conexao!.setLocalDescription(resposta);
    await ref.update({
      'resposta': {'sdp': resposta.sdp, 'type': resposta.type},
      'estado': 'atendida',
    });
    _escutarCandidatos(ref.collection('candidatosDe'));
    aoAtender?.call();
  }

  /// QUEM RECEBE e RECUSA: só marca a chamada encerrada.
  Future<void> recusar(String chamadaId) async {
    try {
      await _doc(chamadaId).update({'estado': 'encerrada'});
    } catch (_) {
      // A chamada já sumiu/encerrou: nada a fazer.
    }
  }

  /// ENCERRA tudo: para as trilhas, fecha a conexão,
  /// cancela as escutas e marca a chamada como encerrada
  /// no servidor (pra tela do outro lado fechar também).
  Future<void> encerrar() async {
    if (_encerrado) return;
    _encerrado = true;
    // Cancela as escutas ANTES de escrever 'encerrada',
    // pra não disparar o próprio aviso de encerramento.
    for (final sub in _assinaturas) {
      await sub.cancel();
    }
    _assinaturas.clear();
    try {
      for (final trilha in _fluxoLocal?.getTracks() ?? []) {
        await trilha.stop();
      }
      await _fluxoLocal?.dispose();
    } catch (_) {}
    _fluxoLocal = null;
    try {
      await _conexao?.close();
    } catch (_) {}
    _conexao = null;
    final id = _chamadaId;
    if (id != null) {
      try {
        await _doc(id).update({'estado': 'encerrada'});
      } catch (_) {
        // Sem rede ou documento já apagado: a limpeza
        // local já foi feita, que é o essencial.
      }
    }
  }
}
