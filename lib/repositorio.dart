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
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) async {
              await prefs.remove(_chave);
              await prefs.remove(_chavePerfil);
            })
        .catchError((_) => false);
  }
}

final repositorio = Repositorio();
