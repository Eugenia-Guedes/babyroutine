
import 'package:flutter/material.dart';

class CalendarioScreen extends StatefulWidget {
  final String nomeBebe;

  final List<Map<String, String>> mamadeiras;
  final List<Map<String, String>> sonos;
  final List<Map<String, String>> alimentacoes;
  final List<Map<String, String>> fraldas;

  final Future<void> Function(Map<String, String>)
      onEditar;

  final Future<void> Function(Map<String, String>)
      onExcluir;

  const CalendarioScreen({
    super.key,
    required this.nomeBebe,
    required this.mamadeiras,
    required this.sonos,
    required this.alimentacoes,
    required this.fraldas,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  State<CalendarioScreen> createState() =>
      _CalendarioScreenState();
}

class _CalendarioScreenState
    extends State<CalendarioScreen> {
  late DateTime diaSelecionado;
  late DateTime mesExibido;

  bool processando = false;

  static const meses = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  @override
  void initState() {
    super.initState();

    final hoje = DateTime.now();

    diaSelecionado = DateTime(
      hoje.year,
      hoje.month,
      hoje.day,
    );

    mesExibido = DateTime(
      hoje.year,
      hoje.month,
    );
  }

  String chaveData(DateTime data) {
    return '${data.year}-'
        '${data.month.toString().padLeft(2, '0')}-'
        '${data.day.toString().padLeft(2, '0')}';
  }

  DateTime? interpretarData(String? texto) {
    if (texto == null) return null;

    final valor = texto.trim();

    // Formato principal: 2026-10-16
    final iso = DateTime.tryParse(valor);

    if (iso != null) {
      return DateTime(
        iso.year,
        iso.month,
        iso.day,
      );
    }

    // Compatibilidade com datas DD/MM/AAAA.
    final partes = valor.split('/');

    if (partes.length == 3) {
      final dia = int.tryParse(partes[0]);
      final mes = int.tryParse(partes[1]);
      final ano = int.tryParse(partes[2]);

      if (dia != null &&
          mes != null &&
          ano != null) {
        final data = DateTime(ano, mes, dia);

        if (data.year == ano &&
            data.month == mes &&
            data.day == dia) {
          return data;
        }
      }
    }

    return null;
  }

  bool mesmaData(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  List<Map<String, String>> get todasAtividades {
    return [
      ...widget.mamadeiras,
      ...widget.sonos,
      ...widget.alimentacoes,
      ...widget.fraldas,
    ];
  }

  List<Map<String, String>> atividadesDoDia(
    DateTime dia,
  ) {
    final atividades = todasAtividades.where((item) {
      final data = interpretarData(item['data']);

      return data != null && mesmaData(data, dia);
    }).toList();

    atividades.sort((a, b) {
      return minutosDaAtividade(b).compareTo(
        minutosDaAtividade(a),
      );
    });

    return atividades;
  }

  int minutosDaAtividade(
    Map<String, String> atividade,
  ) {
    final texto = atividade['tipo'] == 'sono'
        ? atividade['inicio']
        : atividade['horario'];

    if (texto == null) return -1;

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(am|pm)?$',
      caseSensitive: false,
    ).firstMatch(texto.trim());

    if (match == null) return -1;

    var hora = int.tryParse(match.group(1)!);
    final minuto = int.tryParse(match.group(2)!);
    final periodo = match.group(3)?.toLowerCase();

    if (hora == null ||
        minuto == null ||
        minuto > 59) {
      return -1;
    }

    if (periodo != null) {
      if (hora < 1 || hora > 12) return -1;

      hora %= 12;

      if (periodo == 'pm') {
        hora += 12;
      }
    } else if (hora > 23) {
      return -1;
    }

    return hora * 60 + minuto;
  }

  Set<String> get diasComRegistros {
    final datas = <String>{};

    for (final atividade in todasAtividades) {
      final data = interpretarData(
        atividade['data'],
      );

      if (data != null) {
        datas.add(chaveData(data));
      }
    }

    return datas;
  }

  void mudarMes(int quantidade) {
    setState(() {
      mesExibido = DateTime(
        mesExibido.year,
        mesExibido.month + quantidade,
      );
    });
  }

  Future<void> escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: diaSelecionado,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (data == null || !mounted) return;

    setState(() {
      diaSelecionado = data;

      mesExibido = DateTime(
        data.year,
        data.month,
      );
    });
  }

  Future<void> editar(
    Map<String, String> atividade,
  ) async {
    if (processando) return;

    setState(() => processando = true);

    try {
      await widget.onEditar(atividade);
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  Future<void> excluir(
    Map<String, String> atividade,
  ) async {
    if (processando) return;

    setState(() => processando = true);

    try {
      await widget.onExcluir(atividade);
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  Widget construirCalendario() {
    final primeiroDia = DateTime(
      mesExibido.year,
      mesExibido.month,
      1,
    );

    final quantidadeDias = DateTime(
      mesExibido.year,
      mesExibido.month + 1,
      0,
    ).day;

    // Segunda-feira = 0; domingo = 6.
    final espacosIniciais =
        primeiroDia.weekday - 1;

    final quantidadeCelulas =
        ((espacosIniciais + quantidadeDias + 6) ~/ 7) *
        7;

    final hoje = DateTime.now();
    final diasRegistrados = diasComRegistros;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mês anterior',
                onPressed: () => mudarMes(-1),
                icon: const Icon(
                  Icons.chevron_left,
                ),
              ),
              Expanded(
                child: Text(
                  '${meses[mesExibido.month - 1]} '
                  '${mesExibido.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Próximo mês',
                onPressed: () => mudarMes(1),
                icon: const Icon(
                  Icons.chevron_right,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Row(
            children: [
              _DiaSemana('Seg'),
              _DiaSemana('Ter'),
              _DiaSemana('Qua'),
              _DiaSemana('Qui'),
              _DiaSemana('Sex'),
              _DiaSemana('Sáb'),
              _DiaSemana('Dom'),
            ],
          ),

          const SizedBox(height: 8),

          GridView.builder(
            shrinkWrap: true,
            physics:
                const NeverScrollableScrollPhysics(),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.95,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: quantidadeCelulas,
            itemBuilder: (context, indice) {
              final numeroDia =
                  indice - espacosIniciais + 1;

              if (numeroDia < 1 ||
                  numeroDia > quantidadeDias) {
                return const SizedBox.shrink();
              }

              final data = DateTime(
                mesExibido.year,
                mesExibido.month,
                numeroDia,
              );

              final selecionado =
                  mesmaData(data, diaSelecionado);

              final ehHoje = mesmaData(
                data,
                hoje,
              );

              final possuiRegistros =
                  diasRegistrados.contains(
                chaveData(data),
              );

              return InkWell(
                onTap: () {
                  setState(() {
                    diaSelecionado = data;
                  });
                },
                borderRadius:
                    BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: selecionado
                        ? const Color(0xFF9C5368)
                        : ehHoje
                            ? const Color(0xFFF9DFE6)
                            : Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(12),
                    border: ehHoje && !selecionado
                        ? Border.all(
                            color: const Color(
                              0xFFE7A6B8,
                            ),
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,
                    children: [
                      Text(
                        '$numeroDia',
                        style: TextStyle(
                          fontWeight: selecionado ||
                                  ehHoje
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: selecionado
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (possuiRegistros)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: selecionado
                                ? Colors.white
                                : const Color(
                                    0xFF9C5368,
                                  ),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          const Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Icon(
                Icons.circle,
                size: 8,
                color: Color(0xFF9C5368),
              ),
              SizedBox(width: 6),
              Text(
                'Dia com atividades registradas',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget construirAtividade(
    Map<String, String> atividade,
  ) {
    final tipo = atividade['tipo'] ?? '';

    IconData icone;
    Color cor;
    String titulo;
    String descricao;
    String horario;

    switch (tipo) {
      case 'mamadeira':
        icone = Icons.local_drink;
        cor = const Color(0xFFC76B55);
        titulo = 'Mamadeira';
        descricao =
            '${atividade['quantidade'] ?? '0'} ml';
        horario = atividade['horario'] ?? '';
        break;

      case 'sono':
        icone = Icons.bedtime_outlined;
        cor = const Color(0xFF7168B3);
        titulo = 'Sono';

        final duracao = int.tryParse(
              atividade['duracao'] ?? '',
            ) ??
            0;

        final horas = duracao ~/ 60;
        final minutos = duracao % 60;

        descricao = horas > 0
            ? '${horas}h ${minutos}min'
            : '${minutos}min';

        horario =
            '${atividade['inicio'] ?? ''} – '
            '${atividade['fim'] ?? ''}';
        break;

      case 'alimentacao':
        icone = Icons.restaurant;
        cor = const Color(0xFF5E8C65);
        titulo = 'Alimentação';
        descricao =
            '${atividade['refeicao'] ?? 'Refeição'}: '
            '${atividade['alimento'] ?? ''}';
        horario = atividade['horario'] ?? '';
        break;

      case 'fralda':
        icone = Icons.baby_changing_station;
        cor = const Color(0xFF56849A);
        titulo = 'Fralda';
        descricao =
            atividade['tipoFralda'] ?? 'Troca';
        horario = atividade['horario'] ?? '';
        break;

      default:
        icone = Icons.event_note;
        cor = Colors.grey;
        titulo = 'Atividade';
        descricao = '';
        horario = '';
    }

    final observacao =
        atividade['observacao']?.trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor:
                cor.withValues(alpha: 0.12),
            child: Icon(
              icone,
              color: cor,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(descricao),
                const SizedBox(height: 3),
                Text(
                  horario,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                if (observacao.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    observacao,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),

          IconButton(
            tooltip: 'Editar',
            onPressed: processando
                ? null
                : () => editar(atividade),
            icon: const Icon(
              Icons.edit_outlined,
              size: 20,
            ),
          ),

          IconButton(
            tooltip: 'Excluir',
            onPressed: processando
                ? null
                : () => excluir(atividade),
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final atividades =
        atividadesDoDia(diaSelecionado);

    final quantidadeMamadeiras = atividades
        .where((item) => item['tipo'] == 'mamadeira')
        .length;

    final quantidadeSonos = atividades
        .where((item) => item['tipo'] == 'sono')
        .length;

    final quantidadeAlimentacoes = atividades
        .where((item) => item['tipo'] == 'alimentacao')
        .length;

    final quantidadeFraldas = atividades
        .where((item) => item['tipo'] == 'fralda')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Escolher data',
            onPressed: escolherData,
            icon: const Icon(
              Icons.date_range_outlined,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 700,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Atividades de ${widget.nomeBebe}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Selecione um dia para consultar '
                  'os registros.',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 20),

                construirCalendario(),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${diaSelecionado.day} de '
                        '${meses[diaSelecionado.month - 1]} '
                        'de ${diaSelecionado.year}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${atividades.length} registros',
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      label: Text(
                        '$quantidadeMamadeiras mamadas',
                      ),
                    ),
                    Chip(
                      label: Text(
                        '$quantidadeSonos sonos',
                      ),
                    ),
                    Chip(
                      label: Text(
                        '$quantidadeAlimentacoes refeições',
                      ),
                    ),
                    Chip(
                      label: Text(
                        '$quantidadeFraldas fraldas',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                if (atividades.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(18),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.event_busy_outlined,
                          size: 40,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Nenhuma atividade registrada '
                          'neste dia.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...atividades.map(
                    construirAtividade,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DiaSemana extends StatelessWidget {
  final String texto;

  const _DiaSemana(this.texto);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
}
