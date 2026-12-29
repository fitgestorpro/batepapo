// ============================================================
// DADOS DE EXEMPLO (fictícios)
// ------------------------------------------------------------
// Estas conversas NÃO são reais: são textos inventados só
// pra gente ver o app funcionando no Marco Zero.
// Quando o servidor (Firebase) entrar na Fase 1,
// este arquivo sai de cena e os dados de verdade
// virão da nuvem.
// ============================================================

import 'modelos.dart';

/// A lista de conversas que aparece na tela inicial.
const List<Conversa> conversasExemplo = [
  Conversa(
    nomeContato: 'Maria Silva',
    horaUltima: '09:41',
    naoLidas: 2,
    // A Maria é a lojinha de bolos: conta VERIFICADA no
    // exemplo (o selinho azul aparece ao lado do nome).
    verificado: true,
    mensagens: [
      Mensagem(
        texto: 'Oi! Tudo bem?',
        minha: false,
        hora: '09:30',
      ),
      Mensagem(
        texto: 'Tudo bem, e você?',
        minha: true,
        hora: '09:35',
        status: 'lida',
      ),
      Mensagem(
        texto: 'Você viu que o app novo já está funcionando?',
        minha: false,
        hora: '09:40',
      ),
      Mensagem(
        texto: 'Testa aí e me conta o que achou!',
        minha: false,
        hora: '09:41',
      ),
    ],
  ),
  Conversa(
    nomeContato: 'João Pedro',
    horaUltima: '08:15',
    naoLidas: 0,
    mensagens: [
      Mensagem(
        texto: 'Cara, o BatePapo ficou show!',
        minha: false,
        hora: '08:10',
      ),
      Mensagem(
        texto: 'Valeu! Ainda é só o começo.',
        minha: true,
        hora: '08:15',
      ),
    ],
  ),
  Conversa(
    nomeContato: 'Mãe',
    horaUltima: 'Ontem',
    naoLidas: 1,
    mensagens: [
      Mensagem(
        texto: 'Filho, não esquece do almoço de domingo!',
        minha: false,
        hora: 'Ontem',
      ),
    ],
  ),
  Conversa(
    nomeContato: 'Grupo da Família',
    horaUltima: 'Ontem',
    naoLidas: 0,
    mensagens: [
      Mensagem(
        texto: 'Bom dia, família!',
        minha: false,
        hora: 'Ontem',
      ),
      Mensagem(
        texto: 'Bom dia!',
        minha: true,
        hora: 'Ontem',
      ),
    ],
  ),
];
