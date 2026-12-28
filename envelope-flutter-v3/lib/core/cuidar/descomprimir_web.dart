import 'package:archive/archive.dart' show Inflate;

/// Os dois primeiros bytes são o cabeçalho do zlib. Fim cortado: vale o que já saiu.
List<int> descomprimir(List<int> b) => b.length < 3 ? const [] : Inflate(b.sublist(2)).getBytes();
