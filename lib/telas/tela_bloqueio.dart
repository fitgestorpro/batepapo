// ============================================================
// TELA: BLOQUEIO POR PIN (Ajustes > Privacidade)
// ------------------------------------------------------------
// Quando a pessoa liga o bloqueio nos Ajustes, o app
// abre NESTA tela a cada abertura: só entra quem
// digitar o PIN de 4 dígitos criado por ela.
// É uma trava LOCAL de conveniência (esconde o app
// de quem pega o celular destravado) — o PIN fica
// guardado com um hash simples no repositório.
// Desbloqueou uma vez, vale pra sessão inteira:
// fechar esta tela não é possível sem o PIN.
// ============================================================

import 'package:flutter/material.dart';

import '../app_config.dart';
import '../repositorio.dart';
import '../tema.dart';

class TelaBloqueio extends StatefulWidget {
  /// A tela de verdade do app, mostrada depois do PIN.
  final Widget filho;

  const TelaBloqueio({super.key, required this.filho});

  @override
  State<TelaBloqueio> createState() => _TelaBloqueioState();
}

class _TelaBloqueioState extends State<TelaBloqueio> {
  String _digitado = '';
  bool _erro = false;
  bool _desbloqueado = false;

  void _tecla(String tecla) {
    if (tecla.isEmpty) return; // Espaço vazio do teclado.
    if (tecla == 'apagar') {
      if (_digitado.isEmpty) return;
      setState(() {
        _digitado = _digitado.substring(0, _digitado.length - 1);
        _erro = false;
      });
      return;
    }
    if (_digitado.length >= 4) return;
    final novo = _digitado + tecla;
    if (novo.length < 4) {
      setState(() {
        _digitado = novo;
        _erro = false;
      });
      return;
    }
    // Completou os 4 dígitos: confere na hora.
    if (repositorio.pinConfere(novo)) {
      setState(() => _desbloqueado = true);
    } else {
      setState(() {
        _digitado = '';
        _erro = true;
      });
    }
  }

  /// Uma bolinha do indicador: cheia = dígito digitado.
  Widget _bolinha(int indice) {
    final cheia = indice < _digitado.length;
    return Container(
      width: 16,
      height: 16,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cheia ? Cores.indigo : Colors.transparent,
        border: Border.all(
          color: _erro ? Colors.red : Cores.indigo,
          width: 2,
        ),
      ),
    );
  }

  /// Um botão do tecladinho numérico.
  Widget _botao(String rotulo, {bool iconeApagar = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: () => _tecla(iconeApagar ? 'apagar' : rotulo),
      child: Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        child: iconeApagar
            ? Icon(Icons.backspace_outlined, color: Cores.textoBarra)
            : Text(
                rotulo,
                style: TextStyle(
                  fontSize: 26,
                  color: Cores.textoBarra,
                  fontWeight: FontWeight.w500,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_desbloqueado) return widget.filho;
    return Scaffold(
      backgroundColor: Cores.fundo,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 56, color: Cores.indigo),
            const SizedBox(height: 16),
            Text(
              AppConfig.nomeApp,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Cores.textoBarra,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _erro ? 'PIN incorreto. Tente de novo.' : 'Digite seu PIN',
              style: TextStyle(
                color: _erro ? Colors.red : Colors.grey,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, _bolinha),
            ),
            const SizedBox(height: 32),
            for (final linha in const [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
            ])
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final n in linha) _botao(n),
                ],
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _botao(''),
                _botao('0'),
                _botao('', iconeApagar: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
