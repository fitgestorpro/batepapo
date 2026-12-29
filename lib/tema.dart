import 'package:flutter/material.dart';

/// Identidade visual do app: todas as cores moram aqui.
/// DESIGN ESTILO IPHONE (aprovado pelo dono em
/// 29/12/2026): fundo cinza clarinho, barras brancas
/// translúcidas, balões bem redondos — o MEU balão é
/// ÍNDIGO com texto branco; o do outro, cinza claro.
class Cores {
  static const indigo = Color(0xFF2456E6);
  static const coral = Color(0xFF22C3E6);

  /// TEMA ESCURO ligado? (Ajustes > Aparência.) Quem
  /// muda esta flag é o repositório: ele lê a escolha
  /// salva na abertura e sincroniza a cada troca. Os
  /// tokens de superfície/texto abaixo são GETTERS:
  /// devolvem a paleta clara ou a escura conforme a
  /// flag. O balão MEU continua índigo nos dois temas
  /// (é a cor da marca) e o texto dele, branco.
  static bool modoEscuro = false;

  static Color get fundo =>
      modoEscuro ? const Color(0xFF0B0B10) : const Color(0xFFF2F2F7);
  static const balaoMeu = Color(0xFF2456E6);
  static Color get balaoOutro =>
      modoEscuro ? const Color(0xFF26262E) : const Color(0xFFE9E9EB);
  static Color get barra =>
      modoEscuro ? const Color(0xFF17171D) : const Color(0xFFFAFAFC);
  static Color get textoBarra =>
      modoEscuro ? const Color(0xFFF5F5F7) : const Color(0xFF141419);
}

/// Sobe um número quando um ajuste VISUAL muda (tema
/// escuro, tamanho da fonte). A raiz do app (main)
/// escuta este sinal e reconstrói a casca com os
/// valores novos — sem precisar fechar e abrir.
final ValueNotifier<int> versaoVisual = ValueNotifier(0);

/// O tema do app, montado NA HORA (função, não
/// constante): assim ele enxerga a flag do tema
/// escuro e troca a paleta junto.
ThemeData temaApp() => ThemeData(
      useMaterial3: true,
      brightness: Cores.modoEscuro ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Cores.indigo,
        brightness: Cores.modoEscuro ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: Cores.fundo,
      appBarTheme: AppBarTheme(
        backgroundColor: Cores.barra,
        foregroundColor: Cores.textoBarra,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: Cores.textoBarra,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Cores.barra,
        selectedItemColor: Cores.indigo,
        unselectedItemColor: const Color(0xFF787880),
      ),
    );

// ============================================================
// ETIQUETAS DE PEDIDO — a conversa do lojista anda por etapas:
// Novo -> Em preparo -> Entregue.
// ============================================================

/// As etapas possíveis de um pedido.
const etiquetasPedido = ['Novo', 'Em preparo', 'Entregue'];

/// A cor de cada etapa.
Color corEtiqueta(String etiqueta) {
  switch (etiqueta) {
    case 'Novo':
      return const Color(0xFFB07D10); // âmbar escuro
    case 'Em preparo':
      return const Color(0xFF0E7C99); // ciano escuro
    case 'Entregue':
      return const Color(0xFF2E7D32); // verde escuro
    default:
      return Colors.grey;
  }
}

/// O selinho colorido com o nome da etapa.
class SeloEtiqueta extends StatelessWidget {
  final String etiqueta;

  const SeloEtiqueta({super.key, required this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: corEtiqueta(etiqueta),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        etiqueta,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}


// ============================================================
// SELO DE CONTA VERIFICADA — CÍRCULO LISO azul com o ✓
// (desenho escolhido pelo dono do projeto em 29/12/2026,
// no lugar do selo recortado). Aparece ao lado do nome
// de contas verificadas. Animado: entra crescendo com
// um pulso suave (o anel ao redor expande e some).
// ============================================================

/// A cor azul do selo de verificado.
const corVerificado = Color(0xFF2456E6);

class SeloVerificado extends StatefulWidget {
  /// Tamanho do selo (padrão: 18, pequeno ao lado do nome).
  final double tamanho;

  const SeloVerificado({super.key, this.tamanho = 18});

  @override
  State<SeloVerificado> createState() => _SeloVerificadoState();
}

class _SeloVerificadoState extends State<SeloVerificado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    // Uma vez só: entra crescendo e pulsa duas vezes.
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tamanho;
    return Tooltip(
      message: 'Conta verificada',
      child: AnimatedBuilder(
        animation: _controle,
        builder: (context, _) {
          final v = _controle.value;
          // Crescimento elástico no começo (0 → 35%).
          final entrada = v < 0.35
              ? Curves.elasticOut.transform(v / 0.35)
              : 1.0;
          // Pulso: o anel expande e some, duas vezes
          // (35% → 100% da animação).
          final pulso = v <= 0.35 ? 0.0 : (v - 0.35) / 0.65;
          final anelEscala = 1.0 + 0.45 * pulso;
          final anelOpacidade =
              pulso == 0.0 ? 0.0 : (1.0 - pulso) * 0.55;
          return SizedBox(
            width: t * 1.5,
            height: t * 1.5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // O anel do pulso.
                Container(
                  width: t * anelEscala,
                  height: t * anelEscala,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: corVerificado.withOpacity(anelOpacidade),
                      width: 2,
                    ),
                  ),
                ),
                // O círculo liso com o ✓.
                Transform.scale(
                  scale: entrada,
                  child: Container(
                    width: t,
                    height: t,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: corVerificado,
                    ),
                    child: Icon(
                      Icons.check,
                      color: Colors.white,
                      size: t * 0.66,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// O status da MINHA mensagem, ESCRITO — estilo iPhone
/// (decisão do dono em 29/12/2026: nada de tiques do
/// WhatsApp). Enviada não mostra nada; entregue mostra
/// "Entregue"; lida mostra "Lida" — em letrinha cinza
/// embaixo do balão.
class StatusMensagem extends StatelessWidget {
  final String status;

  const StatusMensagem({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'lida':
        return Text('Lida',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600));
      case 'entregue':
        return Text('Entregue',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600));
      default:
        return const SizedBox.shrink();
    }
  }
}
