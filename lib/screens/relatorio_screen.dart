
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';

class RelatorioScreen extends StatefulWidget {
  final List<Map<String, String>> mamadeiras;
  final List<Map<String, String>> sonos;
  final List<Map<String, String>> alimentacoes;
  final List<Map<String, String>> fraldas;

  const RelatorioScreen({
    super.key,
    required this.mamadeiras,
    required this.sonos,
    required this.alimentacoes,
    required this.fraldas,
  });

  @override
  State<RelatorioScreen> createState() =>
      _RelatorioScreenState();
}

class _RelatorioScreenState extends State<RelatorioScreen> {
  bool exportando = false;

  String formatarData(DateTime data) {
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');

    return '${data.year}-$mes-$dia';
  }

  List<DateTime> get ultimosSeteDias {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);

    return List.generate(
      7,
      (indice) => hoje.subtract(
        Duration(days: 6 - indice),
      ),
    );
  }

  bool estaNaSemana(Map<String, String> atividade) {
    final data = atividade['data'];

    return ultimosSeteDias.any(
      (dia) => formatarData(dia) == data,
    );
  }

  List<Map<String, String>> get mamadeirasSemana =>
      widget.mamadeiras.where(estaNaSemana).toList();

  List<Map<String, String>> get sonosSemana =>
      widget.sonos.where(estaNaSemana).toList();

  List<Map<String, String>> get alimentacoesSemana =>
      widget.alimentacoes.where(estaNaSemana).toList();

  List<Map<String, String>> get fraldasSemana =>
      widget.fraldas.where(estaNaSemana).toList();

  int get totalLeite {
    return mamadeirasSemana.fold<int>(
      0,
      (total, atividade) =>
          total +
          (int.tryParse(atividade['quantidade'] ?? '0') ?? 0),
    );
  }

  int get totalSonoMinutos {
    return sonosSemana.fold<int>(
      0,
      (total, atividade) =>
          total +
          (int.tryParse(atividade['duracao'] ?? '0') ?? 0),
    );
  }

  String formatarMinutos(int total) {
    final horas = total ~/ 60;
    final minutos = total % 60;

    if (horas == 0) return '${minutos}min';
    if (minutos == 0) return '${horas}h';

    return '${horas}h ${minutos}min';
  }

  String formatarMedia(double valor) {
    return valor.toStringAsFixed(1).replaceAll('.', ',');
  }

  String escaparCSV(String? valor) {
    final texto = (valor ?? '').replaceAll('"', '""');

    return '"$texto"';
  }

  String gerarCSV() {
    final atividades = <Map<String, String>>[
      ...widget.mamadeiras,
      ...widget.sonos,
      ...widget.alimentacoes,
      ...widget.fraldas,
    ].where(estaNaSemana).toList();

    atividades.sort((a, b) {
      final comparacaoData =
          (a['data'] ?? '').compareTo(b['data'] ?? '');

      if (comparacaoData != 0) return comparacaoData;

      final horarioA = a['horario'] ?? a['inicio'] ?? '';
      final horarioB = b['horario'] ?? b['inicio'] ?? '';

      return horarioA.compareTo(horarioB);
    });

    final linhas = <String>[
      [
        'Data',
        'Tipo',
        'Horário',
        'Quantidade (ml)',
        'Início do sono',
        'Fim do sono',
        'Duração do sono (min)',
        'Refeição',
        'Alimento',
        'Tipo de fralda',
        'Observação',
      ].map(escaparCSV).join(';'),
    ];

    for (final atividade in atividades) {
      final campos = [
        atividade['data'],
        atividade['tipo'],
        atividade['horario'],
        atividade['quantidade'],
        atividade['inicio'],
        atividade['fim'],
        atividade['duracao'],
        atividade['refeicao'],
        atividade['alimento'],
        atividade['tipoFralda'],
        atividade['observacao'],
      ];

      linhas.add(campos.map(escaparCSV).join(';'));
    }

    // BOM UTF-8 para facilitar abertura no Excel.
    return '\uFEFF${linhas.join('\r\n')}\r\n';
  }

  Future<void> exportarCSV() async {
    if (exportando) return;

    setState(() {
      exportando = true;
    });

    try {
      final conteudo = gerarCSV();

      final bytes = Uint8List.fromList(
        utf8.encode(conteudo),
      );

      await FileSaver.instance.saveFile(
        name: 'babyroutine_relatorio_${formatarData(DateTime.now())}',
        bytes: bytes,
        fileExtension: 'csv',
        mimeType: MimeType.csv,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Exportação solicitada. Verifique os downloads do navegador.',
          ),
        ),
      );
    } catch (erro) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar CSV: $erro'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          exportando = false;
        });
      }
    }
  }

  Widget criarIndicador({
    required IconData icone,
    required String titulo,
    required String valor,
    required String descricao,
    required Color cor,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: cor.withValues(alpha: 0.15),
              child: Icon(icone, color: cor),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    valor,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    descricao,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaLeite = totalLeite / 7;
    final mediaSono = totalSonoMinutos / 7;
    final mediaFraldas = fraldasSemana.length / 7;
    final mediaAlimentacoes = alimentacoesSemana.length / 7;

    final dias = ultimosSeteDias;

    final inicio = dias.first;
    final fim = dias.last;

    final totalRegistros =
        mamadeirasSemana.length +
        sonosSemana.length +
        alimentacoesSemana.length +
        fraldasSemana.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatório semanal'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Resumo da semana',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${formatarData(inicio)} até ${formatarData(fim)}',
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 24),

          criarIndicador(
            icone: Icons.local_drink,
            titulo: 'Média diária de leite',
            valor: '${formatarMedia(mediaLeite)} ml',
            descricao: '$totalLeite ml nos últimos 7 dias',
            cor: const Color(0xFFC76B55),
          ),

          criarIndicador(
            icone: Icons.bedtime_outlined,
            titulo: 'Média diária de sono',
            valor: formatarMinutos(mediaSono.round()),
            descricao:
                '${formatarMinutos(totalSonoMinutos)} registrados na semana',
            cor: const Color(0xFF7168B3),
          ),

          criarIndicador(
            icone: Icons.baby_changing_station,
            titulo: 'Média diária de fraldas',
            valor: formatarMedia(mediaFraldas),
            descricao:
                '${fraldasSemana.length} trocas na semana',
            cor: const Color(0xFF56849A),
          ),

          criarIndicador(
            icone: Icons.restaurant,
            titulo: 'Média diária de alimentação',
            valor: formatarMedia(mediaAlimentacoes),
            descricao:
                '${alimentacoesSemana.length} refeições na semana',
            cor: const Color(0xFF5E8C65),
          ),

          const SizedBox(height: 12),

          Text(
            '$totalRegistros registros encontrados no período.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: exportando ? null : exportarCSV,
            icon: exportando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.download),
            label: Text(
              exportando
                  ? 'Exportando...'
                  : 'Exportar registros em CSV',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(
                double.infinity,
                55,
              ),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'As médias consideram os sete dias corridos, '
            'incluindo dias sem registros. '
            'A exportação contém as atividades desse período.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}
