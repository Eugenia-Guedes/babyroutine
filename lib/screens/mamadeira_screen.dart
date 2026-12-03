import 'package:flutter/material.dart';

class MamadeiraScreen extends StatefulWidget {
  const MamadeiraScreen({super.key});

  @override
  State<MamadeiraScreen> createState() => _MamadeiraScreenState();
}

class _MamadeiraScreenState extends State<MamadeiraScreen> {
  final _formKey = GlobalKey<FormState>();

  final quantidadeController = TextEditingController();
  final observacaoController = TextEditingController();

  TimeOfDay horario = TimeOfDay.now();

  @override
  void dispose() {
    quantidadeController.dispose();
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

  void salvarMamadeira() {
    if (_formKey.currentState!.validate()) {
      final mamadeira = {
        'quantidade': quantidadeController.text,
        'horario': horario.format(context),
        'observacao': observacaoController.text,
     };

      Navigator.pop(context, mamadeira);
    }
 }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova mamadeira'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Icon(
                  Icons.local_drink,
                  size: 70,
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Quantidade',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              TextFormField(
                controller: quantidadeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantidade em ml',
                  hintText: 'Ex.: 150',
                  suffixText: 'ml',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Informe a quantidade';
                  }

                  if (double.tryParse(value) == null) {
                    return 'Digite uma quantidade válida';
                  }

                  return null;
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

              const SizedBox(height: 8),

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

              TextFormField(
                controller: observacaoController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Ex.: tomou toda a mamadeira',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: salvarMamadeira,
                  icon: const Icon(Icons.save),
                  label: const Text(
                    'Salvar mamadeira',
                    style: TextStyle(fontSize: 17),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}