/// No celular, o próprio sistema descomprime; no navegador, em Dart puro.
library;

export 'descomprimir_io.dart' if (dart.library.js_interop) 'descomprimir_web.dart';
