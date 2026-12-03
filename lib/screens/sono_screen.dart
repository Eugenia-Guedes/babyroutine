import 'package:flutter/material.dart';

class SonoScreen extends StatefulWidget {
  const SonoScreen({super.key});

  @override
  State<SonoScreen> createState() => _SonoScreenState();
}

class _SonoScreenState extends State<SonoScreen> {
  TimeOfDay inicio = TimeOfDay.now();
  TimeOfDay fim = TimeOfDay.now();

  final observacaoController = TextEditingController();

  @override
  void dispose() {
    observacaoController.dispose();
    super.dispose();
  }

  Future<void> escolherInicio() async {
    final horarioEscolhido = await showTimePicker(
      context: context,
      initialTime: inicio,
    );

    if (horarioEscolhido != null) {
      setState(() {
        inicio = horarioEscolhido;
      });
    }
  }

  Future<void> escolherFim() async {
    final horarioEscolhido = await showTimePicker(
      context: context,
      initialTime: fim,
    );

    if (horarioEscolhido != null) {
      setState(() {
        fim = horarioEscolhido;
      });
    }
  }

  int calcularDuracao() {
    final inicioMinutos = inicio.hour * 60 + inicio.minute;
    final fimMinutos = fim.hour * 60 + fim.minute;

    int duracao = fimMinutos - inicioMinutos;

    // Caso o sono atravesse a meia-noite
    if (duracao < 0) {
      duracao += 24 * 60;
    }

    return duracao;
  }

  String formatarDuracao() {
    final minutos = calcularDuracao();

    final horas = minutos ~/ 60;
    final minutosRestantes = minutos % 60;

    if (horas == 0) {
      return '$minutosRestantes min';
    }

    if (minutosRestantes == 0) {
      return '${horas}h';
    }

    return '${horas}h ${minutosRestantes}min';
  }

  void salvarSono() {
    final sono = <String, String>{
      'inicio': inicio.format(context),
      'fim': fim.format(context),
      'duracao': calcularDuracao().toString(),
      'observacao': observacaoController.text,
    };

    Navigator.pop(context, sono);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar sono'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(
                Icons.bedtime,
                size: 70,
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Início do sono',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bedtime_outlined),
              title: Text(
                inicio.format(context),
                style: const TextStyle(fontSize: 18),
              ),
              trailing: const Icon(Icons.edit),
              onTap: escolherInicio,
            ),

            const Divider(),

            const SizedBox(height: 15),

            const Text(
              'Fim do sono',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.wb_sunny_outlined),
              title: Text(
                fim.format(context),
                style: const TextStyle(fontSize: 18),
              ),
              trailing: const Icon(Icons.edit),
              onTap: escolherFim,
            ),

            const Divider(),

            const SizedBox(height: 25),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Duração',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      formatarDuracao(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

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
                hintText: 'Ex.: dormiu tranquilamente',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: salvarSono,
                icon: const Icon(Icons.save),
                label: const Text(
                  'Salvar sono',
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