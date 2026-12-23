import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Erro com uma mensagem pronta para mostrar à pessoa.
class PortraitException implements Exception {
  const PortraitException(this.message);

  final String message;
}

/// Maior lado da imagem guardada, para não pesar no armazenamento.
const portraitMaxSide = 900.0;
const _maxBytes = 15 * 1024 * 1024;

/// Confere se dá para usar a imagem escolhida na galeria. Lança [PortraitException].
Future<void> checkPortrait(Uint8List bytes) async {
  if (bytes.length > _maxBytes) throw const PortraitException('Imagem muito grande (máximo 15 MB).');
  try {
    (await ui.instantiateImageCodec(bytes, targetWidth: 1)).dispose();
  } catch (_) {
    throw const PortraitException('Não foi possível abrir essa imagem.');
  }
}

/// Formato em que a versão web grava os retratos.
String portraitDataUrl(Uint8List bytes) {
  final type = switch (bytes) {
    [0x89, 0x50, ...] => 'png',
    [0x52, 0x49, 0x46, 0x46, ...] => 'webp',
    [0x47, 0x49, 0x46, ...] => 'gif',
    _ => 'jpeg',
  };
  return 'data:image/$type;base64,${base64Encode(bytes)}';
}

/// Cor do fundo da imagem, para o painel combinar com ela. Nula se for transparente ou não abrir.
Future<ui.Color?> portraitBackground(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
    final image = (await codec.getNextFrame()).image;
    final pixels = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final color = pixels == null ? null : edgeColor(pixels.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    codec.dispose();
    return color;
  } catch (_) {
    return null;
  }
}

/// Mediana dos pixels da borda de cima e das laterais, até 70% da altura (o personagem costuma ocupar
/// a parte de baixo). Ignora transparentes; nula se a borda for toda transparente.
ui.Color? edgeColor(List<int> rgba, int width, int height) {
  final channels = [<int>[], <int>[], <int>[]];
  void take(int x, int y) {
    final i = (y * width + x) * 4;
    if (rgba[i + 3] < 128) return;
    for (var c = 0; c < 3; c++) {
      channels[c].add(rgba[i + c]);
    }
  }

  for (var x = 0; x < width; x++) {
    take(x, 0);
  }
  for (var y = 1; y < height * 7 ~/ 10; y++) {
    take(0, y);
    take(width - 1, y);
  }
  if (channels[0].isEmpty) return null;
  final [r, g, b] = [for (final c in channels) (c..sort())[c.length ~/ 2]];
  return ui.Color.fromARGB(255, r, g, b);
}

/// Fundo escuro pede molduras e texto da versão escura.
bool isDarkBackground(ui.Color c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b < 128 / 255;
