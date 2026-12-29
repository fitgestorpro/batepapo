// ============================================================
// TELA: LISTA DE CONVERSAS (a tela inicial do app)
// ------------------------------------------------------------
// Mostra todas as conversas: bolinha com as iniciais,
// nome do contato, última mensagem, horário e o
// contador de não lidas.
// Ao tocar numa conversa, abre a tela do chat.
// ============================================================

import 'package:flutter/material.dart';

import 'dart:io';

import '../app_config.dart';
import '../modelos.dart';
import '../repositorio.dart';
import '../tema.dart';
import 'tela_chat.dart';
import 'tela_perfil.dart';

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

  /// Deixa o texto "comparável": tudo minúsculo e SEM
  /// acentos — assim buscar "mae" encontra "Mãe" e
  /// "joao" encontra "João".
  String _comparavel(String texto) {
    const acentos = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c', 'ñ': 'n',
    };
    var saida = texto.toLowerCase();
    acentos.forEach((com, sem) {
      saida = saida.replaceAll(com, sem);
    });
    return saida;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Meu avatar no canto: tocar abre o MEU PERFIL
        // (editor de perfil, igual pra todos os usuários).
        leading: ListenableBuilder(
          listenable: repositorio,
          builder: (context, _) {
            final perfil = repositorio.perfil;
            return IconButton(
              tooltip: 'Meu perfil',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TelaPerfil()),
              ),
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: Cores.indigo,
                backgroundImage:
                    perfil.foto != null ? FileImage(File(perfil.foto!)) : null,
                child: perfil.foto == null
                    ? Text(
                        perfil.inicial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
            );
          },
        ),
        title: _buscando
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: Cores.textoBarra),
                cursorColor: Cores.indigo,
                decoration: const InputDecoration(
                  hintText: 'Buscar contato',
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                ),
                onChanged: (t) => setState(() => _busca = t),
              )
            : const Text(
                AppConfig.nomeApp,
                style: TextStyle(
                  color: Cores.indigo,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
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
          final termo = _comparavel(_busca.trim());
          final lista = repositorio.conversas
              .where((c) => _comparavel(c.nomeContato).contains(termo))
              .toList();
          if (lista.isEmpty) {
            return const Center(child: Text('Nenhum contato encontrado'));
          }
          return ListView.builder(
            itemCount: lista.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                // Título grande, estilo iPhone.
                return const Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Text(
                    'Conversas',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Cores.textoBarra,
                    ),
                  ),
                );
              }
              return _linhaConversa(context, lista[i - 1]);
            },
          );
        },
      ),
    );
  }

  /// Monta UMA linha da lista (uma conversa), com a
  /// linhinha divisória recuada, estilo iPhone.
  Widget _linhaConversa(BuildContext context, Conversa conversa) {
    return Column(
      children: [
        ListTile(
          // Bolinha do avatar com as iniciais do contato.
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: Cores.coral,
            child: Text(
              conversa.iniciais,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

      // Nome do contato (uma linha só, com "..." se for
      // longo) e o selinho azul, se for conta verificada.
      title: Row(
        children: [
          Flexible(
            child: Text(
              conversa.nomeContato,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
          ),
          if (conversa.verificado) ...[
            const SizedBox(width: 5),
            const SeloVerificado(tamanho: 16),
          ],
        ],
      ),

      // Última mensagem (uma linha só, com "..." se for
      // longa) e, se tiver, o selo da etiqueta do pedido.
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              conversa.ultimaMensagem,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF787880)),
            ),
          ),
          if (conversa.etiqueta != null) ...[
            const SizedBox(width: 8),
            SeloEtiqueta(etiqueta: conversa.etiqueta!),
          ],
        ],
      ),

      // Do lado direito: o horário, a bolinha coral de
      // não lidas (se tiver) e a setinha, estilo iPhone.
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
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
          const Icon(
            Icons.chevron_right,
            size: 18,
            color: Color(0xFFC7C7CC),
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
        ),
        const Divider(
          height: 1,
          indent: 88,
          color: Color(0xFFDEDEE4),
        ),
      ],
    );
  }
}
