# Projeto: App de Mensagens estilo WhatsApp

**Análise completa + especificação do projeto**
Documento de planejamento — linguagem simples, pra quem está aprendendo código do zero.

> **A ideia em uma frase:** construir, por fases, um aplicativo de conversas parecido com o WhatsApp — primeiro o básico funcionando de verdade, depois os recursos avançados. É um projeto de **aprendizado e portfólio**: serve pra aprender programação de verdade e mostrar habilidade, não pra competir com o WhatsApp.

---

## 1. ANÁLISE DO WHATSAPP — como ele é estruturado

O WhatsApp parece um app só, mas por dentro ele é um conjunto de **módulos** (pedaços independentes, cada um cuidando de uma função). Entender os módulos é o primeiro passo pra construir qualquer app parecido: a gente constrói um módulo por vez.

Pra cada módulo: **o que faz** e **quão difícil é de construir** (fácil / médio / difícil).

### 1.1 Cadastro por número de telefone com código SMS
- **O que faz:** a pessoa digita o número do celular, recebe um código por SMS e digita esse código no app pra provar que o número é dela. É a "porta de entrada" do WhatsApp.
- **Dificuldade: médio.** Enviar SMS de verdade custa dinheiro (cada SMS é pago a uma empresa de telefonia). Na versão de aprendizado, dá pra trocar por cadastro com **e-mail e senha** ou por código enviado no próprio e-mail — grátis e com o mesmo aprendizado.

### 1.2 Lista de conversas
- **O que faz:** a tela inicial do app. Mostra todas as conversas da pessoa, com foto e nome do contato, a última mensagem, o horário e um contador de mensagens não lidas. A conversa com mensagem mais recente sobe pro topo.
- **Dificuldade: fácil.** É basicamente uma lista organizada por data, puxando os dados do banco de dados.

### 1.3 Chat 1 a 1 em tempo real
- **O que faz:** a conversa entre duas pessoas. Você manda a mensagem e ela aparece **na hora** no celular da outra pessoa, sem precisar atualizar a tela. "Tempo real" significa isso: instantâneo, como uma conversa ao vivo.
- **Dificuldade: médio.** É o coração do app. Precisa de uma tecnologia de **tempo real** (o servidor "empurra" a mensagem nova pro outro celular assim que ela chega, em vez de o celular ficar perguntando "chegou algo?"). Firebase e Supabase já trazem isso pronto no plano grátis.

### 1.4 Grupos
- **O que faz:** conversa com várias pessoas ao mesmo tempo (família, amigos, trabalho), com nome, foto e administradores.
- **Dificuldade: médio.** É o chat 1 a 1 multiplicado: a mesma mensagem precisa ser entregue pra todos os membros. A estrutura de dados muda (uma conversa passa a ter vários participantes), mas a lógica é parecida.

### 1.5 Envio de foto, vídeo, áudio e documento
- **O que faz:** anexar arquivos na conversa. A foto aparece direto no chat; vídeo toca dentro do app; documento baixa ao tocar.
- **Dificuldade: médio.** O arquivo não vai "dentro" da mensagem: ele é enviado pra um **armazenamento de arquivos** (uma espécie de HD na nuvem) e a mensagem carrega só o link dele. Foto é o mais simples; vídeo exige cuidado com tamanho e formato.

### 1.6 Mensagem de voz (áudio gravado)
- **O que faz:** segurar o botão do microfone, gravar e soltar pra enviar. Do outro lado, aparece o player com a barrinha de reprodução.
- **Dificuldade: médio.** Gravar áudio no celular é tranquilo; o trabalho maior é o visual do player (botão de play, barrinha andando, velocidade 1x/1,5x/2x).

### 1.7 Status (24h)
- **O que faz:** foto ou vídeo curto que some depois de 24 horas, igual aos Stories do Instagram. Os contatos veem numa aba separada.
- **Dificuldade: médio.** Tecnicamente é um envio de foto/vídeo com "data de validade": o sistema apaga (ou esconde) depois de 24h e mostra quem visualizou.

### 1.8 Chamadas de voz
- **O que faz:** ligar pra outra pessoa pelo app, usando a internet em vez da rede da operadora.
- **Dificuldade: difícil.** Voz ao vivo é outra tecnologia (chama **WebRTC** — um conjunto de ferramentas que conecta dois celulares diretamente pra transmitir som em tempo real, com o mínimo de atraso). Não é só "gravar e enviar": é transmissão contínua, e qualquer atraso estraga a conversa.

