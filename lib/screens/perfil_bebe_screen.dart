
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../services/foto_bebe_storage.dart';

class PerfilBebeScreen extends StatefulWidget {
  final String? bebeId;
  final String nomeAtual;
  final DateTime? nascimentoAtual;

  const PerfilBebeScreen({
    super.key,
    this.bebeId,
    required this.nomeAtual,
    required this.nascimentoAtual,
  });

  @override
  State<PerfilBebeScreen> createState() => _PerfilBebeScreenState();
}

class _PerfilBebeScreenState extends State<PerfilBebeScreen> {
  final nomeController = TextEditingController();
  DateTime? dataNascimento;
  Uint8List? foto;
  bool carregandoFoto = false;

  @override
  void initState() {
    super.initState();
    nomeController.text = widget.nomeAtual;
    dataNascimento = widget.nascimentoAtual;
    carregarFoto();
  }

  Future<void> carregarFoto() async {
    final id = widget.bebeId;
    if (id == null) return;

    final imagem = await FotoBebeStorage.carregar(id);

    if (mounted) {
      setState(() => foto = imagem);
    }
  }

  Future<void> escolherFoto() async {
    final id = widget.bebeId;

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Salve o cadastro do bebê antes de adicionar uma foto.',
          ),
        ),
      );
      return;
    }

    setState(() => carregandoFoto = true);

    try {
      final selecionou = await FotoBebeStorage.escolherFoto(id);

      if (selecionou) {
        await carregarFoto();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto salva com sucesso!')),
        );
      }
    } catch (erro) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao selecionar foto: $erro')),
      );
    } finally {
      if (mounted) {
        setState(() => carregandoFoto = false);
      }
    }
  }

  @override
  void dispose() {
    nomeController.dispose();
    super.dispose();
  }

  Future<void> escolherDataNascimento() async {
    final dataEscolhida = await showDatePicker(
      context: context,
      initialDate: dataNascimento ?? DateTime.now(),
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );

    if (dataEscolhida != null) {
      setState(() => dataNascimento = dataEscolhida);
    }
  }

  String formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    return '$dia/$mes/${data.year}';
  }

  void salvarPerfil() {
    if (nomeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o nome do bebê.')),
      );
      return;
    }

    if (dataNascimento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a data de nascimento.')),
      );
      return;
    }

    Navigator.pop(context, {
      'nome': nomeController.text.trim(),
      'nascimento': dataNascimento!.toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil do bebê'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: carregandoFoto ? null : escolherFoto,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundImage:
                        foto != null ? MemoryImage(foto!) : null,
                    child: foto == null
                        ? const Icon(Icons.child_care, size: 55)
                        : null,
                  ),
                  const CircleAvatar(
                    radius: 19,
                    child: Icon(Icons.camera_alt, size: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.bebeId == null
                  ? 'Salve o perfil para adicionar uma foto'
                  : 'Toque na câmera para adicionar ou trocar a foto',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(
                labelText: 'Nome do bebê',
                hintText: 'Ex.: Cecília',
                prefixIcon: Icon(Icons.child_care),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: escolherDataNascimento,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Data de nascimento',
                  prefixIcon: Icon(Icons.cake),
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  dataNascimento == null
                      ? 'Selecionar data'
                      : formatarData(dataNascimento!),
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: salvarPerfil,
                icon: const Icon(Icons.save),
                label: const Text(
                  'Salvar perfil',
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
