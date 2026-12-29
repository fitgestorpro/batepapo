// ============================================================
// main.dart — a PORTA DE ENTRADA do app.
// ------------------------------------------------------------
// Todo app Flutter começa pela função main().
// Ela liga o app e mostra a primeira tela
// (a lista de conversas).
// ============================================================

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_config.dart';
import 'firebase_config.dart';
import 'notificacoes.dart';
import 'online/entrada.dart';
import 'repositorio.dart';
import 'telas/lista_conversas.dart';
import 'telas/tela_ajustes.dart';
import 'telas/tela_bloqueio.dart';
import 'telas/tela_status.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (firebaseOpcoes.projectId.isNotEmpty) {
    await Firebase.initializeApp(options: firebaseOpcoes);
  }
  // Traz de volta as conversas salvas no aparelho
  // (persistência local do modo demonstração).
  await repositorio.carregar();
  // Sincroniza a chave de avisos com o ajuste salvo:
  // se a pessoa desligou as notificações na aba
  // Ajustes, o serviço já nasce desligado.
  Notificacoes.ativas = repositorio.notificacoesAtivas;
  // Prepara as notificações (canal do Android +
  // permissão). NÃO espera terminar nem pode travar
  // a abertura: se falhar, o app abre sem apitar.
  Notificacoes.inicializar().catchError((_) {});
  // runApp = "coloque este app na tela do celular".
  runApp(const BatePapoApp());
}

/// O app inteiro (a "casca" que segura todas as telas).
class BatePapoApp extends StatefulWidget {
  const BatePapoApp({super.key});

  @override
  State<BatePapoApp> createState() => _BatePapoAppState();
}

class _BatePapoAppState extends State<BatePapoApp> {
  /// O bloqueio por PIN é decidido UMA vez, na
  /// abertura: se estava ligado, o app nasce na tela
  /// de bloqueio. Criar o PIN no meio do uso só trava
  /// a PRÓXIMA abertura (não no meio da conversa).
  late final bool _exigirPin = repositorio.pinAtivo;

  @override
  Widget build(BuildContext context) {
    // Escuta os ajustes visuais (tema escuro, tamanho
    // da fonte): mudou, reconstrói a casca na hora.
    return ValueListenableBuilder<int>(
      valueListenable: versaoVisual,
      builder: (context, _, __) {
        final casa = firebaseOpcoes.projectId.isEmpty
            ? const TelaInicial()
            : const Entrada();
        return MaterialApp(
          // O nome vem do arquivo de configuração (lugar único!).
          title: AppConfig.nomeApp,

          // Não mostrar a faixinha vermelha "DEBUG" no canto.
          debugShowCheckedModeBanner: false,

          // O tema é montado na hora (enxerga o escuro).
          theme: temaApp(),

          // TAMANHO DA FONTE (Ajustes > Aparência):
          // escala todas as letras do app de uma vez.
          builder: (context, filho) {
            final escala = switch (repositorio.tamanhoFonte) {
              'pequena' => 0.9,
              'grande' => 1.15,
              _ => 1.0,
            };
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(escala)),
              child: filho ?? const SizedBox.shrink(),
            );
          },

          // Primeira tela ao abrir o app (com o portão
          // do PIN, se ele estiver ligado):
          home: _exigirPin ? TelaBloqueio(filho: casa) : casa,
        );
      },
    );
  }
}

/// A casca do modo demonstração: barra de baixo com
/// CONVERSAS, STATUS e AJUSTES (igual ao WhatsApp). O
/// modo online ganha a mesma casca quando o status
/// online entrar (etapa de mídia/Storage); por lá, os
/// Ajustes abrem pelo Meu Perfil.
class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  int _aba = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _aba == 0
          ? const ListaConversas()
          : _aba == 1
              ? const TelaStatus()
              : const TelaAjustes(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _aba,
        onTap: (i) => setState(() => _aba = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Conversas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.donut_large),
            label: 'Status',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
