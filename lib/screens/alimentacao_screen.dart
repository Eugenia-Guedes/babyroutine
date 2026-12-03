import 'package:flutter/material.dart';

class AlimentacaoScreen extends StatefulWidget {
  const AlimentacaoScreen({super.key});

  @override
  State<AlimentacaoScreen> createState() => _AlimentacaoScreenState();
}

class _AlimentacaoScreenState extends State<AlimentacaoScreen> {
  final alimentoController = TextEditingController();
  final observacaoController = TextEditingController();

  TimeOfDay horario = TimeOfDay.now();

  String tipoRefeicao = 'Café da manhã';

  final List<String> tiposRefeicao = [
    'Café da manhã',
    'Lanche',
    'Almoço',
    'Jantar',
  ];

  @override
  void dispose() {
    alimentoController.dispose();
    observacaoController.dispose();
    super.dispose();
  }

  Future<void> escolherHorario() async {
    final novoHorario = await showTimePicker(
      context: context,
      initialTime: horario,
    );

    if (novoHorario != null) {
      setState(() {
        horario = novoHorario;
      });
    }
  }

  void salvarAlimentacao() {
    if (alimentoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe o alimento oferecido.'),
        ),
      );

      return;
    }

    final alimentacao = <String, String>{
      'refeicao': tipoRefeicao,
      'alimento': alimentoController.text.trim(),
      'horario': horario.format(context),
      'observacao': observacaoController.text.trim(),
    };

    Navigator.pop(context, alimentacao);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar alimentação'),
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(
                Icons.restaurant,
                size: 70,
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Tipo de refeição',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: tipoRefeicao,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: tiposRefeicao.map((tipo) {
                return DropdownMenuItem(
                  value: tipo,
                  child: Text(tipo),
                );
              }).toList(),
              onChanged: (novoTipo) {
                if (novoTipo != null) {
                  setState(() {
                    tipoRefeicao = novoTipo;
                  });
                }
              },
            ),

            const SizedBox(height: 25),

            const Text(
              'Alimento oferecido',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: alimentoController,
              decoration: const InputDecoration(
                hintText: 'Ex.: banana, mamão, arroz...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Horário',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: Text(
                horario.format(context),
                style: const TextStyle(fontSize: 18),
              ),
              trailing: const Icon(Icons.edit),
              onTap: escolherHorario,
            ),

            const SizedBox(height: 20),

            const Text(
              'Observação',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: observacaoController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Ex.: comeu bem, recusou parte da refeição...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: salvarAlimentacao,
                icon: const Icon(Icons.save),
                label: const Text(
                  'Salvar alimentação',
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