// ============================================================
// TELA: LISTA DE CONVERSAS (a tela inicial do app)
// ------------------------------------------------------------
// Mostra todas as conversas, igual à tela inicial do
// WhatsApp: bolinha com as iniciais, nome do contato,
// última mensagem, horário e o contador de não lidas.
// Ao tocar numa conversa, abre a tela do chat.
// ============================================================

import 'package:flutter/material.dart';

import '../app_config.dart';
import '../dados_exemplo.dart';
import '../modelos.dart';
import 'tela_chat.dart';

class ListaConversas extends StatelessWidget {
  const ListaConversas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barra superior verde-escura com o nome do app.
      appBar: AppBar(
        title: const Text(AppConfig.nomeApp),
        actions: [
          // Ícones só decorativos por enquanto (Marco Zero).
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),

      // A lista em si: uma linha pra cada conversa.
      body: ListView.builder(
        itemCount: conversasExemplo.length,
        itemBuilder: (context, indice) {
          final conversa = conversasExemplo[indice];
          return _linhaConversa(context, conversa);
        },
      ),
    );
  }

  /// Monta UMA linha da lista (uma conversa).
  Widget _linhaConversa(BuildContext context, Conversa conversa) {
    return ListTile(
      // Bolinha do avatar com as iniciais do contato.
      leading: CircleAvatar(
        backgroundColor: const Color(0xFF25D366),
        child: Text(
          conversa.iniciais,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // Nome do contato.
      title: Text(
        conversa.nomeContato,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),

      // Última mensagem (uma linha só, com "..." se for longa).
      subtitle: Text(
        conversa.ultimaMensagem,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),

      // Do lado direito: o horário e, se tiver,
      // a bolinha verde com o número de não lidas.
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            conversa.horaUltima,
            style: TextStyle(
              fontSize: 12,
              color: conversa.naoLidas > 0
                  ? const Color(0xFF25D366)
                  : Colors.grey,
              fontWeight: conversa.naoLidas > 0
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 4),
          if (conversa.naoLidas > 0)
            CircleAvatar(
              radius: 10,
              backgroundColor: const Color(0xFF25D366),
              child: Text(
                '${conversa.naoLidas}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),

      // Ao tocar na conversa: abre a tela do chat.
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TelaChat(conversa: conversa),
          ),
        );
      },
    );
  }
}
