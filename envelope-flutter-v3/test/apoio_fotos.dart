import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pasta das fotos; vazia = as fotos não rodam (uso local, para conferir o visual).
final pastaFotos = Platform.environment['FOTOS'] ?? '';

Future<void> carregarLetras() async {
  final raiz = '${File(Platform.resolvedExecutable).parent.parent.parent.path}/artifacts/material_fonts';
  final base = Directory(raiz).existsSync() ? raiz : '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> ler(String f) async => ByteData.sublistView(File('$base/$f').readAsBytesSync());
  for (final fam in ['BricolageGrotesque', 'Figtree']) {
    for (final p in ['regular', '400', '500', '600', '700', '800']) {
      final f = ['600', '700', '800'].contains(p) ? 'roboto-bold.ttf' : 'roboto-regular.ttf';
      await (FontLoader('${fam}_$p')..addFont(ler(f))).load();
    }
  }
  await (FontLoader('MaterialIcons')..addFont(ler('materialicons-regular.otf'))).load();
}

Future<void> foto(WidgetTester t, String nome) => t.runAsync(() async {
      if (pastaFotos.isEmpty) return;
      final camada = t.binding.renderViews.first.debugLayer! as OffsetLayer;
      final img = await camada.toImage(Offset.zero & t.view.physicalSize);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$pastaFotos/$nome.png').writeAsBytesSync(b!.buffer.asUint8List());
    });
