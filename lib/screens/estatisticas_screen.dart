
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class EstatisticasScreen extends StatefulWidget {
  final List<Map<String, String>> mamadeiras;
  final List<Map<String, String>> sonos;
  final List<Map<String, String>> fraldas;
  final List<Map<String, String>> alimentacoes;

  const EstatisticasScreen({
    super.key,
    required this.mamadeiras,
    required this.sonos,
    required this.fraldas,
    this.alimentacoes = const [],
  });

  @override
  State<EstatisticasScreen> createState() =>
      _EstatisticasScreenState();
}

class _EstatisticasScreenState
    extends State<EstatisticasScreen> {
  int periodo = 7;

  static const corMamadeira = Color(0xFFC76B55);
  static const corSono = Color(0xFF7168B3);
  static const corFralda = Color(0xFF56849A);
  static const corAlimentacao = Color(0xFF5E8C65);

  String formatarData(DateTime data) {
    return '${data.year}-'
        '${data.month.toString().padLeft(2, '0')}-'
        '${data.day.toString().padLeft(2, '0')}';
  }

  List<DateTime> get diasDoPeriodo {
    final agora = DateTime.now();
    final hoje = DateTime(
      agora.year,
      agora.month,
      agora.day,
    );

    return List.generate(
      periodo,
      (index) => hoje.subtract(
        Duration(days: periodo - 1 - index),
      ),
    );
  }

  double totalLeiteDia(DateTime data) {
    final chave = formatarData(data);

    double total = 0;

    for (final item in widget.mamadeiras) {
      if (item['data'] != chave) continue;

      total += double.tryParse(
            (item['quantidade'] ?? '0')
                .replaceAll(',', '.'),
          ) ??
          0;
    }

    return total;
  }

  int totalSonoDia(DateTime data) {
    final chave = formatarData(data);
    int total = 0;

    for (final item in widget.sonos) {
      if (item['data'] != chave) continue;

      total += int.tryParse(
            item['duracao'] ?? '0',
          ) ??
          0;
    }

    return total;
  }

  int contarRegistros(
    List<Map<String, String>> registros,
    DateTime data,
  ) {
    final chave = formatarData(data);

    return registros.where(
      (item) => item['data'] == chave,
    ).length;
  }

  String formatarNumero(double valor) {
    if (valor == valor.roundToDouble()) {
      return valor.toInt().toString();
    }

    return valor.toStringAsFixed(1)
        .replaceAll('.', ',');
  }

  String formatarMinutos(int minutos) {
    final horas = minutos ~/ 60;
    final resto = minutos % 60;

    if (horas == 0) return '${resto}min';
    if (resto == 0) return '${horas}h';

    return '${horas}h ${resto}min';
  }

  Widget criarResumo({
    required String titulo,
    required String valor,
    required String media,
    required IconData icone,
    required Color cor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: cor, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            media,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget criarGrafico({
    required String titulo,
    required String unidade,
    required List<DateTime> dias,
    required List<double> valores,
    required Color cor,
    required bool horas,
  }) {
    final maiorValor = valores.fold<double>(
      0,
      (maior, valor) =>
          valor > maior ? valor : maior,
    );

    final maximoGrafico =
        maiorValor <= 0 ? 10.0 : maiorValor * 1.25;

    final larguraBarra =
        periodo == 7 ? 22.0 : 10.0;

    final larguraGrafico =
        periodo == 7 ? 320.0 : 750.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              unidade,
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Toque em uma barra para ver o valor.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 22),

            SizedBox(
              height: 240,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: periodo == 7
                          ? constraints.maxWidth
                          : larguraGrafico,
                      child: BarChart(
                        BarChartData(
                          alignment:
                              BarChartAlignment.spaceAround,
                          minY: 0,
                          maxY: maximoGrafico,

                          gridData: const FlGridData(
                            show: false,
                          ),

                          borderData: FlBorderData(
                            show: false,
                          ),

                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                              ),
                            ),

                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                              ),
                            ),

                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                              ),
                            ),

                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 34,
                                getTitlesWidget:
                                    (value, meta) {
                                  final index =
                                      value.toInt();

                                  if (index < 0 ||
                                      index >= dias.length) {
                                    return const SizedBox();
                                  }

                                  if (periodo == 30 &&
                                      index % 3 != 0 &&
                                      index != 29) {
                                    return const SizedBox();
                                  }

                                  final data = dias[index];

                                  return SideTitleWidget(
                                    meta: meta,
                                    child: Text(
                                      '${data.day}/${data.month}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData:
                                BarTouchTooltipData(
                              getTooltipItem: (
                                group,
                                groupIndex,
                                rod,
                                rodIndex,
                              ) {
                                final data = dias[group.x];

                                final valor = horas
                                    ? '${formatarNumero(rod.toY)} h'
                                    : '${formatarNumero(rod.toY)} $unidade';

                                return BarTooltipItem(
                                  '${data.day}/${data.month}\n$valor',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                );
                              },
                            ),
                          ),

                          barGroups: List.generate(
                            valores.length,
                            (index) {
                              return BarChartGroupData(
                                x: index,
                                barRods: [
                                  BarChartRodData(
                                    toY: valores[index],
                                    width: larguraBarra,
                                    color: cor,
                                    borderRadius:
                                        BorderRadius.circular(
                                      5,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dias = diasDoPeriodo;

    final leitePorDia = dias.map(
      totalLeiteDia,
    ).toList();

    final sonoMinutosPorDia = dias.map(
      totalSonoDia,
    ).toList();

    final sonoHorasPorDia = sonoMinutosPorDia
        .map((minutos) => minutos / 60.0)
        .toList();

    final fraldasPorDia = dias.map(
      (dia) => contarRegistros(
        widget.fraldas,
        dia,
      ).toDouble(),
    ).toList();

    final alimentacoesPorDia = dias.map(
      (dia) => contarRegistros(
        widget.alimentacoes,
        dia,
      ).toDouble(),
    ).toList();

    final totalLeite = leitePorDia.fold<double>(
      0,
      (soma, valor) => soma + valor,
    );

    final totalSono = sonoMinutosPorDia.fold<int>(
      0,
      (soma, valor) => soma + valor,
    );

    final totalFraldas = fraldasPorDia.fold<double>(
      0,
      (soma, valor) => soma + valor,
    );

    final totalAlimentacoes =
        alimentacoesPorDia.fold<double>(
      0,
      (soma, valor) => soma + valor,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estatísticas'),
        centerTitle: true,
      ),

      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Evolução da rotina',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Acompanhe os registros do bebê '
            'ao longo do tempo.',
            style: TextStyle(
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 24),

          SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 7,
                label: Text('7 dias'),
                icon: Icon(Icons.date_range),
              ),
              ButtonSegment(
                value: 30,
                label: Text('30 dias'),
                icon: Icon(Icons.calendar_month),
              ),
            ],
            selected: {periodo},
            onSelectionChanged: (selecionado) {
              setState(() {
                periodo = selecionado.first;
              });
            },
          ),

          const SizedBox(height: 24),

          Text(
            'Resumo dos últimos $periodo dias',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 14),

          GridView.count(
            shrinkWrap: true,
            physics:
                const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              criarResumo(
                titulo: 'Mamadeiras',
                valor:
                    '${formatarNumero(totalLeite)} ml',
                media:
                    '${formatarNumero(totalLeite / periodo)} ml/dia',
                icone: Icons.local_drink,
                cor: corMamadeira,
              ),
              criarResumo(
                titulo: 'Sono',
                valor: formatarMinutos(totalSono),
                media:
                    '${formatarNumero(totalSono / periodo / 60)} h/dia',
                icone: Icons.bedtime_outlined,
                cor: corSono,
              ),
              criarResumo(
                titulo: 'Fraldas',
                valor:
                    '${totalFraldas.toInt()} trocas',
                media:
                    '${formatarNumero(totalFraldas / periodo)} por dia',
                icone: Icons.baby_changing_station,
                cor: corFralda,
              ),
              criarResumo(
                titulo: 'Alimentação',
                valor:
                    '${totalAlimentacoes.toInt()} refeições',
                media:
                    '${formatarNumero(totalAlimentacoes / periodo)} por dia',
                icone: Icons.restaurant,
                cor: corAlimentacao,
              ),
            ],
          ),

          const SizedBox(height: 28),

          criarGrafico(
            titulo: 'Mamadeiras',
            unidade: 'ml',
            dias: dias,
            valores: leitePorDia,
            cor: corMamadeira,
            horas: false,
          ),

          criarGrafico(
            titulo: 'Sono',
            unidade: 'horas',
            dias: dias,
            valores: sonoHorasPorDia,
            cor: corSono,
            horas: true,
          ),

          criarGrafico(
            titulo: 'Fraldas',
            unidade: 'trocas',
            dias: dias,
            valores: fraldasPorDia,
            cor: corFralda,
            horas: false,
          ),

          criarGrafico(
            titulo: 'Alimentação',
            unidade: 'refeições',
            dias: dias,
            valores: alimentacoesPorDia,
            cor: corAlimentacao,
            horas: false,
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }
}
