import 'dart:convert';
import 'dart:io' show ZLibDecoder;

List<int> descomprimir(List<int> b) {
  final saida = <int>[];
  final porta = ZLibDecoder().startChunkedConversion(ByteConversionSink.withCallback(saida.addAll));
  try {
    porta.add(b);
    porta.close();
  } catch (_) {/* fim cortado: vale o que já saiu */}
  return saida;
}
