// ============================================================
// notificacoes.dart — o SERVIÇO DE NOTIFICAÇÕES do app.
// ------------------------------------------------------------
// Cuida de duas coisas:
// 1) Preparar o terreno no Android: criar o canal
//    "Mensagens" (importância alta) e pedir a permissão
//    de notificação (obrigatória no Android 13+).
// 2) Mostrar uma notificação na hora (título + texto).
//
// REGRA DE OURO deste arquivo: NADA aqui pode travar o
// app. Tudo roda dentro de try/catch silencioso — se o
// aparelho não tiver o serviço, se for um teste
// automático (sem celular de verdade) ou se qualquer
// chamada de plataforma falhar, o app abre e funciona
// do mesmo jeito, só fica sem apitar.
// ============================================================

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// O "sino" do app: prepara e mostra notificações locais.
class Notificacoes {
  Notificacoes._();

  /// O plugin que conversa com o sistema de notificações.
  static final _plugin = FlutterLocalNotificationsPlugin();

  /// Chave geral dos avisos, ligada/desligada na aba
  /// Ajustes. Quem sincroniza esta flag com o ajuste
  /// salvo no aparelho (repositorio.notificacoesAtivas)
  /// é a abertura do app (main) e a própria aba Ajustes
  /// quando a pessoa mexe na chave — assim este arquivo
  /// não precisa importar o repositório (sem import
  /// circular). Desligada, mostrar() não apita nada.
  static bool ativas = true;

  /// Mostrar a PRÉVIA (o texto da mensagem) no aviso?
  /// Também é ajuste da aba Ajustes, sincronizado do
  /// mesmo jeito (repositorio.mostrarPrevia).
  /// Desligada, o aviso mostra só "Nova mensagem" —
  /// ninguém lê o conteúdo pela tela bloqueada.
  static bool mostrarPrevia = true;

  /// Número de série das notificações mostradas (cada
  /// uma precisa de um número próprio pra não cobrir a
  /// anterior sem querer).
  static int _proximoId = 0;

  /// Dados do canal do Android. O canal é como uma
  /// "gaveta" de notificações: a gaveta das mensagens
  /// toca e aparece na tela (importância alta).
  static const _canal = AndroidNotificationChannel(
    'mensagens',
    'Mensagens',
    description: 'Avisos de mensagens novas do BatePapo.',
    importance: Importance.high,
  );

  /// Prepara as notificações. Chamar uma vez, na
  /// abertura do app. Nunca lança erro pra fora.
  static Future<void> inicializar() async {
    try {
      // Ícone que aparece na notificação: o próprio
      // ícone do app.
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: android),
      );

      // Parte específica do Android: criar o canal e
      // pedir a permissão (Android 13+ exige a pessoa
      // aceitar; nas versões antigas, já vem liberado).
      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(_canal);
        await androidPlugin.requestNotificationsPermission();
      }
    } catch (_) {
      // Silêncio de propósito: sem notificação, o app
      // continua funcionando normalmente.
    }
  }

  /// Mostra uma notificação agora, com [titulo] em
  /// destaque e [corpo] como texto. Nunca trava o app.
  /// Se a pessoa desligou os avisos na aba Ajustes,
  /// não mostra nada.
  static Future<void> mostrar(String titulo, String corpo) async {
    if (!ativas) return;
    // Sem prévia: o corpo vira o texto genérico.
    final texto = mostrarPrevia ? corpo : 'Nova mensagem';
    try {
      const detalhes = NotificationDetails(
        android: AndroidNotificationDetails(
          'mensagens',
          'Mensagens',
          channelDescription: 'Avisos de mensagens novas do BatePapo.',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.show(_proximoId++, titulo, texto, detalhes);
    } catch (_) {
      // Idem: falhou, segue o jogo.
    }
  }
}
