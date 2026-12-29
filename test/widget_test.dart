// ============================================================
// TESTES AUTOMÁTICOS — conferem o básico do app e as
// correções já feitas, pra nenhuma quebra voltar quieta.
// Antes de cada teste, o repositório volta ao estado
// inicial (um teste não suja o outro).
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:batepapo/main.dart';
import 'package:batepapo/modelos.dart';
import 'package:batepapo/repositorio.dart';

void main() {
  setUp(() {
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
    await tester.pumpWidget(const BatePapoApp());
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'teste 123');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maria Silva'));
    await tester.pumpAndSettle();
    expect(find.text('teste 123'), findsOneWidget);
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
}
