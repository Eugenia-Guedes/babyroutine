
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/bebes_storage.dart';
import '../services/foto_bebe_storage.dart';
import 'perfil_bebe_screen.dart';

class SelecionarBebeScreen extends StatefulWidget {
  final List<Map<String, String>> bebes;
  final String? bebeSelecionadoId;

  const SelecionarBebeScreen({
    super.key,
    required this.bebes,
    required this.bebeSelecionadoId,
  });

  @override
  State<SelecionarBebeScreen> createState() =>
      _SelecionarBebeScreenState();
}

class _SelecionarBebeScreenState
    extends State<SelecionarBebeScreen> {
  late List<Map<String, String>> bebes;
  Map<String, Uint8List> fotos = {};

  bool processando = false;
  bool houveAlteracao = false;

  @override
  void initState() {
    super.initState();

    bebes = widget.bebes
        .map((bebe) => Map<String, String>.from(bebe))
        .toList();

    carregarFotos();
  }

  Future<void> carregarFotos() async {
    final novasFotos = <String, Uint8List>{};

    for (final bebe in bebes) {
      final id = bebe['id'];

      if (id == null) continue;

      final foto = await FotoBebeStorage.carregar(id);

      if (foto != null) {
        novasFotos[id] = foto;
      }
    }

    if (!mounted) return;

    setState(() {
      fotos = novasFotos;
    });
  }

  String idade(String? nascimento) {
    final data = DateTime.tryParse(nascimento ?? '');

    if (data == null) {
      return 'Nascimento não informado';
    }

    final hoje = DateTime.now();

    int meses =
        (hoje.year - data.year) * 12 +
        hoje.month -
        data.month;

    if (hoje.day < data.day) meses--;

    if (meses < 0) meses = 0;

    if (meses < 12) {
      return meses == 1 ? '1 mês' : '$meses meses';
    }

    final anos = meses ~/ 12;
    final restantes = meses % 12;

    if (restantes == 0) {
      return anos == 1 ? '1 ano' : '$anos anos';
    }

    final textoAnos =
        anos == 1 ? '1 ano' : '$anos anos';

    final textoMeses =
        restantes == 1 ? '1 mês' : '$restantes meses';

    return '$textoAnos e $textoMeses';
  }

  void mostrarMensagem(String texto) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> atualizarLista() async {
    final atualizados =
        await BebesStorage.carregarPerfis();

    if (!mounted) return;

    setState(() {
      bebes = atualizados;
      houveAlteracao = true;
    });

    await carregarFotos();
  }

  Future<void> alterarFoto(Map<String, String> bebe) async {
    if (processando) return;

    final id = bebe['id'];
    if (id == null) return;

    setState(() => processando = true);

    try {
      final alterou = await FotoBebeStorage.escolherFoto(id);

      if (alterou) {
        await carregarFotos();
        houveAlteracao = true;
        mostrarMensagem('Foto atualizada!');
      }
    } catch (erro) {
      mostrarMensagem('Erro ao selecionar foto: $erro');
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  Future<void> removerFoto(Map<String, String> bebe) async {
    if (processando) return;

    final id = bebe['id'];
    if (id == null) return;

    setState(() => processando = true);

    try {
      await FotoBebeStorage.salvarBase64(id, null);
      await carregarFotos();

      houveAlteracao = true;
      mostrarMensagem('Foto removida!');
    } catch (erro) {
      mostrarMensagem('Erro ao remover foto: $erro');
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  Future<void> editarBebe(Map<String, String> bebe) async {
    if (processando) return;

    final nascimento = DateTime.tryParse(
      bebe['nascimento'] ?? '',
    );

    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PerfilBebeScreen(
          nomeAtual: bebe['nome'] ?? '',
          nascimentoAtual: nascimento,
        ),
      ),
    );

    if (resultado == null || !mounted) return;

    setState(() => processando = true);

    try {
      await BebesStorage.atualizarPerfil(
        id: bebe['id']!,
        nome: resultado['nome'] as String,
        nascimento: DateTime.parse(
          resultado['nascimento'] as String,
        ),
      );

      await atualizarLista();
      mostrarMensagem('Perfil atualizado!');
    } catch (erro) {
      mostrarMensagem('Erro ao editar perfil: $erro');
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  Future<void> excluirBebe(Map<String, String> bebe) async {
    if (processando) return;

    if (bebes.length <= 1) {
      mostrarMensagem(
        'Não é possível excluir o último bebê.',
      );
      return;
    }

    final nome = bebe['nome'] ?? 'este bebê';

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir bebê?'),
        content: Text(
          'Deseja excluir o perfil de $nome?\n\n'
          'Todos os registros e a foto desse bebê '
          'serão excluídos do aplicativo.\n\n'
          'Para recuperar os dados, será necessário '
          'restaurar um backup anterior.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir perfil'),
          ),
        ],
      ),
    );

    if (confirmou != true || !mounted) return;

    setState(() => processando = true);

    try {
      await BebesStorage.excluirBebe(bebe['id']!);
      await atualizarLista();
      mostrarMensagem('Perfil excluído.');
    } catch (erro) {
      try {
        await atualizarLista();
      } catch (_) {}

      mostrarMensagem('Erro ao excluir perfil: $erro');
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  void voltar() {
    Navigator.pop(
      context,
      houveAlteracao ? '__atualizar__' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !processando,
      onPopInvokedWithResult: (didPop, result) {
        // A Home recarrega os dados após esta tela fechar.
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Selecionar bebê'),
          centerTitle: true,
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Voltar',
            onPressed: processando ? null : voltar,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: processando
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Qual bebê deseja acompanhar?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  for (final bebe in bebes)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor:
                              const Color(0xFFF8DDE5),
                          backgroundImage:
                              fotos[bebe['id']] == null
                                  ? null
                                  : MemoryImage(
                                      fotos[bebe['id']]!,
                                    ),
                          child: fotos[bebe['id']] == null
                              ? const Icon(
                                  Icons.child_care,
                                  color: Color(0xFF9C5368),
                                )
                              : null,
                        ),
                        title: Text(
                          bebe['nome'] ?? 'Bebê',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          idade(bebe['nascimento']),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (bebe['id'] ==
                                widget.bebeSelecionadoId)
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),
                            PopupMenuButton<String>(
                              tooltip: 'Opções do bebê',
                              onSelected: (opcao) {
                                if (opcao == 'foto') {
                                  alterarFoto(bebe);
                                } else if (
                                    opcao == 'remover_foto') {
                                  removerFoto(bebe);
                                } else if (opcao == 'editar') {
                                  editarBebe(bebe);
                                } else if (opcao == 'excluir') {
                                  excluirBebe(bebe);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'foto',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                      ),
                                      SizedBox(width: 10),
                                      Text('Alterar foto'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'remover_foto',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.no_photography_outlined,
                                      ),
                                      SizedBox(width: 10),
                                      Text('Remover foto'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'editar',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined),
                                      SizedBox(width: 10),
                                      Text('Editar'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'excluir',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Excluir',
                                        style: TextStyle(
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(context, bebe['id']);
                        },
                      ),
                    ),

                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context, '__novo__');
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Cadastrar outro bebê'),
                  ),
                ],
              ),
      ),
    );
  }
}
