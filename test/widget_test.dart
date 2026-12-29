// ============================================================
// TESTES AUTOMÁTICOS — conferem o básico do app, as
// correções já feitas e as melhorias pré-online
// (persistência, foto e etiquetas), pra nenhuma quebra
// voltar quieta. Antes de cada teste, o repositório volta
// ao estado inicial (um teste não suja o outro).
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:batepapo/main.dart';
import 'package:batepapo/modelos.dart';
import 'package:batepapo/repositorio.dart';

void main() {
  setUp(() {
    // Gaveta de salvamento falsa, só pros testes.
    SharedPreferences.setMockInitialValues({});
    repositorio.reiniciar();
  });

  testWidgets('O app abre e mostra o nome na barra', (tester) async {
    // Monta o app na tela de teste.
    await tester.pumpWidget(const BatePapoApp());

    // O nome do app tem que aparecer (barra superior).
    expect(find.text('BatePapo'), findsWidgets);

    // E pelo menos uma conversa de exemplo tem que estar lá.
    expect(find.text('Maria Silva'), findsOneWidget);
  });

  testWidgets('A mensagem enviada continua ao reabrir', (tester) async {
    Repositorio.atrasoEntrega = Duration.zero;
    Repositorio.atrasoLeitura = Duration.zero;
    await tester.pumpWidget(const BatePapoApp());
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'teste 123');
        await tester.pump();
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    expect(find.text('teste 123'), findsOneWidget);
    Repositorio.atrasoEntrega = const Duration(seconds: 2);
    Repositorio.atrasoLeitura = const Duration(seconds: 5);
  });

  testWidgets('O contador de não lidas zera ao abrir a conversa',
      (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    // A Maria Silva começa com 2 não lidas: o selo "2" aparece.
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    // Depois de abrir, o selo some.
    expect(find.text('2'), findsNothing);
  });

  testWidgets('A busca acha contato mesmo sem acento', (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    // "joao" sem acento tem que achar o "João Pedro".
    await tester.enterText(find.byType(TextField), 'joao');
    await tester.pumpAndSettle();
    expect(find.text('João Pedro'), findsOneWidget);
    expect(find.text('Maria Silva'), findsNothing);
  });

  testWidgets('Dá pra marcar a conversa com etiqueta de pedido',
      (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    // Abre a cartelinha de etiquetas e escolhe "Em preparo".
    await tester.tap(find.byIcon(Icons.label_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Em preparo'));
    await tester.pumpAndSettle();
    // O selo aparece no chat...
    expect(find.text('Em preparo'), findsWidgets);
    // ...e continua na lista, ao voltar.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Em preparo'), findsOneWidget);
  });

  test('Iniciais: nome vazio vira "?" e acento não quebra', () {
    Conversa conversa(String nome) => Conversa(
          nomeContato: nome,
          horaUltima: '',
          naoLidas: 0,
          mensagens: const [],
        );
    expect(conversa('').iniciais, '?');
    expect(conversa('   ').iniciais, '?');
    expect(conversa('Mãe').iniciais, 'M');
    expect(conversa('Maria Silva').iniciais, 'MS');
  });

  test('Foto enviada vira a última mensagem da lista', () {
    repositorio.enviarFoto('Maria Silva', '/dados/foto_teste.jpg');
    final maria = repositorio.porNome('Maria Silva');
    expect(maria.mensagens.last.foto, '/dados/foto_teste.jpg');
    expect(maria.ultimaMensagem, '📷 Foto');
  });

  test('A conversa sobrevive à ida e volta do salvamento', () {
    repositorio.definirEtiqueta('Mãe', 'Novo');
    repositorio.enviar('Mãe', 'oi, mãe!');
    final original = repositorio.porNome('Mãe');
    final copia = Conversa.deJson(original.paraJson());
    expect(copia.nomeContato, original.nomeContato);
    expect(copia.etiqueta, 'Novo');
    expect(copia.mensagens.length, original.mensagens.length);
    expect(copia.mensagens.last.texto, 'oi, mãe!');
  });

  test('O perfil sobrevive à ida e volta do salvamento', () {
    repositorio.atualizarPerfil(
        nome: 'William', recado: 'Loja aberta até às 18h');
    final copia = PerfilUsuario.deJson(repositorio.perfil.paraJson());
    expect(copia.nome, 'William');
    expect(copia.recado, 'Loja aberta até às 18h');
    expect(copia.inicial, 'W');
  });

  test('Áudio e vídeo viram a última mensagem da lista', () {
    repositorio.enviarAudio('Maria Silva', '/dados/voz.m4a');
    var maria = repositorio.porNome('Maria Silva');
    expect(maria.mensagens.last.audio, '/dados/voz.m4a');
    expect(maria.ultimaMensagem, '🎤 Áudio');
    repositorio.enviarVideo('Maria Silva', '/dados/clipe.mp4');
    maria = repositorio.porNome('Maria Silva');
    expect(maria.mensagens.last.video, '/dados/clipe.mp4');
    expect(maria.ultimaMensagem, '🎥 Vídeo');
    // E sobrevivem à ida e volta do salvamento.
    final copia = Conversa.deJson(maria.paraJson());
    expect(copia.mensagens.last.video, '/dados/clipe.mp4');
  });

  test('Status: postar entra na lista e o velho some', () {
    repositorio.publicarStatusTexto('Loja aberta hoje!');
    final meus = repositorio.statusVisiveis.where((s) => s.meu).toList();
    expect(meus.length, 1);
    expect(meus.first.texto, 'Loja aberta hoje!');
    expect(repositorio.meuStatus?.texto, 'Loja aberta hoje!');
    // Status com mais de 24 horas está expirado.
    final velho = StatusPost(
      autor: 'Antigo',
      texto: 'ontem',
      quando: DateTime.now().subtract(const Duration(hours: 25)),
    );
    expect(velho.expirado, isTrue);
  });

  testWidgets('A aba Status abre e mostra Meu status', (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    await tester.tap(find.byIcon(Icons.donut_large));
    await tester.pumpAndSettle();
    expect(find.text('Meu status'), findsOneWidget);
    expect(find.text('Atualizações recentes'), findsOneWidget);
    // Os status de exemplo dos contatos aparecem.
    expect(find.text('Maria Silva'), findsOneWidget);
  });

  test('Os tiques avançam: enviada, entregue, lida', () async {
    // Nos testes, a simulação de leitura é instantânea.
    Repositorio.atrasoEntrega = Duration.zero;
    Repositorio.atrasoLeitura = Duration.zero;
    repositorio.enviar('João Pedro', 'oi!');
    expect(
        repositorio.porNome('João Pedro').mensagens.last.status, 'enviada');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(repositorio.porNome('João Pedro').mensagens.last.status, 'lida');
    Repositorio.atrasoEntrega = const Duration(seconds: 2);
    Repositorio.atrasoLeitura = const Duration(seconds: 5);
  });

  testWidgets('O selinho azul aparece na conta verificada',
      (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    // A Maria Silva é a conta verificada do exemplo.
    expect(find.byTooltip('Conta verificada'), findsOneWidget);
  });

  testWidgets('Editar o perfil pela tela salva o nome', (tester) async {
    await tester.pumpWidget(const BatePapoApp());
    // Abre o editor de perfil pelo avatar da barra.
    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Meu perfil'), findsOneWidget);
    // Escreve o nome e salva.
    await tester.enterText(
        find.byType(TextField).first, 'William Gabriel');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    // De volta à lista: o perfil ficou salvo no repositório.
    expect(repositorio.perfil.nome, 'William Gabriel');
    // E ao reabrir o editor, o nome continua lá.
    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.pumpAndSettle();
    expect(find.text('William Gabriel'), findsOneWidget);
  });
}
