// ============================================================
// TESTE BÁSICO — confere se o app abre e mostra o nome
// na tela inicial. É um teste automático simples, só pra
// garantir que o básico não quebrou.
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:batepapo/main.dart';

void main() {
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
}
