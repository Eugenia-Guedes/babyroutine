import 'dart:typed_data';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';

import 'screens/registro_screen.dart';
import 'screens/historico_screen.dart';
import 'screens/perfil_bebe_screen.dart';
import 'screens/estatisticas_screen.dart';
import 'screens/relatorio_screen.dart';
import 'screens/backup_screen.dart';
import 'screens/selecionar_bebe_screen.dart';
import 'screens/calendario_screen.dart';

import 'services/bebes_storage.dart';
import 'services/foto_bebe_storage.dart';

void main() {
  runApp(const BabyRoutineApp());
}

class BabyRoutineApp extends StatelessWidget {
  const BabyRoutineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BabyRoutine',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB9778F),
          brightness: Brightness.light,
          surface: const Color(0xFFFFFCFD),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF8FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFF8FA),
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(color: Color(0xFF513A46), fontSize: 21, fontWeight: FontWeight.w700),
          iconTheme: IconThemeData(color: Color(0xFF745362)),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String nomeBebe = '';
  DateTime? nascimentoBebe;
  String? bebeSelecionadoId;
  Uint8List? fotoBebe;

  List<Map<String, String>> perfisBebes = [];

  final List<Map<String, String>> mamadeiras = [];
  final List<Map<String, String>> sonos = [];
  final List<Map<String, String>> alimentacoes = [];
  final List<Map<String, String>> fraldas = [];

  bool carregando = true;
  bool operacaoEmAndamento = false;
  int abaSelecionada = 0;

  // O início do sono é persistido por bebê, inclusive após fechar o app.
  DateTime? inicioSonoAtivo;
  Timer? atualizadorSono;
  bool operacaoSonoEmAndamento = false;

  String chaveSonoAtivo(String id) => 'babyroutine_sono_ativo_$id';

  @override
  void dispose() {
    atualizadorSono?.cancel();
    super.dispose();
  }

  void atualizarRelogioSono() {
    atualizadorSono?.cancel();
    if (inicioSonoAtivo != null) {
      atualizadorSono = Timer.periodic(
        const Duration(seconds: 30),
        (_) { if (mounted) setState(() {}); },
      );
    }
  }

  Future<void> iniciarSonoRapido() async {
    final id = bebeSelecionadoId;
    if (id == null || carregando || operacaoEmAndamento ||
        operacaoSonoEmAndamento || inicioSonoAtivo != null) {
      return;
    }
    setState(() => operacaoSonoEmAndamento = true);
    final inicio = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        chaveSonoAtivo(id), inicio.toIso8601String(),
      );
      if (!ok) throw StateError('Não foi possível guardar o início do sono.');
      if (!mounted) return;
      setState(() => inicioSonoAtivo = inicio);
      atualizarRelogioSono();
      mostrarMensagem('Sono iniciado!');
    } catch (erro) {
      mostrarMensagem('Erro ao iniciar sono: $erro');
    } finally {
      if (mounted) setState(() => operacaoSonoEmAndamento = false);
    }
  }

  Future<void> finalizarSonoRapido() async {
    final id = bebeSelecionadoId;
    final inicio = inicioSonoAtivo;
    if (id == null || inicio == null || carregando ||
        operacaoEmAndamento || operacaoSonoEmAndamento) {
      return;
    }
    final fim = DateTime.now();
    final duracao = fim.difference(inicio).inMinutes;
    if (duracao < 1) {
      mostrarMensagem('Aguarde pelo menos 1 minuto antes de finalizar.');
      return;
    }
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar sono?'),
        content: Text('Duração: ${duracao ~/ 60}h ${duracao % 60}min. '
            'O registro será salvo na data em que o sono começou.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar dormindo')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Finalizar e salvar')),
        ],
      ),
    );
    if (confirmar != true || !mounted || id != bebeSelecionadoId ||
        inicio != inicioSonoAtivo) {
      return;
    }
    setState(() => operacaoSonoEmAndamento = true);
    final registro = <String, String>{
      'tipo': 'sono',
      'cronometroInicio': inicio.toIso8601String(),
      'data': formatarDataRegistro(inicio),
      'inicio': TimeOfDay.fromDateTime(inicio).format(context),
      'fim': TimeOfDay.fromDateTime(fim).format(context),
      'duracao': duracao.toString(),
      'observacao': 'Registrado pelo cronômetro de sono',
    };
    final jaSalvo = sonos.any(
      (item) => item['cronometroInicio'] == inicio.toIso8601String(),
    );
    if (!jaSalvo) sonos.add(registro);
    try {
      // Persistir o registro antes de limpar o cronômetro.
      await BebesStorage.salvarAtividades(id, 'sonos', sonos);
      final prefs = await SharedPreferences.getInstance();
      final apagou = await prefs.remove(chaveSonoAtivo(id));
      if (!apagou) {
        // O registro foi salvo. Mantemos a indicação para evitar duplicação
        // até a limpeza ser possível.
        throw StateError('Sono salvo, mas não foi possível limpar o cronômetro.');
      }
      if (!mounted) return;
      setState(() => inicioSonoAtivo = null);
      atualizarRelogioSono();
      mostrarMensagem('Sono registrado com sucesso!');
    } catch (erro) {
      // Se já estiver persistido, não remover o registro da memória.
      // A recuperação ao reabrir depende do estado salvo.
      mostrarMensagem('Verifique o histórico antes de tentar novamente: $erro');
    } finally {
      if (mounted) setState(() => operacaoSonoEmAndamento = false);
    }
  }

  Future<void> cancelarSonoRapido() async {
    final id = bebeSelecionadoId;
    if (id == null || inicioSonoAtivo == null || operacaoSonoEmAndamento) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar cronômetro?'),
        content: const Text('O período de sono em andamento não será registrado.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Descartar')),
        ],
      ),
    );
    if (confirmar != true || !mounted || id != bebeSelecionadoId) return;
    setState(() => operacaoSonoEmAndamento = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.remove(chaveSonoAtivo(id));
      if (!ok) throw StateError('Falha ao limpar cronômetro.');
      if (!mounted) return;
      setState(() => inicioSonoAtivo = null);
      atualizarRelogioSono();
      mostrarMensagem('Cronômetro descartado.');
    } catch (erro) {
      mostrarMensagem('Erro ao descartar: $erro');
    } finally {
      if (mounted) setState(() => operacaoSonoEmAndamento = false);
    }
  }

  Widget construirCronometroSono() {
    final inicio = inicioSonoAtivo;
    final decorrido = inicio == null ? Duration.zero : DateTime.now().difference(inicio);
    final minutos = decorrido.inMinutes < 0 ? 0 : decorrido.inMinutes;
    return Card(
      color: const Color(0xFFEAE8FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.bedtime_outlined, color: Color(0xFF7168B3)),
              SizedBox(width: 10),
              Text('Cronômetro de sono',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            if (inicio == null) ...[
              const Text('Inicie quando o bebê adormecer. Você também pode registrar o sono manualmente.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: operacaoSonoEmAndamento ? null : iniciarSonoRapido,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Iniciar sono'),
              ),
            ] else ...[
              Text('Iniciado às ${TimeOfDay.fromDateTime(inicio).format(context)} '
                  'em ${inicio.day.toString().padLeft(2, '0')}/'
                  '${inicio.month.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 8),
              Text('${minutos ~/ 60}h ${(minutos % 60).toString().padLeft(2, '0')}min',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  onPressed: operacaoSonoEmAndamento ? null : finalizarSonoRapido,
                  icon: const Icon(Icons.stop),
                  label: const Text('Finalizar sono'),
                ),
                TextButton.icon(
                  onPressed: operacaoSonoEmAndamento ? null : cancelarSonoRapido,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Descartar'),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }


  @override
  void initState() {
    super.initState();
    carregarDados();
  }

  void mostrarMensagem(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  Future<void> carregarDados() async {
    if (!mounted) return;

    setState(() => carregando = true);

    try {
      await BebesStorage.migrarDadosAntigos();

      final perfis = await BebesStorage.carregarPerfis();
      final selecionado =
          await BebesStorage.carregarSelecionado();

      final id = perfis.any(
        (bebe) => bebe['id'] == selecionado,
      )
          ? selecionado
          : (perfis.isEmpty ? null : perfis.first['id']);

      if (id == null) {
        if (!mounted) return;

        setState(() {
          perfisBebes = perfis;
          bebeSelecionadoId = null;
          nomeBebe = '';
          nascimentoBebe = null;
          fotoBebe = null;

          mamadeiras.clear();
          sonos.clear();
          alimentacoes.clear();
          fraldas.clear();

          carregando = false;
          inicioSonoAtivo = null;
        });
        atualizarRelogioSono();

        return;
      }

      final perfil = perfis.firstWhere(
        (bebe) => bebe['id'] == id,
      );

      final novasMamadeiras =
          await BebesStorage.carregarAtividades(
        id,
        'mamadeiras',
      );

      final novosSonos =
          await BebesStorage.carregarAtividades(
        id,
        'sonos',
      );

      final novasAlimentacoes =
          await BebesStorage.carregarAtividades(
        id,
        'alimentacoes',
      );

      final novasFraldas =
          await BebesStorage.carregarAtividades(
        id,
        'fraldas',
      );

      final novaFoto =
          await FotoBebeStorage.carregar(id);
      final prefsSono = await SharedPreferences.getInstance();
      final inicioSalvo = DateTime.tryParse(
        prefsSono.getString(chaveSonoAtivo(id)) ?? '',
      );

      if (!mounted) return;

      setState(() {
        perfisBebes = perfis;
        bebeSelecionadoId = id;
        nomeBebe = perfil['nome'] ?? '';

        nascimentoBebe = DateTime.tryParse(
          perfil['nascimento'] ?? '',
        );

        fotoBebe = novaFoto;
        inicioSonoAtivo = inicioSalvo;

        mamadeiras
          ..clear()
          ..addAll(novasMamadeiras);

        sonos
          ..clear()
          ..addAll(novosSonos);

        alimentacoes
          ..clear()
          ..addAll(novasAlimentacoes);

        fraldas
          ..clear()
          ..addAll(novasFraldas);

        carregando = false;
      });
      atualizarRelogioSono();
    } catch (erro) {
      if (!mounted) return;

      setState(() => carregando = false);
      mostrarMensagem('Erro ao carregar dados: $erro');
    }
  }

  Future<void> salvarDados() async {
    final id = bebeSelecionadoId;
    if (id == null) return;

    await BebesStorage.salvarAtividades(
      id,
      'mamadeiras',
      mamadeiras,
    );

    await BebesStorage.salvarAtividades(
      id,
      'sonos',
      sonos,
    );

    await BebesStorage.salvarAtividades(
      id,
      'alimentacoes',
      alimentacoes,
    );

    await BebesStorage.salvarAtividades(
      id,
      'fraldas',
      fraldas,
    );
  }

  // --------------------------------------------------
  // DATAS E RESUMOS
  // --------------------------------------------------

  String get dataHoje {
    final agora = DateTime.now();

    return '${agora.year}-'
        '${agora.month.toString().padLeft(2, '0')}-'
        '${agora.day.toString().padLeft(2, '0')}';
  }

  String get dataHojeFormatada {
    const meses = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];

    final agora = DateTime.now();

    return '${agora.day} de ${meses[agora.month - 1]}';
  }

  bool registroEhDeHoje(
    Map<String, String> registro,
  ) {
    return registro['data'] == dataHoje;
  }

  List<Map<String, String>> get mamadeirasHoje =>
      mamadeiras.where(registroEhDeHoje).toList();

  List<Map<String, String>> get sonosHoje =>
      sonos.where(registroEhDeHoje).toList();

  List<Map<String, String>> get alimentacoesHoje =>
      alimentacoes.where(registroEhDeHoje).toList();

  List<Map<String, String>> get fraldasHoje =>
      fraldas.where(registroEhDeHoje).toList();

  // Aceita tanto "14:30" quanto "2:30 PM",
  // formato gerado pelo TimeOfDay.format(context).
  TimeOfDay? interpretarHorario(String? texto) {
    if (texto == null || texto.trim().isEmpty) {
      return null;
    }

    final valor = texto.trim().toLowerCase();

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(am|pm)?$',
    ).firstMatch(valor);

    if (match == null) return null;

    var hora = int.tryParse(match.group(1)!);
    final minuto = int.tryParse(match.group(2)!);
    final periodo = match.group(3);

    if (hora == null ||
        minuto == null ||
        minuto > 59) {
      return null;
    }

    if (periodo != null) {
      if (hora < 1 || hora > 12) return null;

      hora = hora % 12;
      if (periodo == 'pm') hora += 12;
    } else if (hora > 23) {
      return null;
    }

    return TimeOfDay(hour: hora, minute: minuto);
  }

  int minutosHorario(String? texto) {
    final horario = interpretarHorario(texto);

    if (horario == null) return -1;

    return horario.hour * 60 + horario.minute;
  }

  List<Map<String, String>> get atividadesHoje {
    final atividades = <Map<String, String>>[
      ...mamadeirasHoje,
      ...sonosHoje,
      ...alimentacoesHoje,
      ...fraldasHoje,
    ];

    int horarioDaAtividade(
      Map<String, String> atividade,
    ) {
      if (atividade['tipo'] == 'sono') {
        return minutosHorario(atividade['inicio']);
      }

      return minutosHorario(atividade['horario']);
    }

    atividades.sort(
      (a, b) => horarioDaAtividade(b).compareTo(
        horarioDaAtividade(a),
      ),
    );

    return atividades;
  }

  int get totalMl {
    return mamadeirasHoje.fold(0, (total, item) {
      final valor = double.tryParse(
            (item['quantidade'] ?? '').replaceAll(',', '.'),
          ) ??
          0;

      return total + valor.round();
    });
  }

  int get totalMinutosSono {
    return sonosHoje.fold(
      0,
      (total, item) =>
          total +
          (int.tryParse(item['duracao'] ?? '') ?? 0),
    );
  }

  String get totalSonoFormatado {
    final horas = totalMinutosSono ~/ 60;
    final minutos = totalMinutosSono % 60;

    if (horas == 0) return '${minutos}min';
    if (minutos == 0) return '${horas}h';

    return '${horas}h ${minutos}min';
  }

  String get idadeBebe {
    final nascimento = nascimentoBebe;

    if (nascimento == null) {
      return 'Cadastre o perfil do bebê';
    }

    final hoje = DateTime.now();

    int meses =
        (hoje.year - nascimento.year) * 12 +
        hoje.month -
        nascimento.month;

    if (hoje.day < nascimento.day) meses--;
    if (meses < 0) meses = 0;

    if (meses < 12) {
      return meses == 1 ? '1 mês' : '$meses meses';
    }

    final anos = meses ~/ 12;
    final restantes = meses % 12;

    final textoAnos =
        anos == 1 ? '1 ano' : '$anos anos';

    if (restantes == 0) return textoAnos;

    return '$textoAnos e '
        '${restantes == 1 ? '1 mês' : '$restantes meses'}';
  }

  // --------------------------------------------------
  // PERFIS DOS BEBÊS
  // --------------------------------------------------

  Future<void> abrirPerfil() async {
    if (carregando || operacaoEmAndamento) return;

    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }

    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PerfilBebeScreen(
          bebeId: bebeSelecionadoId,
          nomeAtual: nomeBebe,
          nascimentoAtual: nascimentoBebe,
        ),
      ),
    );

    if (resultado == null || !mounted) return;

    setState(() => operacaoEmAndamento = true);

    try {
      await BebesStorage.atualizarPerfil(
        id: bebeSelecionadoId!,
        nome: resultado['nome'] as String,
        nascimento: DateTime.parse(
          resultado['nascimento'] as String,
        ),
      );

      await carregarDados();
      mostrarMensagem('Perfil atualizado!');
    } catch (erro) {
      mostrarMensagem('Erro ao salvar perfil: $erro');
    } finally {
      if (mounted) {
        setState(() => operacaoEmAndamento = false);
      }
    }
  }

  Future<void> selecionarBebe() async {
    if (carregando || operacaoEmAndamento) return;

    final resultado = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => SelecionarBebeScreen(
          bebes: perfisBebes,
          bebeSelecionadoId: bebeSelecionadoId,
        ),
      ),
    );

    if (!mounted) return;

    if (resultado == null ||
        resultado == '__atualizar__') {
      await carregarDados();
      return;
    }

    if (resultado == '__novo__') {
      final novoPerfil = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const PerfilBebeScreen(
            nomeAtual: '',
            nascimentoAtual: null,
          ),
        ),
      );

      if (novoPerfil == null || !mounted) {
        await carregarDados();
        return;
      }

      setState(() => operacaoEmAndamento = true);

      try {
        final novoId =
            await BebesStorage.adicionarBebe(
          nome: novoPerfil['nome'] as String,
          nascimento: DateTime.parse(
            novoPerfil['nascimento'] as String,
          ),
        );

        await BebesStorage.salvarSelecionado(novoId);
        await carregarDados();

        mostrarMensagem('Novo bebê cadastrado!');
      } catch (erro) {
        mostrarMensagem(
          'Erro ao cadastrar bebê: $erro',
        );
      } finally {
        if (mounted) {
          setState(() => operacaoEmAndamento = false);
        }
      }

      return;
    }

    setState(() => operacaoEmAndamento = true);

    try {
      await BebesStorage.salvarSelecionado(resultado);
      await carregarDados();
    } catch (erro) {
      mostrarMensagem(
        'Erro ao selecionar bebê: $erro',
      );
    } finally {
      if (mounted) {
        setState(() => operacaoEmAndamento = false);
      }
    }
  }

  Future<void> abrirCalendario() async {
    if (carregando || operacaoEmAndamento) return;
    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }
    if (!mounted) return;
    setState(() => abaSelecionada = 1);
  }

  // --------------------------------------------------

  Future<void> abrirHistorico() async {
    if (carregando || operacaoEmAndamento) return;
    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }
    if (!mounted) return;
    setState(() => abaSelecionada = 2);
  }

  // Datas dos registros no formato utilizado pelo armazenamento.
  String formatarDataRegistro(DateTime data) =>
      '${data.year}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}';

  Future<DateTime?> escolherDataRegistro({DateTime? inicial}) async {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final dataInicial = inicial != null && !inicial.isAfter(hoje)
        ? inicial
        : hoje;
    return showDatePicker(
      context: context,
      initialDate: dataInicial,
      firstDate: DateTime(2000),
      lastDate: hoje,
      helpText: 'Data da atividade',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
  }

  // Registro rápido: usa a mesma persistência das atividades manuais.
  Future<void> salvarRegistroRapido(Map<String, String> registro) async {
    if (carregando || operacaoEmAndamento || bebeSelecionadoId == null) return;
    final idOriginal = bebeSelecionadoId;
    final lista = listaDaAtividade(registro);
    if (lista == null) return;

    setState(() => operacaoEmAndamento = true);
    lista.add(registro);
    try {
      // Salva apenas a lista do tipo registrado, evitando escritas
      // desnecessárias nas demais atividades.
      final categoria = registro['tipo'] == 'mamadeira'
          ? 'mamadeiras'
          : 'fraldas';
      await BebesStorage.salvarAtividades(idOriginal!, categoria, lista);
      if (!mounted) return;
      setState(() {});
      mostrarMensagem('Registro rápido salvo!');
    } catch (erro) {
      lista.remove(registro);
      if (mounted) {
        setState(() {});
        mostrarMensagem('Erro ao salvar registro: $erro');
      }
    } finally {
      if (mounted) setState(() => operacaoEmAndamento = false);
    }
  }

  Future<void> abrirMamadeiraRapida() async {
    if (carregando || operacaoEmAndamento) return;
    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }
    final idOriginal = bebeSelecionadoId;
    final quantidadeController = TextEditingController(text: '150');
    try {
      final quantidade = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (modalContext) => StatefulBuilder(
          builder: (modalContext, atualizarModal) {
            final atual = int.tryParse(quantidadeController.text.trim());
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20, 8, 20,
                MediaQuery.viewInsetsOf(modalContext).bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mamadeira rápida',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Selecione a quantidade de leite em ml.'),
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final ml in [60, 90, 120, 150, 180, 210, 240])
                        ChoiceChip(
                          label: Text('$ml ml'),
                          selected: atual == ml,
                          onSelected: (_) => atualizarModal(() {
                            quantidadeController.text = '$ml';
                          }),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    TextField(
                      controller: quantidadeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade (ml)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => atualizarModal(() {}),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: atual == null || atual <= 0 || atual > 2000
                            ? null
                            : () => Navigator.pop(modalContext, atual),
                        icon: const Icon(Icons.check),
                        label: const Text('Salvar mamadeira agora'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      if (quantidade == null || !mounted || idOriginal != bebeSelecionadoId) return;
      final agora = DateTime.now();
      await salvarRegistroRapido({
        'tipo': 'mamadeira',
        'data': formatarDataRegistro(agora),
        'quantidade': '$quantidade',
        'horario': TimeOfDay.fromDateTime(agora).format(context),
        'observacao': '',
      });
    } finally {
      // O fechamento da animação do modal termina antes do descarte.
      quantidadeController.dispose();
    }
  }

  Future<void> abrirFraldaRapida() async {
    if (carregando || operacaoEmAndamento) return;
    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }
    final idOriginal = bebeSelecionadoId;
    final tipo = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Troca de fralda rápida',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Escolha o tipo de troca para salvar agora.'),
              const SizedBox(height: 12),
              for (final opcao in ['Molhada', 'Suja', 'Molhada e suja'])
                ListTile(
                  leading: const Icon(Icons.baby_changing_station),
                  title: Text(opcao),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(modalContext, opcao),
                ),
            ],
          ),
        ),
      ),
    );
    if (tipo == null || !mounted || idOriginal != bebeSelecionadoId) return;
    final agora = DateTime.now();
    await salvarRegistroRapido({
      'tipo': 'fralda',
      'data': formatarDataRegistro(agora),
      'tipoFralda': tipo,
      'horario': TimeOfDay.fromDateTime(agora).format(context),
      'observacao': '',
    });
  }

  // Repete apenas a quantidade da última mamadeira cadastrada.
  // A nova atividade é independente e recebe a data/hora atuais.
  Future<void> repetirUltimaMamadeira() async {
    if (carregando || operacaoEmAndamento || bebeSelecionadoId == null ||
        mamadeiras.isEmpty) {
      return;
    }
    final idOriginal = bebeSelecionadoId;
    final ultima = mamadeiras.last;
    final quantidade = int.tryParse((ultima['quantidade'] ?? '').trim());
    if (quantidade == null || quantidade <= 0 || quantidade > 2000) {
      mostrarMensagem('A última mamadeira não possui uma quantidade válida.');
      return;
    }

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Repetir mamadeira?'),
        content: Text('Criar um novo registro de $quantidade ml com a data e o horário atuais?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.check),
            label: const Text('Confirmar registro'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted || idOriginal != bebeSelecionadoId ||
        operacaoEmAndamento) {
      return;
    }
    final agora = DateTime.now();
    await salvarRegistroRapido({
      'tipo': 'mamadeira',
      'data': formatarDataRegistro(agora),
      'quantidade': '$quantidade',
      'horario': TimeOfDay.fromDateTime(agora).format(context),
      'observacao': '',
    });
  }

  Widget construirRepetirMamadeira() {
    if (mamadeiras.isEmpty) return const SizedBox.shrink();
    final quantidade = int.tryParse(
      (mamadeiras.last['quantidade'] ?? '').trim(),
    );
    if (quantidade == null || quantidade <= 0 || quantidade > 2000) {
      return const SizedBox.shrink();
    }
    return Card(
      color: const Color(0xFFFFF0E8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.local_drink_outlined),
              SizedBox(width: 8),
              Text('Última mamadeira',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            Text('$quantidade ml',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Repita a quantidade com um novo horário.'),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: operacaoEmAndamento ? null : repetirUltimaMamadeira,
              icon: const Icon(Icons.repeat),
              label: Text('Repetir $quantidade ml'),
            ),
          ],
        ),
      ),
    );
  }

  Widget construirRegistroRapido() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Registro rápido',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text('Salve com a data e o horário de agora.'),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.tonalIcon(
                onPressed: operacaoEmAndamento ? null : abrirMamadeiraRapida,
                icon: const Icon(Icons.local_drink),
                label: const Text('Mamadeira'),
              ),
              FilledButton.tonalIcon(
                onPressed: operacaoEmAndamento ? null : abrirFraldaRapida,
                icon: const Icon(Icons.baby_changing_station),
                label: const Text('Fralda'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> registrarAtividade() async {
    if (carregando || operacaoEmAndamento) return;

    if (bebeSelecionadoId == null) {
      await selecionarBebe();
      return;
    }

    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistroScreen(),
      ),
    );

    if (resultado == null || !mounted) return;

    final atividade =
        Map<String, String>.from(resultado);

    // A data é escolhida após preencher a atividade.
    // Cancelar o calendário não cria nenhum registro.
    final dataEscolhida = await escolherDataRegistro();
    if (dataEscolhida == null || !mounted) return;
    atividade['data'] = formatarDataRegistro(dataEscolhida);

    final lista = listaDaAtividade(atividade);

    if (lista == null) {
      mostrarMensagem('Tipo de atividade inválido.');
      return;
    }

    setState(() => operacaoEmAndamento = true);

    lista.add(atividade);

    try {
      await salvarDados();

      if (mounted) setState(() {});
      mostrarMensagem('Atividade registrada!');
    } catch (erro) {
      lista.remove(atividade);

      if (mounted) setState(() {});
      mostrarMensagem(
        'Erro ao salvar atividade: $erro',
      );
    } finally {
      if (mounted) {
        setState(() => operacaoEmAndamento = false);
      }
    }
  }

  void abrirEstatisticas() {
    if (carregando || operacaoEmAndamento) return;
    if (bebeSelecionadoId == null) {
      selecionarBebe();
      return;
    }
    setState(() => abaSelecionada = 3);
  }

  // Todas as abas são exibidas dentro do Scaffold principal.
  // Assim, a barra inferior permanece visível em todas elas.
  Widget construirAbaAtual() {
    switch (abaSelecionada) {
      case 1:
        return CalendarioScreen(
          key: ValueKey('calendario_$bebeSelecionadoId'),
          nomeBebe: nomeBebe,
          mamadeiras: mamadeiras,
          sonos: sonos,
          alimentacoes: alimentacoes,
          fraldas: fraldas,
          onEditar: editarAtividade,
          onExcluir: excluirAtividade,
        );
      case 2:
        return HistoricoScreen(
          key: ValueKey('historico_$bebeSelecionadoId'),
          mamadeiras: mamadeiras,
          sonos: sonos,
          alimentacoes: alimentacoes,
          fraldas: fraldas,
          onDadosAlterados: () async {
            await salvarDados();
            if (mounted) setState(() {});
          },
        );
      case 3:
        return EstatisticasScreen(
          key: ValueKey('estatisticas_$bebeSelecionadoId'),
          mamadeiras: mamadeiras,
          sonos: sonos,
          fraldas: fraldas,
          alimentacoes: alimentacoes,
        );
      default:
        return construirInicio();
    }
  }

  void abrirRelatorio() {
    if (carregando || operacaoEmAndamento) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RelatorioScreen(
          mamadeiras: mamadeiras,
          sonos: sonos,
          alimentacoes: alimentacoes,
          fraldas: fraldas,
        ),
      ),
    );
  }

  Future<void> abrirBackup() async {
    if (carregando || operacaoEmAndamento) return;

    final restaurado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const BackupScreen(),
      ),
    );

    if (restaurado == true && mounted) {
      await carregarDados();

      mostrarMensagem(
        'Backup restaurado com sucesso!',
      );
    }
  }

  // --------------------------------------------------
  // EDITAR E EXCLUIR NA LINHA DO TEMPO
  // --------------------------------------------------

  List<Map<String, String>>? listaDaAtividade(
    Map<String, String> atividade,
  ) {
    switch (atividade['tipo']) {
      case 'mamadeira':
        return mamadeiras;
      case 'sono':
        return sonos;
      case 'alimentacao':
        return alimentacoes;
      case 'fralda':
        return fraldas;
      default:
        return null;
    }
  }

  // Procura o objeto original por identidade.
  // Isso evita editar outro registro com dados iguais.
  int indiceDaAtividade(
    List<Map<String, String>> lista,
    Map<String, String> atividade,
  ) {
    for (var i = 0; i < lista.length; i++) {
      if (identical(lista[i], atividade)) return i;
    }

    return -1;
  }

  Future<void> editarAtividade(
    Map<String, String> atividade,
  ) async {
    if (carregando || operacaoEmAndamento) return;

    final lista = listaDaAtividade(atividade);
    if (lista == null) return;

    final indice = indiceDaAtividade(lista, atividade);
    if (indice < 0) return;

    final alterada =
        await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditarAtividadeHomeScreen(
          atividade: Map<String, String>.from(atividade),
        ),
      ),
    );

    if (alterada == null || !mounted) return;

    final anterior = Map<String, String>.from(
      lista[indice],
    );

    final novoRegistro = <String, String>{
      ...anterior,
      ...alterada,
      'tipo': anterior['tipo'] ?? '',
      'data': alterada['data'] ?? anterior['data'] ?? dataHoje,
    };

    setState(() => operacaoEmAndamento = true);

    final registroOriginal = lista[indice];
    registroOriginal
      ..clear()
      ..addAll(novoRegistro);

    try {
      await salvarDados();

      if (mounted) setState(() {});
      mostrarMensagem('Atividade atualizada!');
    } catch (erro) {
      registroOriginal
        ..clear()
        ..addAll(anterior);

      if (mounted) setState(() {});
      mostrarMensagem(
        'Erro ao atualizar atividade: $erro',
      );
    } finally {
      if (mounted) {
        setState(() => operacaoEmAndamento = false);
      }
    }
  }

  Future<void> excluirAtividade(
    Map<String, String> atividade,
  ) async {
    if (carregando || operacaoEmAndamento) return;

    final lista = listaDaAtividade(atividade);
    if (lista == null) return;

    final indice = indiceDaAtividade(lista, atividade);
    if (indice < 0) return;

    final tipo = atividade['tipo'] ?? 'atividade';

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir atividade?'),
        content: Text(
          'Deseja excluir este registro de $tipo?\n\n'
          'Essa ação removerá o registro do '
          'histórico e das estatísticas.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmou != true || !mounted) return;

    setState(() => operacaoEmAndamento = true);

    final removida = lista.removeAt(indice);

    try {
      await salvarDados();

      if (mounted) setState(() {});
      mostrarMensagem('Atividade excluída!');
    } catch (erro) {
      lista.insert(indice, removida);

      if (mounted) setState(() {});
      mostrarMensagem(
        'Erro ao excluir atividade: $erro',
      );
    } finally {
      if (mounted) {
        setState(() => operacaoEmAndamento = false);
      }
    }
  }

  // --------------------------------------------------
  // BOTÕES DA HOME
  // --------------------------------------------------

  Widget criarBotao({
    required IconData icone,
    required String texto,
    required VoidCallback onPressed,
    bool destaque = false,
  }) {
    return SizedBox(
      width: double.infinity,
      child: destaque
          ? FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icone),
              label: Text(texto),
              style: FilledButton.styleFrom(
                minimumSize:
                    const Size(double.infinity, 55),
              ),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icone),
              label: Text(texto),
              style: OutlinedButton.styleFrom(
                minimumSize:
                    const Size(double.infinity, 55),
              ),
            ),
    );
  }

  // --------------------------------------------------
  // INTERFACE PRINCIPAL
  // --------------------------------------------------

  Widget construirInicio() {
    final atividades = atividadesHoje;
    return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 112),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 740,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  // PERFIL
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFF5E7EB)),
                    ),
                    child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            const Color(0xFFF8DDE5),
                        backgroundImage: fotoBebe == null
                            ? null
                            : MemoryImage(fotoBebe!),
                        child: fotoBebe == null
                            ? const Icon(
                                Icons.child_care,
                                size: 30,
                                color: Color(0xFF9C5368),
                              )
                            : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              nomeBebe.isEmpty
                                  ? 'BabyRoutine'
                                  : nomeBebe,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              idadeBebe,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Trocar bebê',
                        onPressed: operacaoEmAndamento
                            ? null
                            : selecionarBebe,
                        icon: const Icon(
                          Icons.swap_horiz,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar perfil',
                        onPressed: operacaoEmAndamento
                            ? null
                            : abrirPerfil,
                        icon: const Icon(
                          Icons.edit_outlined,
                        ),
                      ),
                    ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // CABEÇALHO DO RESUMO
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFF7DCE5),
                          Color(0xFFFFF1E9),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius:
                          BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(
                            color: Colors.white70,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.calendar_today_outlined,
                            color: Color(0xFF9C5368),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resumo de hoje',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dataHojeFormatada,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF795C64),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // RESUMOS
                  GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.18,
                    children: [
                      SummaryCard(
                        icon: Icons.local_drink,
                        title: 'Mamadas',
                        mainValue: '$totalMl ml',
                        detail:
                            '${mamadeirasHoje.length} hoje',
                        backgroundColor:
                            const Color(0xFFFFE9E3),
                        iconColor:
                            const Color(0xFFC76B55),
                      ),
                      SummaryCard(
                        icon: Icons.bedtime_outlined,
                        title: 'Sono',
                        mainValue: totalSonoFormatado,
                        detail:
                            '${sonosHoje.length} registros',
                        backgroundColor:
                            const Color(0xFFEAE8FF),
                        iconColor:
                            const Color(0xFF7168B3),
                      ),
                      SummaryCard(
                        icon: Icons.restaurant,
                        title: 'Alimentação',
                        mainValue:
                            '${alimentacoesHoje.length}',
                        detail: 'refeições hoje',
                        backgroundColor:
                            const Color(0xFFE8F4E8),
                        iconColor:
                            const Color(0xFF5E8C65),
                      ),
                      SummaryCard(
                        icon:
                            Icons.baby_changing_station,
                        title: 'Fraldas',
                        mainValue:
                            '${fraldasHoje.length}',
                        detail: 'trocas hoje',
                        backgroundColor:
                            const Color(0xFFE5F2F8),
                        iconColor:
                            const Color(0xFF56849A),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),
                  const Text('Acesso rápido', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF513A46))),
                  const SizedBox(height: 12),
                  construirRegistroRapido(),
                  const SizedBox(height: 12),
                  construirRepetirMamadeira(),
                  const SizedBox(height: 12),
                  construirCronometroSono(),
                  const SizedBox(height: 16),

                  criarBotao(
                    icone: Icons.calendar_month_outlined,
                    texto: 'Calendário de atividades',
                    onPressed: abrirCalendario,
         ),

                  const SizedBox(height: 12),

                  criarBotao(
                    icone: Icons.bar_chart,
                    texto: 'Ver estatísticas',
                    onPressed: abrirEstatisticas,
                    destaque: true,
                  ),

                  const SizedBox(height: 12),

                  criarBotao(
                    icone: Icons.description_outlined,
                    texto: 'Relatório semanal',
                    onPressed: abrirRelatorio,
                  ),

                  const SizedBox(height: 12),

                  criarBotao(
                    icone: Icons.backup_outlined,
                    texto: 'Backup e restauração',
                    onPressed: abrirBackup,
                  ),

                  const SizedBox(height: 30),

                  // LINHA DO TEMPO
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Atividades de hoje',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${atividades.length} registros',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  if (atividades.isEmpty)
                    Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(18),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 36,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Nenhuma atividade '
                            'registrada hoje.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...atividades.take(5).map(
                      (atividade) =>
                          AtividadeTimelineCard(
                        atividade: atividade,
                        habilitado:
                            !operacaoEmAndamento,
                        onEditar: () =>
                            editarAtividade(atividade),
                        onExcluir: () =>
                            excluirAtividade(atividade),
                      ),
                    ),

                  if (atividades.length > 5)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: abrirHistorico,
                        icon: const Icon(
                          Icons.history,
                        ),
                        label: const Text(
                          'Ver todas as atividades',
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // HISTÓRICO
                  Material(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(18),
                    child: InkWell(
                      onTap: abrirHistorico,
                      borderRadius:
                          BorderRadius.circular(18),
                      child: const Padding(
                        padding: EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Icon(
                              Icons.history,
                              color: Color(0xFF8A6570),
                              size: 32,
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Histórico',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'Veja todas as atividades '
                                    'registradas',
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (carregando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: construirAbaAtual(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: abaSelecionada,
        height: 76,
        elevation: 0,
        backgroundColor: const Color(0xFFFFFCFD),
        indicatorColor: const Color(0xFFF4DCE5),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendário',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Histórico',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Estatísticas',
          ),
        ],
        onDestinationSelected: (indice) {
          if (carregando || operacaoEmAndamento) return;
          if (indice != 0 && bebeSelecionadoId == null) {
            selecionarBebe();
            return;
          }
          setState(() => abaSelecionada = indice);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFB9778F),
        foregroundColor: Colors.white,
        elevation: 2,
        onPressed: operacaoEmAndamento ? null : registrarAtividade,
        icon: const Icon(Icons.add),
        label: const Text('Registrar atividade'),
      ),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,
    );
  }
}

// --------------------------------------------------
// CARD DE RESUMO
// --------------------------------------------------

class SummaryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String mainValue;
  final String detail;
  final Color backgroundColor;
  final Color iconColor;

  const SummaryCard({
    super.key,
    required this.icon,
    required this.title,
    required this.mainValue,
    required this.detail,
    required this.backgroundColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: iconColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            mainValue,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            detail,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// CARD DA LINHA DO TEMPO
// --------------------------------------------------

class AtividadeTimelineCard extends StatelessWidget {
  final Map<String, String> atividade;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;
  final bool habilitado;

  const AtividadeTimelineCard({
    super.key,
    required this.atividade,
    required this.onEditar,
    required this.onExcluir,
    this.habilitado = true,
  });

  @override
  Widget build(BuildContext context) {
    final tipo = atividade['tipo'] ?? '';

    late IconData icone;
    late Color cor;
    late Color fundo;
    late String titulo;
    late String descricao;
    late String horario;

    switch (tipo) {
      case 'mamadeira':
        icone = Icons.local_drink;
        cor = const Color(0xFFC76B55);
        fundo = const Color(0xFFFFE9E3);
        titulo = 'Mamadeira';
        descricao =
            '${atividade['quantidade'] ?? '0'} ml';
        horario = atividade['horario'] ?? '';
        break;

      case 'sono':
        icone = Icons.bedtime_outlined;
        cor = const Color(0xFF7168B3);
        fundo = const Color(0xFFEAE8FF);
        titulo = 'Sono';

        final minutos = int.tryParse(
              atividade['duracao'] ?? '0',
            ) ??
            0;

        final horas = minutos ~/ 60;
        final restantes = minutos % 60;

        descricao = horas > 0
            ? '${horas}h ${restantes}min'
            : '${restantes}min';

        horario =
            '${atividade['inicio'] ?? ''} – '
            '${atividade['fim'] ?? ''}';
        break;

      case 'alimentacao':
        icone = Icons.restaurant;
        cor = const Color(0xFF5E8C65);
        fundo = const Color(0xFFE8F4E8);
        titulo = 'Alimentação';

        descricao =
            '${atividade['refeicao'] ?? 'Refeição'}: '
            '${atividade['alimento'] ?? ''}';

        horario = atividade['horario'] ?? '';
        break;

      case 'fralda':
        icone = Icons.baby_changing_station;
        cor = const Color(0xFF56849A);
        fundo = const Color(0xFFE5F2F8);
        titulo = 'Fralda';

        descricao =
            atividade['tipoFralda'] ?? 'Troca';

        horario = atividade['horario'] ?? '';
        break;

      default:
        icone = Icons.event_note;
        cor = Colors.grey;
        fundo = Colors.grey.shade100;
        titulo = 'Atividade';
        descricao = '';
        horario = '';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF1E8EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: fundo,
              borderRadius:
                  BorderRadius.circular(13),
            ),
            child: Icon(
              icone,
              color: cor,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  descricao,
                  style: const TextStyle(
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  horario,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Editar atividade',
            onPressed:
                habilitado ? onEditar : null,
            icon: const Icon(
              Icons.edit_outlined,
              size: 20,
            ),
            visualDensity: VisualDensity.compact,
          ),

          IconButton(
            tooltip: 'Excluir atividade',
            onPressed:
                habilitado ? onExcluir : null,
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.red,
              size: 20,
            ),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// TELA DE EDIÇÃO DAS ATIVIDADES
// --------------------------------------------------

class EditarAtividadeHomeScreen extends StatefulWidget {
  final Map<String, String> atividade;

  const EditarAtividadeHomeScreen({
    super.key,
    required this.atividade,
  });

  @override
  State<EditarAtividadeHomeScreen> createState() =>
      _EditarAtividadeHomeScreenState();
}

class _EditarAtividadeHomeScreenState
    extends State<EditarAtividadeHomeScreen> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController quantidadeController;
  late final TextEditingController alimentoController;
  late final TextEditingController observacaoController;

  late TimeOfDay horario;
  late TimeOfDay inicio;
  late TimeOfDay fim;

  late String tipoRefeicao;
  late String tipoFralda;
  late DateTime dataAtividade;

  static const tiposRefeicao = [
    'Café da manhã',
    'Lanche',
    'Almoço',
    'Jantar',
  ];

  static const tiposFralda = [
    'Molhada',
    'Suja',
    'Molhada e suja',
  ];

  @override
  void initState() {
    super.initState();

    final atividade = widget.atividade;
    final hoje = DateTime.now();
    final dataSalva = atividade['data'] ?? '';
    final partes = dataSalva.split('/');
    final dataInterpretada = DateTime.tryParse(dataSalva) ??
        (partes.length == 3
            ? DateTime.tryParse('${partes[2]}-${partes[1].padLeft(2, '0')}-${partes[0].padLeft(2, '0')}')
            : null);
    dataAtividade = dataInterpretada != null &&
            !dataInterpretada.isAfter(hoje)
        ? dataInterpretada
        : DateTime(hoje.year, hoje.month, hoje.day);


    quantidadeController = TextEditingController(
      text: atividade['quantidade'] ?? '',
    );

    alimentoController = TextEditingController(
      text: atividade['alimento'] ?? '',
    );

    observacaoController = TextEditingController(
      text: atividade['observacao'] ?? '',
    );

    horario = interpretarHorario(
          atividade['horario'],
        ) ??
        TimeOfDay.now();

    inicio = interpretarHorario(
          atividade['inicio'],
        ) ??
        TimeOfDay.now();

    fim = interpretarHorario(
          atividade['fim'],
        ) ??
        TimeOfDay.now();

    final refeicaoSalva =
        atividade['refeicao'] ?? 'Café da manhã';

    tipoRefeicao = tiposRefeicao.contains(refeicaoSalva)
        ? refeicaoSalva
        : tiposRefeicao.first;

    final fraldaSalva =
        atividade['tipoFralda'] ?? 'Molhada';

    tipoFralda = tiposFralda.contains(fraldaSalva)
        ? fraldaSalva
        : tiposFralda.first;
  }

  @override
  void dispose() {
    quantidadeController.dispose();
    alimentoController.dispose();
    observacaoController.dispose();
    super.dispose();
  }

  TimeOfDay? interpretarHorario(String? texto) {
    if (texto == null) return null;

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(am|pm)?$',
      caseSensitive: false,
    ).firstMatch(texto.trim());

    if (match == null) return null;

    var hora = int.tryParse(match.group(1)!);
    final minuto = int.tryParse(match.group(2)!);
    final periodo = match.group(3)?.toLowerCase();

    if (hora == null ||
        minuto == null ||
        minuto > 59) {
      return null;
    }

    if (periodo != null) {
      if (hora < 1 || hora > 12) return null;
      hora %= 12;
      if (periodo == 'pm') hora += 12;
    } else if (hora > 23) {
      return null;
    }

    return TimeOfDay(hour: hora, minute: minuto);
  }

  Future<void> escolherHorario(
    String campo,
  ) async {
    final atual = switch (campo) {
      'inicio' => inicio,
      'fim' => fim,
      _ => horario,
    };

    final escolhido = await showTimePicker(
      context: context,
      initialTime: atual,
    );

    if (escolhido == null || !mounted) return;

    setState(() {
      switch (campo) {
        case 'inicio':
          inicio = escolhido;
          break;
        case 'fim':
          fim = escolhido;
          break;
        default:
          horario = escolhido;
      }
    });
  }

  int calcularDuracao() {
    final inicioMinutos =
        inicio.hour * 60 + inicio.minute;

    final fimMinutos =
        fim.hour * 60 + fim.minute;

    var duracao = fimMinutos - inicioMinutos;

    if (duracao < 0) {
      duracao += 24 * 60;
    }

    return duracao;
  }

  String duracaoFormatada() {
    final minutos = calcularDuracao();

    final horas = minutos ~/ 60;
    final restantes = minutos % 60;

    if (horas == 0) return '${restantes}min';
    if (restantes == 0) return '${horas}h';

    return '${horas}h ${restantes}min';
  }

  Widget campoHorario(
    String titulo,
    String campo,
    TimeOfDay valor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.access_time,
          ),
          title: Text(
            valor.format(context),
            style: const TextStyle(fontSize: 17),
          ),
          trailing: const Icon(Icons.edit),
          onTap: () => escolherHorario(campo),
        ),
        const Divider(),
        const SizedBox(height: 12),
      ],
    );
  }

  String get dataAtividadeFormatada =>
      '${dataAtividade.day.toString().padLeft(2, '0')}/'
      '${dataAtividade.month.toString().padLeft(2, '0')}/'
      '${dataAtividade.year}';

  String get dataAtividadeParaSalvar =>
      '${dataAtividade.year}-'
      '${dataAtividade.month.toString().padLeft(2, '0')}-'
      '${dataAtividade.day.toString().padLeft(2, '0')}';

  Future<void> alterarDataAtividade() async {
    final agora = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: dataAtividade,
      firstDate: DateTime(2000),
      lastDate: DateTime(agora.year, agora.month, agora.day),
      helpText: 'Alterar data da atividade',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (escolhida != null && mounted) {
      setState(() => dataAtividade = escolhida);
    }
  }

  Widget campoObservacao() {
    return TextFormField(
      controller: observacaoController,
      maxLines: 3,
      decoration: const InputDecoration(
        labelText: 'Observação',
        border: OutlineInputBorder(),
      ),
    );
  }

  void salvarEdicao() {
    if (!formKey.currentState!.validate()) {
      return;
    }

    final tipo = widget.atividade['tipo'];

    final alteracoes = <String, String>{
      'data': dataAtividadeParaSalvar,
      'observacao':
          observacaoController.text.trim(),
    };

    switch (tipo) {
      case 'mamadeira':
        alteracoes['quantidade'] =
            quantidadeController.text.trim();

        alteracoes['horario'] =
            horario.format(context);
        break;

      case 'sono':
        alteracoes['inicio'] =
            inicio.format(context);

        alteracoes['fim'] =
            fim.format(context);

        alteracoes['duracao'] =
            calcularDuracao().toString();
        break;

      case 'alimentacao':
        alteracoes['refeicao'] = tipoRefeicao;

        alteracoes['alimento'] =
            alimentoController.text.trim();

        alteracoes['horario'] =
            horario.format(context);
        break;

      case 'fralda':
        alteracoes['tipoFralda'] = tipoFralda;

        alteracoes['horario'] =
            horario.format(context);
        break;

      default:
        return;
    }

    Navigator.pop(context, alteracoes);
  }

  @override
  Widget build(BuildContext context) {
    final tipo = widget.atividade['tipo'] ?? '';

    final titulo = switch (tipo) {
      'mamadeira' => 'Editar mamadeira',
      'sono' => 'Editar sono',
      'alimentacao' => 'Editar alimentação',
      'fralda' => 'Editar fralda',
      _ => 'Editar atividade',
    };

    final icone = switch (tipo) {
      'mamadeira' => Icons.local_drink,
      'sono' => Icons.bedtime_outlined,
      'alimentacao' => Icons.restaurant,
      'fralda' => Icons.baby_changing_station,
      _ => Icons.edit,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(titulo),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 600,
            ),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    icone,
                    size: 65,
                    color: const Color(0xFF9C5368),
                  ),

                  const SizedBox(height: 20),

                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_month_outlined),
                      title: const Text('Data da atividade'),
                      subtitle: Text(dataAtividadeFormatada),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: alterarDataAtividade,
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (tipo == 'mamadeira') ...[
                    TextFormField(
                      controller: quantidadeController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantidade em ml',
                        suffixText: 'ml',
                        border: OutlineInputBorder(),
                      ),
                      validator: (valor) {
                        final quantidade = double.tryParse(
                          (valor ?? '')
                              .trim()
                              .replaceAll(',', '.'),
                        );

                        if (quantidade == null ||
                            !quantidade.isFinite ||
                            quantidade <= 0) {
                          return 'Informe uma quantidade válida';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    campoHorario(
                      'Horário',
                      'horario',
                      horario,
                    ),
                  ],

                  if (tipo == 'sono') ...[
                    campoHorario(
                      'Início do sono',
                      'inicio',
                      inicio,
                    ),
                    campoHorario(
                      'Fim do sono',
                      'fim',
                      fim,
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Duração',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              duracaoFormatada(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  if (tipo == 'alimentacao') ...[
                    DropdownButtonFormField<String>(
                      initialValue: tipoRefeicao,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de refeição',
                        border: OutlineInputBorder(),
                      ),
                      items: tiposRefeicao.map((tipo) {
                        return DropdownMenuItem(
                          value: tipo,
                          child: Text(tipo),
                        );
                      }).toList(),
                      onChanged: (valor) {
                        if (valor != null) {
                          setState(() {
                            tipoRefeicao = valor;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: alimentoController,
                      decoration: const InputDecoration(
                        labelText: 'Alimento oferecido',
                        border: OutlineInputBorder(),
                      ),
                      validator: (valor) {
                        if (valor == null ||
                            valor.trim().isEmpty) {
                          return 'Informe o alimento oferecido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    campoHorario(
                      'Horário',
                      'horario',
                      horario,
                    ),
                  ],

                  if (tipo == 'fralda') ...[
                    DropdownButtonFormField<String>(
                      initialValue: tipoFralda,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de fralda',
                        border: OutlineInputBorder(),
                      ),
                      items: tiposFralda.map((tipo) {
                        return DropdownMenuItem(
                          value: tipo,
                          child: Text(tipo),
                        );
                      }).toList(),
                      onChanged: (valor) {
                        if (valor != null) {
                          setState(() {
                            tipoFralda = valor;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    campoHorario(
                      'Horário',
                      'horario',
                      horario,
                    ),
                  ],

                  campoObservacao(),

                  const SizedBox(height: 30),

                  SizedBox(
                    height: 55,
                    child: FilledButton.icon(
                      onPressed: salvarEdicao,
                      icon: const Icon(Icons.save),
                      label: const Text(
                        'Salvar alterações',
                        style: TextStyle(fontSize: 17),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
