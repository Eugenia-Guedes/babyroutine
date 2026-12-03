
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class FotoBebeStorage {
  static const int limiteBytes = 500 * 1024;

  static String chave(String bebeId) => 'br_foto_$bebeId';

  static bool imagemValida(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > limiteBytes) {
      return false;
    }

    final jpeg = bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;

    final png = bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;

    final webp = bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';

    return jpeg || png || webp;
  }

  static bool base64Valido(String texto) {
    try {
      return imagemValida(base64Decode(texto));
    } catch (_) {
      return false;
    }
  }

  static Future<Uint8List?> carregar(String bebeId) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(chave(bebeId));

    if (texto == null || texto.isEmpty) return null;

    try {
      final bytes = base64Decode(texto);
      return imagemValida(bytes) ? bytes : null;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> carregarBase64(String bebeId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(chave(bebeId));
  }

  static Future<void> salvarBase64(
    String bebeId,
    String? conteudo,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    if (conteudo == null || conteudo.isEmpty) {
      await prefs.remove(chave(bebeId));
      return;
    }

    if (!base64Valido(conteudo)) {
      throw const FormatException(
        'Foto inválida ou maior que 500 KB.',
      );
    }

    final ok = await prefs.setString(chave(bebeId), conteudo);

    if (!ok) {
      throw Exception('Não foi possível salvar a foto.');
    }
  }

  static Uint8List compactarFoto(Uint8List bytes) {
    final imagem = img.decodeImage(bytes);

    if (imagem == null) {
      throw Exception(
        'Não foi possível abrir a imagem selecionada.',
      );
    }

    var larguraMaxima = 800;
    var qualidade = 85;

    while (true) {
      final redimensionada = imagem.width > larguraMaxima ||
              imagem.height > larguraMaxima
          ? img.copyResize(
              imagem,
              width: imagem.width >= imagem.height
                  ? larguraMaxima
                  : null,
              height: imagem.height > imagem.width
                  ? larguraMaxima
                  : null,
            )
          : imagem;

      final resultado = Uint8List.fromList(
        img.encodeJpg(
          redimensionada,
          quality: qualidade,
        ),
      );

      if (resultado.length <= limiteBytes) {
        return resultado;
      }

      if (qualidade > 45) {
        qualidade -= 10;
      } else if (larguraMaxima > 200) {
        larguraMaxima -= 100;
        qualidade = 85;
      } else {
        throw Exception(
          'Não foi possível compactar a foto para 500 KB.',
        );
      }
    }
  }

  static Future<bool> escolherFoto(String bebeId) async {
    final arquivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: [
        'jpg',
        'jpeg',
        'png',
        'webp',
      ],
    );

    if (arquivo == null) return false;

    final bytesOriginais = await arquivo.readAsBytes();

    final bytesCompactados = compactarFoto(bytesOriginais);

    await salvarBase64(
      bebeId,
      base64Encode(bytesCompactados),
    );

    return true;
  }
}