### 1.9 Chamadas de vídeo
- **O que faz:** igual à chamada de voz, mas transmitindo a câmera dos dois lados ao mesmo tempo.
- **Dificuldade: difícil (a parte mais pesada do app).** É a chamada de voz + vídeo em tempo real, com muito mais dados trafegando. Por isso fica pra última fase.

### 1.10 Confirmações de leitura (os "checks")
- **O que faz:** os risquinhos ao lado da mensagem: **✓** = enviada (chegou no servidor); **✓✓** = entregue (chegou no celular da outra pessoa); **✓✓ azul** = lida (a pessoa abriu a conversa).
- **Dificuldade: fácil.** Cada mensagem guarda um "estado" (enviada / entregue / lida) que muda conforme o outro celular avisa o servidor. É um dos módulos mais simples e um dos mais satisfatórios de ver funcionando.

### 1.11 "Digitando..."
- **O que faz:** avisa que a outra pessoa está escrevendo naquele momento.
- **Dificuldade: fácil.** É um sinal temporário ("estou digitando: sim/não") trocado em tempo real enquanto a pessoa digita. Some sozinho depois de alguns segundos.

### 1.12 Criptografia de ponta a ponta
- **O que faz:** embaralha as mensagens de um jeito que **só quem enviou e quem recebeu consegue ler** — nem o próprio WhatsApp consegue. "Ponta a ponta" = de um celular até o outro, sem ninguém no meio conseguir decifrar.
- **Dificuldade: difícil.** É um dos temas mais avançados da programação (usa um sistema de "chaves" matemáticas, uma pública e uma privada, por usuário). Na prática: nas primeiras fases, a conexão já é protegida (HTTPS, que embaralha o caminho entre o celular e o servidor). A criptografia de ponta a ponta de verdade fica pra fase final, como estudo avançado.

### 1.13 Backup (cópia de segurança)
- **O que faz:** guarda uma cópia das conversas (no Google Drive ou iCloud) pra pessoa recuperar tudo se trocar ou perder o celular.
- **Dificuldade: médio.** Envolve juntar as mensagens e arquivos num pacote, enviar pra nuvem e saber restaurar depois. No nosso projeto, como as mensagens já ficam salvas no servidor, a "recuperação" vem quase de graça: é só entrar na conta no celular novo.

### 1.14 WhatsApp Business (versão pra empresas)
- **O que faz:** tudo o que o WhatsApp normal faz, mais ferramentas de venda: **catálogo** (vitrine de produtos/serviços com preço, dentro do perfil), **etiquetas** (organizar conversas por cor e etapa: novo contato, orçamento enviado, em produção, entregue...), **respostas rápidas** (textos prontos chamados por atalhos, tipo digitar /precos e sair a tabela de preços) e mensagem automática de saudação/ausência.
- **Dificuldade: médio.** São recursos de organização, não de tecnologia nova: catálogo é uma lista de produtos no banco de dados; etiqueta é uma "tag" colada na conversa; resposta rápida é um texto salvo chamado por um atalho. É um módulo interessante pra **depois** do chat funcionar — e conversa direto com o trabalho de freelance, porque é a ferramenta de atender cliente.

### Resumo da análise

| Módulo | Dificuldade |
|---|---|
| Lista de conversas | Fácil |
| Confirmações ✓✓ (entregue/lido) | Fácil |
| "Digitando..." | Fácil |
| Cadastro (e-mail) | Fácil–Médio |
| Chat 1 a 1 em tempo real | Médio |
| Grupos | Médio |
| Foto / vídeo / documento | Médio |
| Mensagem de voz | Médio |
| Status 24h | Médio |
| Backup | Médio |
| Recursos Business (catálogo, etiquetas, respostas rápidas) | Médio |
| Cadastro por SMS | Médio (e custa dinheiro) |
| Chamada de voz | Difícil |
| Chamada de vídeo | Difícil |
| Criptografia de ponta a ponta | Difícil |

**A lição da análise:** a maior parte do WhatsApp é dificuldade **fácil a média**. O que torna ele gigante não é um módulo impossível — é a quantidade de módulos bem feitos + milhões de usuários ao mesmo tempo. Pra aprender, a gente constrói módulo por módulo, na ordem certa.

