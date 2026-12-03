
import 'package:flutter/material.dart';

import 'editar_atividade_screen.dart';

class HistoricoScreen extends StatefulWidget {
  final List<Map<String, String>> mamadeiras;
  final List<Map<String, String>> sonos;
  final List<Map<String, String>> alimentacoes;
  final List<Map<String, String>> fraldas;

  final Future<void> Function() onDadosAlterados;

  const HistoricoScreen({
    super.key,
    required this.mamadeiras,
    required this.sonos,
    required this.alimentacoes,
    required this.fraldas,
    required this.onDadosAlterados,
  });

  @override
  State<HistoricoScreen> createState() =>
      _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  String filtroTipo = 'todos';
  DateTime? filtroData;

  String formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');

    return '$dia/$mes/${data.year}';
  }

  String formatarDataRegistro(String? data) {
    if (data == null || data.isEmpty) {
      return 'Data não informada';
    }

    final convertida = DateTime.tryParse(data);

    if (convertida == null) return data;

    return formatarData(convertida);
  }

  String formatarDuracao(String? duracao) {
    final total = int.tryParse(duracao ?? '0') ?? 0;
    final horas = total ~/ 60;
    final minutos = total % 60;

    if (horas == 0) return '${minutos}min';
    if (minutos == 0) return '${horas}h';

    return '${horas}h ${minutos}min';
  }

  DateTime? dataDaAtividade(Map<String, String> atividade) {
    return DateTime.tryParse(atividade['data'] ?? '');
  }

  int minutosDoHorario(String? horario) {
    if (horario == null) return -1;

    final correspondencia =
        RegExp(r'(\d{1,2}):(\d{2})').firstMatch(horario);

    if (correspondencia == null) return -1;

    final hora = int.tryParse(correspondencia.group(1)!);
    final minuto = int.tryParse(correspondencia.group(2)!);

    if (hora == null ||
        minuto == null ||
        hora > 23 ||
        minuto > 59) {
      return -1;
    }

    return hora * 60 + minuto;
  }

  int horarioDaAtividade(Map<String, String> atividade) {
    if (atividade['tipo'] == 'sono') {
      return minutosDoHorario(atividade['inicio']);
    }

    return minutosDoHorario(atividade['horario']);
  }

  List<Map<String, String>> get atividadesFiltradas {
    final todas = <Map<String, String>>[
      ...widget.mamadeiras,
      ...widget.sonos,
      ...widget.alimentacoes,
      ...widget.fraldas,
    ];

    final filtradas = todas.where((atividade) {
      final correspondeTipo =
          filtroTipo == 'todos' ||
          atividade['tipo'] == filtroTipo;

      bool correspondeData = true;

      if (filtroData != null) {
        final dataRegistro = dataDaAtividade(atividade);

        correspondeData = dataRegistro != null &&
            dataRegistro.year == filtroData!.year &&
            dataRegistro.month == filtroData!.month &&
            dataRegistro.day == filtroData!.day;
      }

      return correspondeTipo && correspondeData;
    }).toList();

    filtradas.sort((a, b) {
      final dataA = a['data'] ?? '';
      final dataB = b['data'] ?? '';

      final comparacaoData = dataB.compareTo(dataA);

      if (comparacaoData != 0) {
        return comparacaoData;
      }

      return horarioDaAtividade(b)
          .compareTo(horarioDaAtividade(a));
    });

    return filtradas;
  }

  Future<void> escolherData() async {
    final dataEscolhida = await showDatePicker(
      context: context,
      initialDate: filtroData ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (dataEscolhida != null) {
      setState(() {
        filtroData = dataEscolhida;
      });
    }
  }

  Future<void> editarAtividade(
    Map<String, String> atividade,
  ) async {
    final resultado =
        await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (context) => EditarAtividadeScreen(
          atividade: atividade,
        ),
      ),
    );

    if (resultado == null || !mounted) return;

    setState(() {
      atividade
        ..clear()
        ..addAll(resultado);
    });

    await widget.onDadosAlterados();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registro atualizado com sucesso!'),
      ),
    );
  }

  Future<void> excluirAtividade(
    Map<String, String> atividade,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: const Text(
          'Deseja realmente excluir esta atividade?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() {
      switch (atividade['tipo']) {
        case 'mamadeira':
          widget.mamadeiras.remove(atividade);
          break;
        case 'sono':
          widget.sonos.remove(atividade);
          break;
        case 'alimentacao':
          widget.alimentacoes.remove(atividade);
          break;
        case 'fralda':
          widget.fraldas.remove(atividade);
          break;
      }
    });

    await widget.onDadosAlterados();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registro excluído com sucesso!'),
      ),
    );
  }

  Widget criarCard(Map<String, String> atividade) {
    final tipo = atividade['tipo'];

    IconData icone;
    String titulo;
    String descricao;
    Color cor;

    switch (tipo) {
      case 'mamadeira':
        icone = Icons.local_drink;
        titulo = 'Mamadeira';
        cor = const Color(0xFFC76B55);
        descricao =
            '${atividade['quantidade'] ?? '0'} ml • '
            '${atividade['horario'] ?? ''}';
        break;

      case 'sono':
        icone = Icons.bedtime;
        titulo = 'Sono';
        cor = const Color(0xFF7168B3);
        descricao =
            '${atividade['inicio'] ?? ''} → '
            '${atividade['fim'] ?? ''}\n'
            'Duração: ${formatarDuracao(atividade['duracao'])}';
        break;

      case 'alimentacao':
        icone = Icons.restaurant;
        titulo = atividade['refeicao'] ?? 'Alimentação';
        cor = const Color(0xFF5E8C65);
        descricao =
            '${atividade['alimento'] ?? ''} • '
            '${atividade['horario'] ?? ''}';
        break;

      case 'fralda':
        icone = Icons.baby_changing_station;
        titulo = 'Troca de fralda';
        cor = const Color(0xFF56849A);
        descricao =
            '${atividade['tipoFralda'] ?? ''} • '
            '${atividade['horario'] ?? ''}';
        break;

      default:
        icone = Icons.event_note;
        titulo = 'Atividade';
        descricao = '';
        cor = Colors.grey;
    }

    final observacao = atividade['observacao'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: cor.withValues(alpha: 0.15),
              child: Icon(icone, color: cor),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(descricao),

                  const SizedBox(height: 5),

                  Text(
                    formatarDataRegistro(atividade['data']),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  if (observacao.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('Obs.: $observacao'),
                  ],
                ],
              ),
            ),

            Column(
              children: [
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Colors.blueGrey,
                  ),
                  onPressed: () => editarAtividade(atividade),
                ),

                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => excluirAtividade(atividade),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget construirFiltros() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Filtrar atividades',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        DropdownButtonFormField<String>(
          initialValue: filtroTipo,
          decoration: const InputDecoration(
            labelText: 'Tipo de atividade',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.filter_list),
          ),
          items: const [
            DropdownMenuItem(
              value: 'todos',
              child: Text('Todas as atividades'),
            ),
            DropdownMenuItem(
              value: 'mamadeira',
              child: Text('Mamadeiras'),
            ),
            DropdownMenuItem(
              value: 'sono',
              child: Text('Sono'),
            ),
            DropdownMenuItem(
              value: 'alimentacao',
              child: Text('Alimentação'),
            ),
            DropdownMenuItem(
              value: 'fralda',
              child: Text('Fraldas'),
            ),
          ],
          onChanged: (valor) {
            if (valor != null) {
              setState(() {
                filtroTipo = valor;
              });
            }
          },
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: escolherData,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  filtroData == null
                      ? 'Selecionar data'
                      : formatarData(filtroData!),
                ),
              ),
            ),

            if (filtroData != null)
              IconButton(
                tooltip: 'Limpar data',
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    filtroData = null;
                  });
                },
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = atividadesFiltradas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: construirFiltros(),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${lista.length} registro(s) encontrado(s)',
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),
          ),

          Expanded(
            child: lista.isEmpty
                ? const Center(
                    child: Text(
                      'Nenhuma atividade encontrada.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: lista.length,
                    itemBuilder: (context, index) {
                      return criarCard(lista[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}