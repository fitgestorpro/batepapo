import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dados_exemplo.dart';
import 'modelos.dart';

/// Guarda as conversas e SALVA tudo no próprio celular
/// (persistência local): fechar e abrir o app não apaga
/// mais nada. Na Etapa 2, o servidor entra junto aqui.
class Repositorio extends ChangeNotifier {
  final List<Conversa> _conversas = List.of(conversasExemplo);

  /// A "gaveta" onde as conversas ficam salvas no aparelho.
  static const _chave = 'conversas_v1';

  /// O perfil de quem usa o app NESTE aparelho (nome,
  /// recado e foto), também salvo localmente.
  PerfilUsuario _perfil = const PerfilUsuario();
  static const _chavePerfil = 'perfil_v1';

  PerfilUsuario get perfil => _perfil;

  List<Conversa> get conversas => List.unmodifiable(_conversas);

  /// Os status (meus e dos contatos), salvos no aparelho.
  List<StatusPost> _status = _statusExemplo();
  static const _chaveStatus = 'status_v1';

  /// Status de exemplo dos contatos, com horários de
  /// verdade (relativos a agora) pra tela não nascer vazia.
  static List<StatusPost> _statusExemplo() {
    final agora = DateTime.now();
    return [
      StatusPost(
        autor: 'Maria Silva',
        texto: 'Promoção de hoje: bolo de cenoura saindo do forno! 🍰',
        quando: agora.subtract(const Duration(hours: 2)),
      ),
      StatusPost(
        autor: 'João Pedro',
        texto: 'Treino feito 💪',
        quando: agora.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  /// Os status que ainda valem (menos de 24 h): os meus
  /// primeiro, depois os dos contatos, do mais novo pro
  /// mais velho.
  List<StatusPost> get statusVisiveis {
    final validos = _status.where((s) => !s.expirado).toList();
    validos.sort((a, b) {
      if (a.meu != b.meu) return a.meu ? -1 : 1;
      return b.quando.compareTo(a.quando);
    });
    return List.unmodifiable(validos);
  }

  /// Meu status mais recente (ou null, se não postei).
  StatusPost? get meuStatus {
    for (final s in statusVisiveis) {
      if (s.meu) return s;
    }
    return null;
  }

  void _salvarStatus() {
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(
              _chaveStatus,
              jsonEncode(_status.map((s) => s.paraJson()).toList()),
            ))
        .catchError((_) => false);
  }

  /// Posta um status de TEXTO meu (some em 24 horas).
  void publicarStatusTexto(String texto) {
    _status.add(StatusPost(
      autor: _perfil.nome.isEmpty ? 'Você' : _perfil.nome,
      texto: texto,
      quando: DateTime.now(),
      meu: true,
    ));
    notifyListeners();
    _salvarStatus();
  }

  /// Posta um status de FOTO meu (some em 24 horas).
  void publicarStatusFoto(String caminhoFoto) {
    _status.add(StatusPost(
      autor: _perfil.nome.isEmpty ? 'Você' : _perfil.nome,
      texto: '',
      foto: caminhoFoto,
      quando: DateTime.now(),
      meu: true,
    ));
    notifyListeners();
    _salvarStatus();
  }

  /// Carrega as conversas salvas (chamado na abertura do
  /// app). Se não houver nada salvo — ou algo der errado —
  /// ficam os dados de exemplo, sem travar.
  Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final perfilSalvo = prefs.getString(_chavePerfil);
      if (perfilSalvo != null) {
        _perfil = PerfilUsuario.deJson(
            jsonDecode(perfilSalvo) as Map<String, dynamic>);
      }
      final statusSalvo = prefs.getString(_chaveStatus);
      if (statusSalvo != null) {
        _status = (jsonDecode(statusSalvo) as List<dynamic>)
            .map((s) => StatusPost.deJson(s as Map<String, dynamic>))
            .toList();
      }
      final salvo = prefs.getString(_chave);
      if (salvo == null) {
        notifyListeners();
        return;
      }
      final lista = (jsonDecode(salvo) as List<dynamic>)
          .map((c) => Conversa.deJson(c as Map<String, dynamic>))
          .toList();
      if (lista.isEmpty) {
        notifyListeners();
        return;
      }
      _conversas
        ..clear()
        ..addAll(lista);
      notifyListeners();
    } catch (_) {
      // Sem salvamento legível: segue com os exemplos.
    }
  }

