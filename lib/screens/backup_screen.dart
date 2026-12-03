
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/bebes_storage.dart';
import '../services/foto_bebe_storage.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool processando = false;

  void mensagem(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> gravar(
    SharedPreferences prefs,
    String chave,
    String valor,
  ) async {
    if (!await prefs.setString(chave, valor)) {
      throw Exception('Falha ao gravar $chave');
    }
  }

  Future<void> exportarBackup() async {
    if (processando) return;
    setState(() => processando = true);

    try {
      await BebesStorage.migrarDadosAntigos();

      final perfis = await BebesStorage.carregarPerfis();
      final selecionado =
          await BebesStorage.carregarSelecionado();

      final bebes = <Map<String, dynamic>>[];

      for (final perfil in perfis) {
        final id = perfil['id']!;
        final atividades = <String, dynamic>{};

        for (final tipo in BebesStorage.tipos) {
          atividades[tipo] =
              await BebesStorage.carregarAtividades(id, tipo);
        }

        final foto = await FotoBebeStorage.carregarBase64(id);

        bebes.add({
          'id': id,
          'nome': perfil['nome'] ?? '',
          'nascimento': perfil['nascimento'] ?? '',
          'foto': foto,
          'atividades': atividades,
        });
      }

      final backup = {
        'aplicativo': 'BabyRoutine',
        'versaoBackup': 2,
        'criadoEm': DateTime.now().toIso8601String(),
        'bebeSelecionadoId': selecionado,
        'bebes': bebes,
      };

      final texto =
          const JsonEncoder.withIndent('  ').convert(backup);
      final bytes = Uint8List.fromList(utf8.encode(texto));

      final agora = DateTime.now();
      final data =
          '${agora.year}'
          '${agora.month.toString().padLeft(2, '0')}'
          '${agora.day.toString().padLeft(2, '0')}_'
          '${agora.hour.toString().padLeft(2, '0')}'
          '${agora.minute.toString().padLeft(2, '0')}'
          '${agora.second.toString().padLeft(2, '0')}';

      await FileSaver.instance.saveFile(
        name: 'babyroutine_backup_$data',
        bytes: bytes,
        fileExtension: 'json',
        mimeType: MimeType.json,
      );

      mensagem('Backup exportado. Confira seus Downloads.');
    } catch (erro) {
      mensagem('Erro ao exportar backup: $erro');
    } finally {
      if (mounted) setState(() => processando = false);
    }
  }

  Map<String, String> validarRegistro(
    dynamic registro,
    String tipo,
  ) {
    if (registro is! Map) {
      throw const FormatException('Atividade inválida.');
    }

    final resultado = <String, String>{};

    for (final item in registro.entries) {
      if (item.key is! String || item.value is! String) {
        throw const FormatException(
          'Os campos das atividades devem ser textos.',
        );
      }
      resultado[item.key as String] = item.value as String;
    }

    if (resultado['tipo'] != tipo) {
      throw FormatException('Tipo de atividade inválido: $tipo');
    }

    final data = resultado['data'];
    if (data != null && DateTime.tryParse(data) == null) {
      throw const FormatException(
        'Data inválida em uma atividade.',
      );
    }

    return resultado;
  }

  Map<String, dynamic> validarAtividades(dynamic origem) {
    if (origem is! Map) {
      throw const FormatException('Atividades inválidas.');
    }

    const tiposRegistro = {
      'mamadeiras': 'mamadeira',
      'sonos': 'sono',
      'alimentacoes': 'alimentacao',
      'fraldas': 'fralda',
    };

    final resultado = <String, dynamic>{};

    for (final tipo in BebesStorage.tipos) {
      final lista = origem[tipo];
      if (lista is! List) {
        throw FormatException('Lista ausente: $tipo');
      }

      resultado[tipo] = lista
          .map((item) => validarRegistro(
                item,
                tiposRegistro[tipo]!,
              ))
          .toList();
    }

    return resultado;
  }

  String validarNascimento(dynamic valor) {
    if (valor == null || valor == '') return '';

    if (valor is! String ||
        DateTime.tryParse(valor) == null) {
      throw const FormatException(
        'Data de nascimento inválida.',
      );
    }

    return valor;
  }

  Map<String, dynamic> validarBackup(dynamic conteudo) {
    if (conteudo is! Map ||
        conteudo['aplicativo'] != 'BabyRoutine') {
      throw const FormatException(
        'Arquivo não reconhecido como backup BabyRoutine.',
      );
    }

    if (conteudo['versaoBackup'] == 1) {
      final perfil = conteudo['perfil'];

      if (perfil is! Map ||
          perfil['nomeBebe'] is! String) {
        throw const FormatException(
          'Perfil do backup antigo inválido.',
        );
      }

      const id = 'bebe_importado_v1';

      return {
        'bebeSelecionadoId': id,
        'bebes': <Map<String, dynamic>>[
          {
            'id': id,
            'nome': perfil['nomeBebe'] as String,
            'nascimento': validarNascimento(
              perfil['nascimentoBebe'],
            ),
            'foto': null,
            'atividades': validarAtividades(
              conteudo['atividades'],
            ),
          },
        ],
      };
    }

    if (conteudo['versaoBackup'] != 2) {
      throw const FormatException(
        'Versão de backup não suportada.',
      );
    }

    final lista = conteudo['bebes'];

    if (lista is! List || lista.isEmpty) {
      throw const FormatException(
        'O backup não contém bebês.',
      );
    }

    final ids = <String>{};
    final bebes = <Map<String, dynamic>>[];

    for (final item in lista) {
      if (item is! Map ||
          item['id'] is! String ||
          item['nome'] is! String) {
        throw const FormatException(
          'Perfil de bebê inválido.',
        );
      }

      final id = item['id'] as String;

      if (id.isEmpty ||
          !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id) ||
          !ids.add(id)) {
        throw const FormatException(
          'Identificador inválido ou duplicado.',
        );
      }

      final foto = item['foto'];

      if (foto != null) {
        if (foto is! String ||
            !FotoBebeStorage.base64Valido(foto)) {
          throw const FormatException(
            'Foto inválida ou maior que 500 KB.',
          );
        }
      }

      bebes.add({
        'id': id,
        'nome': item['nome'] as String,
        'nascimento': validarNascimento(
          item['nascimento'],
        ),
        'foto': foto,
        'atividades': validarAtividades(
          item['atividades'],
        ),
      });
    }

    final selecionado = conteudo['bebeSelecionadoId'];

    if (selecionado is! String ||
        !ids.contains(selecionado)) {
      throw const FormatException(
        'Bebê selecionado inválido.',
      );
    }

    return {
      'bebeSelecionadoId': selecionado,
      'bebes': bebes,
    };
  }

  Future<bool> confirmarRestauracao(int quantidade) async {
    if (!mounted) return false;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restaurar backup?'),
            content: Text(
              'O arquivo contém $quantidade '
              '${quantidade == 1 ? 'bebê' : 'bebês'}.\n\n'
              'Os perfis, fotos e registros atuais '
              'serão substituídos pelos dados do backup.\n\n'
              'Deseja continuar?',
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(context, true),
                child: const Text('Restaurar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  bool chaveGerenciada(String chave) {
    return chave == BebesStorage.chavePerfis ||
        chave == BebesStorage.chaveSelecionado ||
        chave == BebesStorage.chaveMigrado ||
        chave.startsWith('br_foto_') ||
        (chave.startsWith('br_') &&
            BebesStorage.tipos.any(
              (tipo) => chave.endsWith('_$tipo'),
            ));
  }

  Future<void> aplicarRestauracao(
    Map<String, dynamic> backup,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final bebes =
        backup['bebes'] as List<Map<String, dynamic>>;

    final perfis = <Map<String, String>>[];
    final novosDados = <String, String>{};

    for (final bebe in bebes) {
      final id = bebe['id'] as String;

      perfis.add({
        'id': id,
        'nome': bebe['nome'] as String,
        'nascimento': bebe['nascimento'] as String,
      });

      final atividades =
          bebe['atividades'] as Map<String, dynamic>;

      for (final tipo in BebesStorage.tipos) {
        novosDados[
          BebesStorage.chaveAtividades(id, tipo)
        ] = jsonEncode(atividades[tipo]);
      }

      final foto = bebe['foto'];
      if (foto is String && foto.isNotEmpty) {
        novosDados[FotoBebeStorage.chave(id)] = foto;
      }
    }

    novosDados[BebesStorage.chavePerfis] =
        jsonEncode(perfis);
    novosDados[BebesStorage.chaveSelecionado] =
        backup['bebeSelecionadoId'] as String;

    final chavesAtuais =
        prefs.getKeys().where(chaveGerenciada).toSet();

    final chavesAfetadas = {
      ...chavesAtuais,
      ...novosDados.keys,
      BebesStorage.chaveMigrado,
    };

    final anteriores = <String, Object?>{};

    for (final chave in chavesAfetadas) {
      anteriores[chave] = prefs.get(chave);
    }

    try {
      // Primeiro grava registros e fotos.
      for (final entrada in novosDados.entries) {
        if (entrada.key == BebesStorage.chavePerfis ||
            entrada.key == BebesStorage.chaveSelecionado) {
          continue;
        }

        await gravar(
          prefs,
          entrada.key,
          entrada.value,
        );
      }

      // Depois atualiza os perfis e a seleção.
      await gravar(
        prefs,
        BebesStorage.chavePerfis,
        novosDados[BebesStorage.chavePerfis]!,
      );

      await gravar(
        prefs,
        BebesStorage.chaveSelecionado,
        novosDados[BebesStorage.chaveSelecionado]!,
      );

      if (!await prefs.setBool(
        BebesStorage.chaveMigrado,
        true,
      )) {
        throw Exception('Erro ao finalizar restauração.');
      }

      // Remove fotos e registros de perfis antigos
      // que não fazem parte do arquivo restaurado.
      for (final chave in chavesAtuais) {
        if (chave == BebesStorage.chavePerfis ||
            chave == BebesStorage.chaveSelecionado ||
            chave == BebesStorage.chaveMigrado ||
            novosDados.containsKey(chave)) {
          continue;
        }

        if (!await prefs.remove(chave)) {
          throw Exception('Erro ao remover $chave');
        }
      }
    } catch (erro) {
      // Tenta recuperar os valores anteriores.
      // SharedPreferences não é transacional.
      var reversaoFalhou = false;

      for (final entrada in anteriores.entries) {
        try {
          final valor = entrada.value;
          bool ok;

          if (valor == null) {
            ok = await prefs.remove(entrada.key);
          } else if (valor is String) {
            ok = await prefs.setString(
              entrada.key,
              valor,
            );
          } else if (valor is bool) {
            ok = await prefs.setBool(
              entrada.key,
              valor,
            );
          } else {
            ok = false;
          }

          if (!ok) reversaoFalhou = true;
        } catch (_) {
          reversaoFalhou = true;
        }
      }

      if (reversaoFalhou) {
        throw Exception(
          'Falha na restauração e na reversão dos dados. '
          'Preserve seu arquivo JSON original. '
          'Erro inicial: $erro',
        );
      }

      rethrow;
    }
  }

  Future<void> restaurarBackup() async {
    if (processando) return;
    setState(() => processando = true);

    try {
      // Compatível com file_picker 13.1.0.
      final arquivo = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (arquivo == null) return;

      final bytes = await arquivo.readAsBytes();

      if (bytes.length > 10 * 1024 * 1024) {
        throw const FormatException(
          'Arquivo maior que 10 MB.',
        );
      }

      final conteudo = jsonDecode(utf8.decode(bytes));
      final backup = validarBackup(conteudo);

      final bebes =
          backup['bebes'] as List<Map<String, dynamic>>;

      final confirmou =
          await confirmarRestauracao(bebes.length);

      if (!confirmou) return;

      await aplicarRestauracao(backup);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (erro) {
      mensagem('Não foi possível restaurar: $erro');
    } finally {
      if (mounted) {
        setState(() => processando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup e restauração'),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.cloud_sync_outlined,
                size: 70,
                color: Color(0xFF9C5368),
              ),
              const SizedBox(height: 18),
              const Text(
                'Proteja os registros dos seus bebês',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Exporte os perfis, fotos e atividades '
                'ou restaure um backup salvo anteriormente.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.download_outlined,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Exportar backup',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Salva todos os bebês, fotos '
                        'e registros em um arquivo JSON.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: processando
                              ? null
                              : exportarBackup,
                          icon: const Icon(Icons.download),
                          label: const Text('Exportar backup'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.upload_file_outlined,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Restaurar backup',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Recupera um backup antigo ou atual. '
                        'Os dados existentes serão substituídos.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: processando
                              ? null
                              : restaurarBackup,
                          icon: const Icon(Icons.restore),
                          label: const Text('Restaurar backup'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (processando) ...[
                const SizedBox(height: 25),
                const Center(
                  child: CircularProgressIndicator(),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'O arquivo JSON contém informações '
                'pessoais e fotos. Guarde-o em local seguro.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
