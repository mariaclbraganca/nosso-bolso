/// Janela de escolher arquivo do navegador; no celular quem abre é o Android.
library;

export 'escolher_pdf_celular.dart' if (dart.library.js_interop) 'escolher_pdf_web.dart';
