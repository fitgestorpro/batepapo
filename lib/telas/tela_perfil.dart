// ============================================================
// TELA: MEU PERFIL (editor de perfil — TODOS os usuários)
// ------------------------------------------------------------
// Cada usuário do app tem o seu perfil: foto, nome e
// recado. No modo demonstração, fica salvo no aparelho.
// No modo online, nome e recado vão pra ficha do usuário
// no servidor (users/{uid}), e os outros usuários veem.
// A FOTO online entra na etapa de fotos (Firebase
// Storage, plano Blaze) — por enquanto a foto vale no
// aparelho; o aviso aparece na tela no modo online.
// ============================================================

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../repositorio.dart';
import '../tema.dart';
import 'tela_ajustes.dart';

class TelaPerfil extends StatefulWidget {
  /// Preenchido no modo online: o id do usuário logado.
  final String? meuUid;

  const TelaPerfil({super.key, this.meuUid});

  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  final _nome = TextEditingController();
  final _recado = TextEditingController();
  String? _fotoLocal;
  bool _carregando = true;
  bool _salvando = false;

  // Selo de fidelidade (só no online): progresso da pessoa.
  bool _verificadoOnline = false;
  int _diasUso = 0;
  DateTime? _criadoEm;

  bool get _online => widget.meuUid != null;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    // Começa com o que está salvo no aparelho.
    _nome.text = repositorio.perfil.nome;
    _recado.text = repositorio.perfil.recado;
    _fotoLocal = repositorio.perfil.foto;
    if (_online) {
      // No online, manda a ficha do servidor.
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.meuUid)
            .get();
        final dados = doc.data();
        if (dados != null) {
          _nome.text = (dados['nome'] as String?) ?? _nome.text;
          _recado.text = (dados['recado'] as String?) ?? _recado.text;
          // As visibilidades de privacidade do servidor
          // valem também no aparelho (a subpágina de
          // Privacidade lê do repositório).
          repositorio.atualizarPerfil(
            visibilidadeRecado: dados['visibilidadeRecado'] as String?,
            visibilidadeFoto: dados['visibilidadeFoto'] as String?,
          );
          _verificadoOnline = dados['verificado'] == true;
          _diasUso = (dados['diasUso'] as num?)?.toInt() ?? 0;
          _criadoEm = (dados['criadoEm'] as Timestamp?)?.toDate();
        }
      } catch (_) {
        // Sem rede: fica o que está no aparelho.
      }
    }
    if (mounted) setState(() => _carregando = false);
  }

  @override
  void dispose() {
    _nome.dispose();
    _recado.dispose();
    super.dispose();
  }

  /// Troca a foto: escolhe da galeria e guarda uma cópia
  /// dentro da pasta do app (vale no aparelho).
  Future<void> _trocarFoto() async {
    final escolhida =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (escolhida == null) return;
    final pasta = await getApplicationDocumentsDirectory();
    final destino =
        File('${pasta.path}/foto_perfil_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(escolhida.path).copy(destino.path);
    if (!mounted) return;
    setState(() => _fotoLocal = destino.path);
  }

  /// O texto do progresso pro selo de fidelidade:
  /// quanto falta de tempo de conta e de dias de uso.
  String _textoProgressoSelo() {
    final diasConta = _criadoEm == null
        ? 0
        : DateTime.now().difference(_criadoEm!).inDays;
    final faltaConta = 180 - diasConta;
    final faltaUso = 30 - _diasUso;
    final partes = <String>[];
    if (faltaConta > 0) {
      partes.add('faltam $faltaConta dias de conta');
    }
    if (faltaUso > 0) {
      partes.add('faltam $faltaUso dias de uso');
    }
    if (partes.isEmpty) {
      return 'Selo de fidelidade: condições cumpridas — '
          'ele acende na próxima abertura do app.';
    }
    return 'Selo de fidelidade: ${partes.join(' e ')} '
        '($_diasUso de 30 dias de uso).';
  }


  Future<void> _salvar() async {
    setState(() => _salvando = true);
    // Salva no aparelho (vale nos dois modos).
    repositorio.atualizarPerfil(
      nome: _nome.text.trim(),
      recado: _recado.text.trim(),
      foto: _fotoLocal,
    );
    if (_online) {
      // E na ficha do servidor, pros outros usuários verem.
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.meuUid)
            .set({
          'nome': _nome.text.trim(),
          'recado': _recado.text.trim(),
          // As visibilidades de privacidade (Ajustes >
          // Privacidade) viajam junto, pra ficha do
          // servidor ficar completa e igual à do aparelho.
          'visibilidadeRecado': repositorio.perfil.visibilidadeRecado,
          'visibilidadeFoto': repositorio.perfil.visibilidadeFoto,
        }, SetOptions(merge: true));
      } catch (_) {
        // Sem rede: ficou salvo no aparelho; sincroniza
        // na próxima vez que salvar com internet.
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perfil salvo!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil')),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _trocarFoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor: Cores.indigo,
                          backgroundImage: _fotoLocal != null
                              ? FileImage(File(_fotoLocal!))
                              : null,
                          child: _fotoLocal == null
                              ? Text(
                                  _nome.text.trim().isEmpty
                                      ? '?'
                                      : String.fromCharCode(
                                              _nome.text.trim().runes.first)
                                          .toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 44,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 17,
                            backgroundColor: Cores.coral,
                            child: const Icon(Icons.camera_alt,
                                size: 17, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text('Toque na foto para trocar',
                      style: TextStyle(color: Colors.grey)),
                ),
                if (_online) ...[
                  const SizedBox(height: 8),
                  const Center(
                    child: Text(
                      'No modo online, a foto passa a valer pra '
                      'todos na etapa de fotos (Storage).',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // SELO DE FIDELIDADE: o progresso da pessoa
                  // (ou o selo, se ela já ganhou).
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _verificadoOnline
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SeloVerificado(tamanho: 20),
                              SizedBox(width: 8),
                              Text(
                                'Conta verificada (fidelidade)',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          )
                        : Text(
                            _textoProgressoSelo(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 13),
                          ),
                  ),
                ],
                const SizedBox(height: 24),
                TextField(
                  controller: _nome,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    hintText: 'Seu nome',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _recado,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Recado',
                    hintText: 'Ex.: Loja aberta até às 18h',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _salvando ? null : _salvar,
                  child: Text(_salvando ? 'Salvando...' : 'Salvar'),
                ),
                const SizedBox(height: 24),
                // Atalho pros AJUSTES, no mesmo modo desta
                // tela (demonstração ou online).
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Ajustes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TelaAjustes(online: _online),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
