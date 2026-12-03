import 'package:flutter/material.dart';

class FraldaScreen extends StatefulWidget {
  const FraldaScreen({super.key});

  @override
  State<FraldaScreen> createState() => _FraldaScreenState();
}

class _FraldaScreenState extends State<FraldaScreen> {
  TimeOfDay horario = TimeOfDay.now();

  String tipoFralda = 'Molhada';

  final observacaoController = TextEditingController();

  final List<String> tiposFralda = [
    'Molhada',
    'Suja',
    'Molhada e suja',
  ];

  @override
  void dispose() {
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

  void salvarFralda() {
    final fralda = <String, String>{
      'tipoFralda': tipoFralda,
      'horario': horario.format(context),
      'observacao': observacaoController.text.trim(),
    };

    Navigator.pop(context, fralda);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar fralda'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(
                Icons.baby_changing_station,
                size: 70,
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Tipo de fralda',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              initialValue: tipoFralda,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: tiposFralda.map((tipo) {
                return DropdownMenuItem(
                  value: tipo,
                  child: Text(tipo),
                );
              }).toList(),
              onChanged: (novoTipo) {
                if (novoTipo != null) {
                  setState(() {
                    tipoFralda = novoTipo;
                  });
                }
              },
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
                hintText: 'Ex.: troca após o banho',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: salvarFralda,
                icon: const Icon(Icons.save),
                label: const Text(
                  'Salvar fralda',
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