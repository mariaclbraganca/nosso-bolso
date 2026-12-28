import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// null se desistiu. O arquivo é lido aqui mesmo e não vai a lugar nenhum.
Future<Uint8List?> escolherPdfNoNavegador() {
  final pronto = Completer<Uint8List?>(), campo = web.document.createElement('input') as web.HTMLInputElement..type = 'file';
  // No celular, um PDF baixado pode vir sem o tipo e ficaria apagado na lista.
  if (!web.window.navigator.userAgent.contains('Mobile')) campo.accept = '.pdf,application/pdf';
  campo.style.display = 'none';
  void fim(Uint8List? b) {
    campo.remove();
    if (!pronto.isCompleted) pronto.complete(b);
  }

  campo
    ..onchange = ((web.Event _) {
      final f = campo.files?.item(0);
      if (f == null) return fim(null);
      f.arrayBuffer().toDart.then((b) => fim(b.toDart.asUint8List()), onError: (_) => fim(Uint8List(0)));
    }).toJS
    ..oncancel = ((web.Event _) => fim(null)).toJS;
  web.document.body!.append(campo);
  campo.click();
  return pronto.future;
}
