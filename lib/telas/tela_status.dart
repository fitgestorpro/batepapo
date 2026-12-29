// ============================================================
// TELA: STATUS (igual ao do WhatsApp)
// ------------------------------------------------------------
// Cada usuário posta texto ou foto que SOME em 24 horas.
// No topo, "Meu status" (postar e ver o meu); embaixo,
// as atualizações recentes dos contatos, com o anel
// colorido em volta do avatar. Tocar abre o status em
// tela cheia. No modo demonstração fica tudo no aparelho;
// no modo online, o status entra com a etapa de mídia
// (Firebase Storage).
// ============================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../modelos.dart';
import '../repositorio.dart';
import '../tema.dart';

class TelaStatus extends StatelessWidget {
  const TelaStatus({super.key});

  /// "há 5 min", "há 2 h" ou "ontem" — tempo do status.
  String _tempo(DateTime quando) {
    final dif = DateTime.now().difference(quando);
    if (dif.inMinutes < 1) return 'agora mesmo';
    if (dif.inMinutes < 60) return 'há ${dif.inMinutes} min';
    if (dif.inHours < 24) return 'há ${dif.inHours} h';
    return 'ontem';
  }

  /// Postar status de texto: pede o texto e publica.
  Future<void> _postarTexto(BuildContext context) async {
    final controlador = TextEditingController();
    final texto = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Novo status'),
        content: TextField(
          controller: controlador,
          autofocus: true,
          maxLength: 120,
          decoration: const InputDecoration(hintText: 'Digite seu status'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, controlador.text.trim()),
            child: const Text('Postar'),
          ),
        ],
      ),
    );
    if (texto != null && texto.isNotEmpty) {
      repositorio.publicarStatusTexto(texto);
    }
  }

  /// Postar status de foto: escolhe da galeria, copia
  /// pra pasta do app e publica.
  Future<void> _postarFoto(BuildContext context) async {
    final avisos = ScaffoldMessenger.of(context);
    try {
      final escolhida =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (escolhida == null) return;
      final pasta = await getApplicationDocumentsDirectory();
      final destino = File(
          '${pasta.path}/status_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(escolhida.path).copy(destino.path);
      repositorio.publicarStatusFoto(destino.path);
    } catch (_) {
      avisos.showSnackBar(
        const SnackBar(content: Text('Não deu pra postar a foto')),
      );
    }
  }

  /// Abre o status em tela cheia.
  void _ver(BuildContext context, StatusPost status) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TelaVerStatus(status: status)),
    );
  }

  /// Avatar com o anel colorido do status não visto.
  Widget _avatarComAnel(StatusPost status, {double raio = 26}) {
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Cores.coral, width: 2.5),
      ),
      child: CircleAvatar(
        radius: raio,
        backgroundColor: Cores.indigo,
        backgroundImage:
            status.foto != null ? FileImage(File(status.foto!)) : null,
        child: status.foto == null
            ? Text(
                status.iniciais,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Status')),
      body: ListenableBuilder(
        listenable: repositorio,
        builder: (context, _) {
          final meu = repositorio.meuStatus;
          final dosContatos =
              repositorio.statusVisiveis.where((s) => !s.meu).toList();
          return ListView(
            children: [
              // MEU STATUS: postar ou ver o meu.
              ListTile(
                leading: Stack(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Cores.indigo,
                      backgroundImage: repositorio.perfil.foto != null
                          ? FileImage(File(repositorio.perfil.foto!))
                          : null,
                      child: repositorio.perfil.foto == null
                          ? Text(
                              repositorio.perfil.inicial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 9,
                        backgroundColor: Cores.coral,
                        child: Icon(Icons.add, size: 13, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                title: const Text(
                  'Meu status',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  meu == null
                      ? 'Toque para postar (some em 24 h)'
                      : (meu.texto.isNotEmpty
                          ? meu.texto
                          : '📷 Foto · ${_tempo(meu.quando)}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  if (meu != null) _ver(context, meu);
                },
              ),
              // Botões de postar: texto ou foto.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _postarTexto(context),
                        icon: const Icon(Icons.edit),
                        label: const Text('Postar texto'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _postarFoto(context),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Postar foto'),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 4),
                child: Text(
                  'Atualizações recentes',
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (dosContatos.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Nenhum status dos contatos por aqui.'),
                ),
              for (final s in dosContatos)
                ListTile(
                  leading: _avatarComAnel(s),
                  title: Text(
                    s.autor,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_tempo(s.quando)),
                  onTap: () => _ver(context, s),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// O status aberto em TELA CHEIA: foto grande ou o texto
/// em destaque, com autor e horário no topo.
class TelaVerStatus extends StatelessWidget {
  final StatusPost status;

  const TelaVerStatus({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final dois = (int n) => n.toString().padLeft(2, '0');
    final hora =
        '${dois(status.quando.hour)}:${dois(status.quando.minute)}';
    return Scaffold(
      backgroundColor: Cores.indigo,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('${status.autor} · $hora'),
      ),
      body: Center(
        child: status.foto != null
            ? Image.file(
                File(status.foto!),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image,
                  color: Colors.white54,
                  size: 64,
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  status.texto,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }
}