---

## 2. O QUE O NOSSO PROJETO PRECISA TER — por fases

Regra do projeto: **uma fase de cada vez, e cada fase termina com algo funcionando de verdade** no celular. Nada de tentar fazer tudo junto.

### FASE 1 — MVP (o mínimo que funciona)

**MVP** = *Minimum Viable Product*, em português: **a menor versão do produto que já funciona e já serve pra usar**. No nosso caso, um app de conversas simples, mas real:

- [ ] **Cadastro e login** com e-mail e senha (grátis; SMS fica pra depois, se um dia fizer sentido)
- [ ] **Perfil** com nome e foto
- [ ] **Lista de contatos** (quem mais usa o app)
- [ ] **Lista de conversas** (última mensagem, horário, não lidas)
- [ ] **Chat 1 a 1 em tempo real** (mensagem chega na hora no outro celular)
- [ ] **Envio de foto** na conversa
- [ ] **✓✓ de entregue e lido** (os checks funcionando)
- [ ] **Notificações** (o celular avisa quando chega mensagem com o app fechado)

**Quando a Fase 1 termina:** duas pessoas com o app instalado conversam de verdade, mandam foto e veem o ✓✓ azul. Isso já é um app de mensagens.

### FASE 2 — O app fica completo

- [ ] **Grupos** (conversa com várias pessoas, nome e foto do grupo)
- [ ] **Mensagem de áudio** (gravar, enviar e ouvir com player)
- [ ] **Status 24h** (foto/vídeo que some em 24h, com lista de quem viu)
- [ ] **"Digitando..."**
- [ ] **Busca de conversas e mensagens** (procurar por nome ou palavra)

### FASE 3 — Chamada de voz

- [ ] **Chamada de voz** entre dois usuários (tecnologia WebRTC)

> Esta é a primeira parte **difícil** de verdade. Só entra aqui com a Fase 2 redonda.

### FASE 4 — Vídeo e segurança avançada

- [ ] **Chamada de vídeo**
- [ ] **Criptografia de ponta a ponta** nas mensagens

> São as partes **mais difíceis do projeto inteiro** — no WhatsApp, equipes inteiras de especialistas cuidam só disso. Aqui elas são a "reta final de estudo avançado", sem pressa e sem promessa de prazo.

### Fora das fases (ideias pra depois, se o projeto crescer)

- Recursos estilo **Business** (catálogo, etiquetas, respostas rápidas) — úteis pro freelance, possíveis depois da Fase 2.
- Cadastro por **SMS** de verdade — só se um dia houver orçamento, porque SMS é pago.

---

## 3. TECNOLOGIA GRATUITA sugerida

Duas peças principais, as duas com **plano grátis** suficiente pra aprender e pro projeto inteiro das fases 1 e 2:

### Flutter — a ferramenta de construir o app
- **O que é:** uma caixa de ferramentas do Google pra criar aplicativos. Com ela, escreve-se o código **uma vez só** e ele vira app de **Android e de iPhone** ao mesmo tempo (em vez de aprender duas linguagens diferentes).
- **A linguagem** que se usa no Flutter chama **Dart**. É uma linguagem considerada boa pra iniciante: organizada e parecida com outras linguagens populares.
- **Papel no projeto:** tudo o que aparece na tela (botões, listas, telas de conversa) e tudo o que o app faz no celular (abrir a câmera, gravar áudio, mostrar notificações).

### Supabase ou Firebase — o "servidor" pronto
- **O que é:** quando o app precisa guardar coisas fora do celular (contas de usuário, mensagens, fotos) e fazer os celulares conversarem entre si, ele precisa de um **servidor** — um computador ligado 24h na internet cuidando disso. Montar um servidor do zero é trabalho avançado; Supabase e Firebase são serviços que **alugam esse servidor pronto, de graça no começo**, com as peças já montadas.
- **O que cada um entrega pronto:**
  - **Login/cadastro** de usuários (a parte de conta e senha já vem resolvida);
  - **Banco de dados** — onde ficam guardadas as mensagens, contatos e perfis. "Banco de dados" é só um armário organizado de informações que o app consulta e atualiza;
  - **Tempo real** — o recurso que faz a mensagem aparecer na hora no outro celular (os dois serviços têm isso; é o que viabiliza o chat da Fase 1);
  - **Armazenamento de arquivos** — onde ficam as fotos e áudios enviados.
