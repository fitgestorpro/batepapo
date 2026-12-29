// ============================================================
// TESTE BÁSICO — confere se o app abre e mostra o nome
// na tela inicial. É um teste automático simples, só pra
// garantir que o básico não quebrou.
// ============================================================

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
}
