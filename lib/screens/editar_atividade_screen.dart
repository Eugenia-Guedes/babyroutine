
import 'package:flutter/material.dart';

class EditarAtividadeScreen extends StatefulWidget {
  final Map<String, String> atividade;

  const EditarAtividadeScreen({
    super.key,
    required this.atividade,
  });

  @override
  State<EditarAtividadeScreen> createState() =>
      _EditarAtividadeScreenState();
}

class _EditarAtividadeScreenState
    extends State<EditarAtividadeScreen> {
  final formKey = GlobalKey<FormState>();

  late Map<String, String> atividadeEditada;

  final quantidadeController = TextEditingController();
  final inicioController = TextEditingController();
  final fimController = TextEditingController();
  final alimentoController = TextEditingController();
  final observacaoController = TextEditingController();

  TimeOfDay? horarioSelecionado;

  String refeicao = 'Almoço';
  String tipoFralda = 'Molhada';

  @override
  void initState() {
    super.initState();

    atividadeEditada = Map<String, String>.from(
      widget.atividade,
    );

    quantidadeController.text =
        atividadeEditada['quantidade'] ?? '';

    inicioController.text =
        atividadeEditada['inicio'] ?? '';

    fimController.text =
        atividadeEditada['fim'] ?? '';

    alimentoController.text =
        atividadeEditada['alimento'] ?? '';

    observacaoController.text =
        atividadeEditada['observacao'] ?? '';

    final refeicaoSalva = atividadeEditada['refeicao'];

    if ([
      'Café da manhã',
      'Lanche',
      'Almoço',
      'Jantar',
    ].contains(refeicaoSalva)) {
      refeicao = refeicaoSalva!;
    }

    final fraldaSalva = atividadeEditada['tipoFralda'];

    if ([
      'Molhada',
      'Suja',
      'Molhada e suja',
    ].contains(fraldaSalva)) {
      tipoFralda = fraldaSalva!;
    }
  }

  @override
  void dispose() {
    quantidadeController.dispose();
    inicioController.dispose();
    fimController.dispose();
    alimentoController.dispose();
    observacaoController.dispose();
    super.dispose();
  }

  TimeOfDay? converterHorario(String? horario) {
    if (horario == null) return null;

    final partes = RegExp(
      r'(\d{1,2}):(\d{2})',
    ).firstMatch(horario);

    if (partes == null) return null;

    final hora = int.tryParse(partes.group(1)!);
    final minuto = int.tryParse(partes.group(2)!);

    if (hora == null ||
        minuto == null ||
        hora > 23 ||
        minuto > 59) {
      return null;
    }

    return TimeOfDay(hour: hora, minute: minuto);
  }

  String formatarHorario(TimeOfDay horario) {
    final hora = horario.hour.toString().padLeft(2, '0');
    final minuto =
        horario.minute.toString().padLeft(2, '0');

    return '$hora:$minuto';
  }

  Future<String?> escolherHorario(String? atual) async {
    final selecionado = await showTimePicker(
      context: context,
      initialTime:
          converterHorario(atual) ?? TimeOfDay.now(),
    );

    if (selecionado == null) return null;

    return formatarHorario(selecionado);
  }

  Future<void> editarHorarioGeral() async {
    final novo = await escolherHorario(
      atividadeEditada['horario'],
    );

    if (novo != null) {
      setState(() {
        atividadeEditada['horario'] = novo;
      });
    }
  }

  Future<void> editarInicio() async {
    final novo = await escolherHorario(
      inicioController.text,
    );

    if (novo != null) {
      setState(() {
        inicioController.text = novo;
      });
    }
  }

  Future<void> editarFim() async {
    final novo = await escolherHorario(
      fimController.text,
    );

    if (novo != null) {
      setState(() {
        fimController.text = novo;
      });
    }
  }

  int? calcularDuracaoSono() {
    final inicio = converterHorario(inicioController.text);
    final fim = converterHorario(fimController.text);

    if (inicio == null || fim == null) return null;

    final minutosInicio =
        inicio.hour * 60 + inicio.minute;

    final minutosFim = fim.hour * 60 + fim.minute;

    var duracao = minutosFim - minutosInicio;

    if (duracao <= 0) {
      duracao += 24 * 60;
    }

    return duracao;
  }

  Widget campoHorario({
    required String titulo,
    required String valor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.access_time),
        label: Text(
          '$titulo: ${valor.isEmpty ? "Selecionar" : valor}',
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }

  void salvarAlteracoes() {
    if (!(formKey.currentState?.validate() ?? false)) {
      return;
    }

    final tipo = atividadeEditada['tipo'];

    if (tipo == 'mamadeira') {
      final quantidade = int.tryParse(
        quantidadeController.text.trim(),
      );

      if (quantidade == null || quantidade <= 0) {
        mostrarErro('Informe uma quantidade válida.');
        return;
      }

      atividadeEditada['quantidade'] =
          quantidade.toString();
    }

    if (tipo == 'sono') {
      final duracao = calcularDuracaoSono();

      if (duracao == null) {
        mostrarErro('Informe os horários do sono.');
        return;
      }

      atividadeEditada['inicio'] =
          inicioController.text;

      atividadeEditada['fim'] = fimController.text;

      atividadeEditada['duracao'] =
          duracao.toString();
    }

    if (tipo == 'alimentacao') {
      if (alimentoController.text.trim().isEmpty) {
        mostrarErro('Informe o alimento.');
        return;
      }

      atividadeEditada['refeicao'] = refeicao;

      atividadeEditada['alimento'] =
          alimentoController.text.trim();
    }

    if (tipo == 'fralda') {
      atividadeEditada['tipoFralda'] = tipoFralda;
    }

    atividadeEditada['observacao'] =
        observacaoController.text.trim();

    Navigator.pop(context, atividadeEditada);
  }

  void mostrarErro(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tipo = atividadeEditada['tipo'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar atividade'),
        centerTitle: true,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (tipo == 'mamadeira') ...[
              const Text(
                'Editar mamadeira',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: quantidadeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantidade (ml)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_drink),
                ),
              ),
            ],

            if (tipo == 'sono') ...[
              const Text(
                'Editar sono',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              campoHorario(
                titulo: 'Início',
                valor: inicioController.text,
                onTap: editarInicio,
              ),

              campoHorario(
                titulo: 'Fim',
                valor: fimController.text,
                onTap: editarFim,
              ),
            ],

            if (tipo == 'alimentacao') ...[
              const Text(
                'Editar alimentação',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                initialValue: refeicao,
                decoration: const InputDecoration(
                  labelText: 'Refeição',
                  border: OutlineInputBorder(),
                ),
                items: [
                  'Café da manhã',
                  'Lanche',
                  'Almoço',
                  'Jantar',
                ].map((item) {
                  return DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (valor) {
                  if (valor != null) {
                    setState(() => refeicao = valor);
                  }
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: alimentoController,
                decoration: const InputDecoration(
                  labelText: 'Alimento',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            if (tipo == 'fralda') ...[
              const Text(
                'Editar fralda',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              DropdownButtonFormField<String>(
                initialValue: tipoFralda,
                decoration: const InputDecoration(
                  labelText: 'Tipo de fralda',
                  border: OutlineInputBorder(),
                ),
                items: [
                  'Molhada',
                  'Suja',
                  'Molhada e suja',
                ].map((item) {
                  return DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (valor) {
                  if (valor != null) {
                    setState(() => tipoFralda = valor);
                  }
                },
              ),
            ],

            if (tipo != 'sono') ...[
              const SizedBox(height: 16),

              campoHorario(
                titulo: 'Horário',
                valor: atividadeEditada['horario'] ?? '',
                onTap: editarHorarioGeral,
              ),
            ],

            const SizedBox(height: 16),

            TextFormField(
              controller: observacaoController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observações',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            FilledButton.icon(
              onPressed: salvarAlteracoes,
              icon: const Icon(Icons.save),
              label: const Text('Salvar alterações'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(
                  double.infinity,
                  55,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
