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
import '../modelos.dart';
import '../repositorio.dart';
import '../tema.dart';
import 'tela_chat.dart';

class ListaConversas extends StatefulWidget {
  const ListaConversas({super.key});

  @override
  State<ListaConversas> createState() => _ListaConversasState();
}

class _ListaConversasState extends State<ListaConversas> {
  bool _buscando = false;
  String _busca = '';

  void _alternarBusca() {
    setState(() {
      _buscando = !_buscando;
      _busca = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _buscando
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                cursorColor: Colors.white,
                decoration: const InputDecoration(
                  hintText: 'Buscar contato',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (t) => setState(() => _busca = t),
              )
            : const Text(AppConfig.nomeApp),
        actions: [
          IconButton(
            tooltip: _buscando ? 'Fechar busca' : 'Buscar',
            icon: Icon(_buscando ? Icons.close : Icons.search),
            onPressed: _alternarBusca,
          ),
        ],
      ),
      // Redesenha a lista sempre que o repositório mudar.
      body: ListenableBuilder(
        listenable: repositorio,
        builder: (context, _) {
          final termo = _busca.trim().toLowerCase();
          final lista = repositorio.conversas
              .where((c) => c.nomeContato.toLowerCase().contains(termo))
              .toList();
          if (lista.isEmpty) {
            return const Center(child: Text('Nenhum contato encontrado'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, i) => _linhaConversa(context, lista[i]),
          );
        },
      ),
    );
  }

  /// Monta UMA linha da lista (uma conversa).
  Widget _linhaConversa(BuildContext context, Conversa conversa) {
    return ListTile(
      // Bolinha do avatar com as iniciais do contato.
      leading: CircleAvatar(
        backgroundColor: Cores.coral,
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
                  ? Cores.coral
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
              backgroundColor: Cores.coral,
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
        repositorio.marcarComoLida(conversa.nomeContato);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TelaChat(nomeContato: conversa.nomeContato),
          ),
        );
      },
    );
  }
}
