
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class BebesStorage {
  static const chavePerfis = 'br_perfis_v2';
  static const chaveSelecionado = 'br_selecionado_v2';
  static const chaveMigrado = 'br_migrado_v2';

  static const tipos = [
    'mamadeiras',
    'sonos',
    'alimentacoes',
    'fraldas',
  ];

  static String chaveAtividades(String id, String tipo) {
    return 'br_${id}_$tipo';
  }

  static Future<List<Map<String, String>>> carregarPerfis() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(chavePerfis);

    if (texto == null) return [];

    final lista = jsonDecode(texto) as List;

    return lista
        .map((item) => Map<String, String>.from(item))
        .toList();
  }

  static Future<void> salvarPerfis(
    List<Map<String, String>> perfis,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final ok = await prefs.setString(
      chavePerfis,
      jsonEncode(perfis),
    );

    if (!ok) {
      throw Exception('Não foi possível salvar os perfis.');
    }
  }

  static Future<String?> carregarSelecionado() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(chaveSelecionado);
  }

  static Future<void> salvarSelecionado(String id) async {
    final prefs = await SharedPreferences.getInstance();

    final ok = await prefs.setString(chaveSelecionado, id);

    if (!ok) {
      throw Exception('Não foi possível selecionar o bebê.');
    }
  }

  static Future<List<Map<String, String>>> carregarAtividades(
    String id,
    String tipo,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(chaveAtividades(id, tipo));

    if (texto == null) return [];

    final lista = jsonDecode(texto) as List;

    return lista
        .map((item) => Map<String, String>.from(item))
        .toList();
  }

  static Future<void> salvarAtividades(
    String id,
    String tipo,
    List<Map<String, String>> atividades,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final ok = await prefs.setString(
      chaveAtividades(id, tipo),
      jsonEncode(atividades),
    );

    if (!ok) {
      throw Exception('Erro ao salvar atividades: $tipo');
    }
  }

  static Future<void> migrarDadosAntigos() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool(chaveMigrado) == true) return;

    final existentes = await carregarPerfis();

    if (existentes.isNotEmpty) {
      await prefs.setBool(chaveMigrado, true);
      return;
    }

    final nome = prefs.getString('nomeBebe') ?? 'Meu bebê';
    final nascimento =
        prefs.getString('nascimentoBebe') ?? '';

    const id = 'bebe_original';

    for (final tipo in tipos) {
      final texto = prefs.getString(tipo) ?? '[]';
      final lista = jsonDecode(texto);

      if (lista is! List) {
        throw FormatException('Dados inválidos: $tipo');
      }

      final ok = await prefs.setString(
        chaveAtividades(id, tipo),
        texto,
      );

      if (!ok) {
        throw Exception('Erro ao migrar $tipo');
      }
    }

    await salvarPerfis([
      {
        'id': id,
        'nome': nome,
        'nascimento': nascimento,
      },
    ]);

    await salvarSelecionado(id);
    await prefs.setBool(chaveMigrado, true);
  }

  static Future<String> adicionarBebe({
    required String nome,
    required DateTime nascimento,
  }) async {
    final perfis = await carregarPerfis();

    final id =
        'bebe_${DateTime.now().microsecondsSinceEpoch}';

    perfis.add({
      'id': id,
      'nome': nome,
      'nascimento': nascimento.toIso8601String(),
    });

    for (final tipo in tipos) {
      await salvarAtividades(id, tipo, []);
    }

    await salvarPerfis(perfis);

    return id;
  }

  static Future<void> atualizarPerfil({
    required String id,
    required String nome,
    required DateTime nascimento,
  }) async {
    final perfis = await carregarPerfis();

    final indice = perfis.indexWhere(
      (bebe) => bebe['id'] == id,
    );

    if (indice == -1) {
      throw Exception('Bebê não encontrado.');
    }

    perfis[indice] = {
      'id': id,
      'nome': nome,
      'nascimento': nascimento.toIso8601String(),
    };

    await salvarPerfis(perfis);
  }

  static Future<void> excluirBebe(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final perfis = await carregarPerfis();

    if (perfis.length <= 1) {
      throw Exception(
        'Não é possível excluir o último bebê.',
      );
    }

    if (!perfis.any((bebe) => bebe['id'] == id)) {
      throw Exception('Bebê não encontrado.');
    }

    final selecionado = await carregarSelecionado();

    final restantes = perfis
        .where((bebe) => bebe['id'] != id)
        .toList();

    if (selecionado == id) {
      await salvarSelecionado(restantes.first['id']!);
    }

    await salvarPerfis(restantes);

    for (final tipo in tipos) {
      await prefs.remove(chaveAtividades(id, tipo));
    }

    await prefs.remove('br_foto_$id');
  }
}
