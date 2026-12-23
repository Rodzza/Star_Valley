import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Arquivo escolhido pela pessoa. Os bytes só são lidos depois de conferir o tamanho.
class PickedFile {
  const PickedFile(this.name, this.size, this.read);

  final String name;
  final int size;
  final Future<Uint8List> Function() read;
}

/// Janelas do Android para escolher e salvar arquivos. Não pede permissão de armazenamento.
class DeviceFiles {
  const DeviceFiles();

  /// Nulo quando a pessoa desiste. Sem filtro de tipo: o save do jogo não tem extensão.
  Future<PickedFile?> pick() async {
    final f = await FilePicker.pickFile();
    return f == null ? null : PickedFile(f.name, await f.length() ?? 0, f.readAsBytes);
  }

  /// Falso quando a pessoa desiste.
  Future<bool> save(String name, Uint8List bytes) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: 'application/json') != null;
}
