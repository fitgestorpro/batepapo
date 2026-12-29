# BatePapo — app de mensagens (projeto de aprendizado)

Um app de conversas estilo WhatsApp, construído **por fases**, com custo zero.
Este repositório guarda o código do app. O planejamento completo (análise do
WhatsApp, fases e tecnologia) está no arquivo **PROJETO.md**.

> Nome **provisório**: "BatePapo". Pra trocar depois, basta mudar uma linha no
> arquivo `lib/app_config.dart` — o nome fica guardado só lá.

---

## Marco Zero — onde estamos agora

O **Marco Zero** é a prova de que o caminho inteiro funciona:
**escrever o código → compilar na nuvem de graça → baixar o APK → instalar no celular.**

### O que já existe neste código

- A **estrutura completa** de um projeto Flutter (`pubspec.yaml`, `lib/`, `test/`).
- A **tela inicial**: barra superior verde-escura com o nome do app e a
  **lista de conversas** (4 conversas fictícias, com nome, última mensagem,
  horário e contador de mensagens não lidas).
- A **tela de chat**: ao tocar numa conversa, ela abre com os **balões de
  mensagem** (verde à direita = eu; branco à esquerda = a outra pessoa) e o
  **campo de digitar** — dá pra escrever e enviar, e a mensagem aparece na tela.
- O **fluxo de compilação automática** (`.github/workflows/build-apk.yml`):
  o GitHub compila o APK de graça na nuvem e deixa o arquivo pronto pra baixar.

### O que o Marco Zero prova

- Que o código está organizado do jeito que um projeto Flutter de verdade fica.
- Que dá pra transformar esse código num **app instalável sem ter computador**:
  quem compila é o GitHub Actions (grátis).
- Que as duas telas principais do app já têm a "cara" do produto final.

### O que ainda NÃO tem (e é de propósito)

- Nada de servidor ainda: as conversas são **dados de exemplo** dentro do
  próprio app. Login, mensagens de verdade entre dois celulares e o resto
  vêm na **Fase 1** (ver o PROJETO.md).

---

## Próximos passos (nesta ordem)

1. **Criar uma conta no GitHub** (github.com) — é grátis.
2. **Criar um repositório novo** chamado `batepapo` nessa conta.
3. **Subir os arquivos deste projeto** pro repositório (todos, incluindo a
   pasta escondida `.github` — é ela que liga a compilação automática).
4. No repositório, abrir a aba **Actions**: o fluxo "Compilar APK (Marco Zero)"
   roda sozinho a cada envio. Esperar ficar **verde** (deu certo).
5. Na página da execução, baixar o artefato **batepapo-apk** (é o arquivo
   `app-debug.apk`).
6. **Passar o APK pro celular e instalar** (o Android pode pedir pra permitir
   "instalar de fontes desconhecidas" — é normal pra app de teste fora da loja).
7. Abrir o **BatePapo** no celular, tocar nas conversas, mandar uma mensagem
   de teste. **Marco Zero cumprido.** 🎉
8. Depois disso: começar a **Fase 1** do PROJETO.md (ligar o Firebase e fazer
   o login + chat de verdade).

---

## Como o código está organizado

| Arquivo/pasta | O que é |
|---|---|
| `lib/main.dart` | A porta de entrada: liga o app e define as cores. |
| `lib/app_config.dart` | Configuração — o **nome do app** mora aqui. |
| `lib/modelos.dart` | As "fichas" dos dados: o que é uma Mensagem e uma Conversa. |
| `lib/dados_exemplo.dart` | As conversas fictícias (sai de cena na Fase 1). |
| `lib/telas/lista_conversas.dart` | A tela inicial com a lista de conversas. |
| `lib/telas/tela_chat.dart` | A tela da conversa aberta (balões + campo de digitar). |
| `.github/workflows/build-apk.yml` | A receita que manda o GitHub compilar o APK. |
| `PROJETO.md` | O planejamento completo do app. |

*Projeto de aprendizado — sem pressa, uma fase de cada vez.*