- **Supabase ou Firebase, qual escolher?** Os dois servem. **Firebase** (do Google) é o mais usado em tutoriais de chat e tem o tempo real mais famoso. **Supabase** é mais novo, muito querido por iniciantes e com plano grátis generoso. **Sugestão: começar pelo Firebase**, pela quantidade de material de estudo de "app de chat" que existe com ele; trocar depois, se precisar, é possível.

### Dá pra fazer sem computador? (a parte honesta)
- **Estudar e escrever código:** dá pra começar pelo celular — existem editores de código online e dá pra ler, planejar e até escrever os arquivos. O planejamento (este documento) e o aprendizado dos conceitos não precisam de computador.
- **A limitação real:** pra **transformar o código em app instalável** (o arquivo APK do Android, ou publicar na loja), é preciso **compilar** o projeto — "compilar" é o processo que traduz o código escrito pra um aplicativo de verdade. Isso normalmente se faz num computador.
- **A saída gratuita sem computador:** serviços online que compilam por você (você envia o código e eles devolvem o app pronto). Exemplos: **GitHub Actions** (robô gratuito do GitHub que compila o projeto na nuvem) e ambientes de desenvolvimento online como o **Codemagic** (tem plano grátis voltado justamente pra Flutter). Com eles, o fluxo "escrevo no celular → compilo na nuvem → baixo o app e instalo" é possível, só é mais lento e mais chato que num computador.
- **Resumo honesto:** dá pra **começar e aprender** sem computador e sem gastar nada. Se o projeto for pra frente, um computador simples (nem precisa ser novo) vai deixar tudo muito mais rápido — mas ele **não é pré-requisito pra Fase 1 começar**.

---

## 4. O QUE NÃO PROMETER

Pra manter o projeto saudável (e a expectativa no lugar certo), isto aqui **não** faz parte da promessa:

- ❌ **Escalar pra milhões de usuários.** Suportar milhões de pessoas ao mesmo tempo é o problema mais caro e difícil que existe em app de mensagens — é onde o WhatsApp gasta bilhões. Nosso projeto é pra aprender e pra um número pequeno de usuários de teste (família, amigos, colegas).
- ❌ **Competir com o WhatsApp.** Ele tem 20 anos de vantagem, milhares de engenheiros e infraestrutura no mundo inteiro. Não é essa a disputa — e nem precisa ser pra valer a pena.
- ❌ **Prazos fechados.** Quem está aprendendo do zero não tem como prometer "em X meses está pronto". O compromisso é com o **processo**: uma fase de cada vez, cada fase funcionando antes de passar pra próxima.
- ❌ **Ganhar dinheiro com o app** (pelo menos por enquanto). O retorno garantido é outro: **aprendizado real de programação + um projeto completo no portfólio**, que é exatamente o tipo de coisa que mostra capacidade pra clientes e empregadores.

**O que o projeto promete, de verdade:** sair do zero até um app de conversas funcionando entre dois celulares, aprendendo no caminho as tecnologias que o mercado usa (Flutter, banco de dados, tempo real) — com custo **zero**.

---

## 5. PRIMEIROS PASSOS (nesta ordem)

1. **Ler esta análise** e tirar as dúvidas de conceito (o que é servidor, banco de dados, tempo real, compilar).
2. **Criar as contas gratuitas:** GitHub (guarda o código e compila na nuvem) e Firebase (o servidor do app).
3. **Instalar/conhecer o ambiente de código online** (editor que roda no navegador/celular) e fazer o primeiro "app de teste" em Flutter — uma telinha simples com um botão, só pra ver o ciclo inteiro funcionar: escrever → compilar → instalar no celular.
4. **Compilar o primeiro APK de teste** usando o serviço online gratuito e instalar no próprio celular. Esse é o marco zero: provar que o caminho inteiro funciona antes de escrever o app de verdade.
5. **Montar a estrutura do projeto** no Flutter: telas vazias na ordem do app (login → lista de conversas → conversa) navegando entre si, ainda sem dados reais.
6. **Ligar o Firebase:** ativar cadastro/login com e-mail e senha e fazer a tela de login funcionar de verdade.
7. **Perfil e contatos:** salvar nome e foto do usuário e listar os outros usuários como contatos.
8. **O chat 1 a 1:** enviar e receber mensagens de texto em tempo real entre dois celulares. **Este é o coração da Fase 1.**
9. **Os detalhes que fazem parecer "de verdade":** ✓✓ de entregue/lido, envio de foto e notificações.
10. **Testar a Fase 1 com pessoas reais** (dois celulares, usuários de teste), anotar os problemas e corrigir — só então olhar pra Fase 2.