  /// Atualiza o perfil local (nome, recado e foto) e salva.
  void atualizarPerfil({String? nome, String? recado, String? foto}) {
    _perfil = PerfilUsuario(
      nome: nome ?? _perfil.nome,
      recado: recado ?? _perfil.recado,
      foto: foto ?? _perfil.foto,
    );
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(
              _chavePerfil,
              jsonEncode(_perfil.paraJson()),
            ))
        .catchError((_) => false);
  }

  /// Salva o estado atual no aparelho. É "chama e esquece":
  /// se o salvamento falhar, o app continua funcionando
  /// (só não guarda desta vez).
  void _salvar() {
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(
              _chave,
              jsonEncode(_conversas.map((c) => c.paraJson()).toList()),
            ))
        .catchError((_) => false);
  }

  /// Busca uma conversa pelo nome do contato.
  /// Se não achar (nome trocado/removido), devolve uma
  /// conversa vazia em vez de travar o app.
  Conversa porNome(String nome) => _conversas.firstWhere(
        (c) => c.nomeContato == nome,
        orElse: () => Conversa(
          nomeContato: nome,
          horaUltima: '',
          naoLidas: 0,
          mensagens: const [],
        ),
      );

  void marcarComoLida(String nome) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return; // Nome não existe: não faz nada (sem travar).
    if (_conversas[i].naoLidas == 0) return;
    _conversas[i] = _conversas[i].copiar(naoLidas: 0);
    notifyListeners();
    _salvar();
  }

  String _horaAgora() {
    final agora = DateTime.now();
    return '${agora.hour.toString().padLeft(2, '0')}:'
        '${agora.minute.toString().padLeft(2, '0')}';
  }

  /// Atrasos da SIMULAÇÃO de leitura do modo demonstração
  /// (no online, quem marca é a pessoa de verdade, pelo
  /// servidor). Viram campos pra os testes encurtarem.
  static Duration atrasoEntrega = const Duration(seconds: 2);
  static Duration atrasoLeitura = const Duration(seconds: 5);

  /// No modo demonstração não tem outra pessoa: o app
  /// SIMULA que a mensagem foi entregue e depois lida,
  /// pra os tiques azuis aparecerem. (Simulação só do
  /// demo — no online é leitura de verdade.)
  void _simularLeitura(String nome) {
    Future.delayed(atrasoEntrega, () => _avancarStatus(nome, 'entregue'));
    Future.delayed(atrasoLeitura, () => _avancarStatus(nome, 'lida'));
  }

  /// Avança o status de TODAS as minhas mensagens da
  /// conversa que ainda estão atrás da etapa informada.
  void _avancarStatus(String nome, String etapa) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return;
    const ordem = {'enviada': 0, 'entregue': 1, 'lida': 2};
    final alvo = ordem[etapa] ?? 0;
    var mudou = false;
    final novas = _conversas[i].mensagens.map((m) {
      if (m.minha && (ordem[m.status] ?? 0) < alvo) {
        mudou = true;
        return m.comStatus(etapa);
      }
      return m;
    }).toList();
    if (!mudou) return;
    _conversas[i] = _conversas[i].copiar(mensagens: novas);
    notifyListeners();
    _salvar();
  }

  /// Guarda a mensagem e leva a conversa para o topo.
  void enviar(String nome, String texto) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return; // Nome não existe: não faz nada (sem travar).
    final hora = _horaAgora();
    final antiga = _conversas.removeAt(i);
    _conversas.insert(
      0,
      antiga.copiar(
        horaUltima: hora,
        mensagens: [
          ...antiga.mensagens,
          Mensagem(texto: texto, minha: true, hora: hora),
        ],
      ),
    );
    notifyListeners();
    _salvar();
    _simularLeitura(nome);
  }

  /// Envia uma foto (o caminho dela já copiado pro aparelho)
  /// e leva a conversa para o topo.
  void enviarFoto(String nome, String caminhoFoto) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return; // Nome não existe: não faz nada (sem travar).
    final hora = _horaAgora();
    final antiga = _conversas.removeAt(i);
    _conversas.insert(
      0,
      antiga.copiar(
        horaUltima: hora,
        mensagens: [
          ...antiga.mensagens,
          Mensagem(texto: '', minha: true, hora: hora, foto: caminhoFoto),
        ],
      ),
    );
    notifyListeners();
    _salvar();
    _simularLeitura(nome);
  }

  /// Envia um VÍDEO (caminho já copiado pro aparelho) e
  /// leva a conversa para o topo.
  void enviarVideo(String nome, String caminhoVideo) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return;
    final hora = _horaAgora();
    final antiga = _conversas.removeAt(i);
    _conversas.insert(
      0,
      antiga.copiar(
        horaUltima: hora,
        mensagens: [
          ...antiga.mensagens,
          Mensagem(texto: '', minha: true, hora: hora, video: caminhoVideo),
        ],
      ),
    );
    notifyListeners();
    _salvar();
    _simularLeitura(nome);
  }

  /// Envia um ÁUDIO (mensagem de voz gravada) e leva a
  /// conversa para o topo.
  void enviarAudio(String nome, String caminhoAudio) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return;
    final hora = _horaAgora();
    final antiga = _conversas.removeAt(i);
    _conversas.insert(
      0,
      antiga.copiar(
        horaUltima: hora,
        mensagens: [
          ...antiga.mensagens,
          Mensagem(texto: '', minha: true, hora: hora, audio: caminhoAudio),
        ],
      ),
    );
    notifyListeners();
    _salvar();
    _simularLeitura(nome);
  }

  /// Define (ou tira, com null) a etiqueta de pedido da
  /// conversa: "Novo", "Em preparo" ou "Entregue".
  void definirEtiqueta(String nome, String? etiqueta) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (i < 0) return; // Nome não existe: não faz nada (sem travar).
    _conversas[i] = _conversas[i].copiar(etiqueta: etiqueta);
    notifyListeners();
    _salvar();
  }

  /// Volta as conversas ao estado inicial (dados de exemplo)
  /// e apaga o que estava salvo. Usado pelos testes
  /// automáticos, pra um teste não sujar o outro.
  void reiniciar() {
    _conversas
      ..clear()
      ..addAll(conversasExemplo);
    _perfil = const PerfilUsuario();
    _status = _statusExemplo();
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) async {
              await prefs.remove(_chave);
              await prefs.remove(_chavePerfil);
              await prefs.remove(_chaveStatus);
            })
        .catchError((_) => false);
  }
}

final repositorio = Repositorio();
