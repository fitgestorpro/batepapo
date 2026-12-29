import 'package:flutter/foundation.dart';

import 'dados_exemplo.dart';
import 'modelos.dart';

/// Guarda as conversas enquanto o app está aberto.
/// Na Fase 1, é aqui que o servidor vai se conectar.
class Repositorio extends ChangeNotifier {
  final List<Conversa> _conversas = List.of(conversasExemplo);

  List<Conversa> get conversas => List.unmodifiable(_conversas);

  Conversa porNome(String nome) =>
      _conversas.firstWhere((c) => c.nomeContato == nome);

  void marcarComoLida(String nome) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    if (_conversas[i].naoLidas == 0) return;
    _conversas[i] = _conversas[i].copiar(naoLidas: 0);
    notifyListeners();
  }

  /// Guarda a mensagem e leva a conversa para o topo.
  void enviar(String nome, String texto) {
    final i = _conversas.indexWhere((c) => c.nomeContato == nome);
    final agora = DateTime.now();
    final hora = '${agora.hour.toString().padLeft(2, '0')}:'
        '${agora.minute.toString().padLeft(2, '0')}';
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
  }
}

final repositorio = Repositorio();