---

*Documento de planejamento do projeto — criado em 2026-12-29. Atualizar conforme as fases forem concluídas.*

---

## 6. CUSTOS E REGRAS PRA LANÇAR (anotado em 2026-12-29)

- **Firebase:** guardar fotos usa o **plano Blaze** (pago por uso, com cota grátis). Ele exige cadastrar forma de pagamento — então, antes de ativar, **configurar alertas de gasto** pra não ter surpresa.
- **Play Store:** conta pessoal nova só publica depois de um teste fechado com **12 testadores por 14 dias seguidos**. Planejar esse período antes de pensar em lançamento.
- **Leis:** app de mensagens entra no alcance do **ECA Digital** (verificação de idade, supervisão parental, canal de denúncia) e da **LGPD** (dados pessoais). Antes de lançar de verdade, **consultar um advogado**.
- **Nome:** "BatePapo" é provisório. Já existe o **Bate-papo da UOL** — antes de lançar, pesquisar o nome no **INPI** e, se precisar, trocar (o nome fica num arquivo só do código, a troca é simples).
- **Assinatura do app:** a chave de assinatura fixa (a "identidade" do app na loja) entra como segredo do repositório na etapa da loja — sem ela, não dá pra atualizar o app depois.

## MELHORIAS PRÉ-ONLINE (29/12/2026)

Antes de ligar o servidor, o modo demonstração ganhou:

- **Persistência local:** as conversas são salvas no próprio celular
  (shared_preferences, em JSON) — fechar e abrir o app não apaga mais
  nada. Quando o servidor ligar, a fonte da verdade passa a ser ele.
- **Foto no chat (demonstração):** anexar foto da galeria; o arquivo é
  copiado pra pasta do app e aparece no balão. Foto entre celulares
  continua na etapa do Storage (plano Blaze).
- **Ícone próprio:** balão coral sobre fundo índigo, desenhado pelo
  script `gerar_icone.py` e aplicado na compilação
  (flutter_launcher_icons) — nada do ícone padrão do Flutter.
- **Etiquetas de pedido:** cada conversa pode ser marcada como
  Novo, Em preparo ou Entregue (selo colorido na lista e no chat) —
  a primeira ferramenta de negócio da estratégia, já testável.
- **Hora dentro do balão** de cada mensagem.

## IDEIAS APROVEITADAS DA FUNDAÇÃO V1 (29/12/2026)

Ele avaliou um projeto paralelo ("Fundação V1") e decidiu manter o
nosso, trazendo as ideias boas:

- **Resumo por usuário:** cada pessoa tem sua caixa de entrada em
  `users/{uid}/conversas/{chatId}` (última mensagem, horário e não
  lidas). Ao enviar, um pacote único grava a mensagem, o documento
  da conversa (participantes + última mensagem) e os dois resumos.
- **Status da mensagem desde já:** toda mensagem online nasce com
  `status: enviada`; as regras só deixam alterar esse campo (base
  do ✓✓ entregue/lida).
- **Regras do Storage prontas:** `storage.rules` (pasta pessoal por
  usuário; mídia de conversa bloqueada até validação) — publicar na
  etapa das fotos (plano Blaze).
- O que NÃO veio: o verde do WhatsApp, a exigência de computador
  (flutterfire) e o fim do modo demonstração.

## EDITOR DE PERFIL — PARA TODOS OS USUÁRIOS (29/12/2026)
- Todo usuário do app tem perfil próprio: foto, nome e recado, editáveis na tela "Meu perfil".
- Modo demonstração: o avatar na barra da lista abre o editor; tudo salva no aparelho (persistência local).
- Modo online: o ícone de perfil na caixa de entrada abre o mesmo editor; nome e recado salvam na ficha do servidor (users/{uid}), criada já no cadastro — e o recado da outra pessoa aparece embaixo do nome dela no chat.
- A foto online (visível pros outros) entra na etapa de fotos, com o Firebase Storage (plano Blaze com alertas); por enquanto a foto vale no aparelho, com aviso na própria tela.


## STATUS + MÍDIA NO CHAT (29/12/2026)
- Status igual ao do WhatsApp (modo demonstração): aba Status com "Meu status" e atualizações dos contatos, anel colorido no avatar, postar texto ou foto, abre em tela cheia e SOME em 24 horas (vale no aparelho; o status online entra com a etapa de mídia/Storage).
- Mídia no chat (modo demonstração): além da foto, agora dá pra mandar VÍDEO da galeria (player no balão) e ÁUDIO gravado na hora (botão vira microfone com o campo vazio; tocando de novo, para e envia; balão com tocar/pausar). Permissão de microfone entra no manifesto pelo fluxo de compilação.
- No modo online, foto/vídeo/áudio entre pessoas dependem do Firebase Storage (plano Blaze com alertas de gasto) — etapa de mídia, junto com a foto de perfil online.
- Privacidade (regras do servidor): conversa e mensagens só pros dois participantes; caixa de entrada e contatos só do dono; perfil (nome/recado) legível por usuários logados e editável só pelo dono. Sem criptografia de ponta a ponta por enquanto — LGPD + advogado antes do lançamento comercial.

## TIQUES DE LEITURA + SELO VERIFICADO (29/12/2026)
- Tiques estilo WhatsApp nas MINHAS mensagens: 1 tique = enviada, 2 = entregue, 2 AZUIS = a pessoa viu. No online é de verdade (abrir a conversa marca as mensagens dela como lidas no servidor, e o status volta ao vivo); no modo demonstração é SIMULADO (entregue em ~2 s, lida em ~5 s), porque não há outra pessoa no demo.
- Selo de conta verificada: CÍRCULO LISO azul com o ✓, animado (entra crescendo e pulsando) — desenho escolhido pelo dono em 29/12/2026, no lugar do selo recortado. Aparece ao lado do nome na lista, no chat e no chat online. No exemplo, a Maria Silva (lojinha) é verificada.
- Segurança do selo: as regras do servidor proíbem o usuário de ligar o próprio verificado — criar a ficha já nasce sem selo e editar o perfil não pode mudar o campo; a concessão é manual, pela administração, direto no console do Firebase.


## SELO DE FIDELIDADE (29/12/2026)
- Decisão do dono: o selo de verificado também se GANHA usando o app — incentivo pra pessoa ficar. Regra escolhida por ele: **6 meses de conta (180 dias) + 30 dias de uso** (abrir o app em 30 dias diferentes). Cumpridas as duas, o selo acende sozinho, com aviso de parabéns; no Meu Perfil (online) a pessoa acompanha o progresso ("faltam X dias de uso").
- Como funciona: o cadastro grava criadoEm (hora do servidor) e diasUso = 0; a caixa de entrada online conta +1 dia por dia de uso; as REGRAS do servidor travam tudo — data de criação não muda, o contador só sobe 1 por vez com carimbo do servidor e 20 h de intervalo, e o verificado só liga quando as condições constam na ficha (ou pela administração, no console). Sem compra e sem atalho.
- Detalhe conhecido: quem cadastra às 23h e abre às 7h do dia seguinte tem o dia barrado pela regra das 20 h (o dia conta na abertura seguinte). Aceitável nesta fase; revisar com Functions no lançamento.

## STATUS ESCRITO ESTILO IPHONE (29/12/2026)
- Decisão do dono (29/12/2026, depois de ver um catálogo de símbolos): NADA de tiques ✓✓ — são a marca do WhatsApp. O status da mensagem vira ESCRITO, igual ao iMessage do iPhone: enviada não mostra nada; entregue mostra "Entregue"; lida mostra "Lida" — em letrinha cinza embaixo do balão, no chat demo e no online (widget StatusMensagem no tema.dart).

## DESIGN ESTILO IPHONE (29/12/2026)
- Aprovado pelo dono a partir de amostra desenhada: visual renovado estilo iPhone MANTENDO as cores da marca. Fundo cinza clarinho (#F2F2F7), barras brancas (#FAFAFC) com texto escuro, título grande "Conversas" na lista, linhas com setinha e divisória recuada, chat com fundo branco e foto+nome no centro da barra, balões bem redondos (raio 20): o MEU índigo com texto branco, o do outro cinza claro (#E9E9EB). Vale pro demo e pro online (tema global no tema.dart).
