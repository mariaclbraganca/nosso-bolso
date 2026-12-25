import '../utils/moeda.dart';
import 'envio_captura.dart';

/// Aviso de boleto do Nubank: novo (conta a pagar) ou pago (baixa na conta).
/// Nenhum dos dois é compra: não passam pela fila de compras sem categoria.
typedef AvisoBoleto = ({String tipo, String emissor, double valor});

// "Você tem um novo boleto" + "EMPRESA S/A - R$ 683,94"
final _novo = RegExp(r'novo boleto\s*[:.\n-]?\s*(.+?)\s*[-–—]\s*R\$\s*([\d.]*\d,\d{2})', caseSensitive: false, dotAll: true);
// "Boleto pago com sucesso" + "Seu pagamento de R$ 400,00 para EMPRESA foi realizado com sucesso."
final _pago = RegExp(
  r'boleto pago com sucesso.*?pagamento de\s+R\$\s*([\d.]*\d,\d{2})\s+para\s+(.+?)\s*(?:\bfoi\b|\.{2,}|…|\.?\s*$)',
  caseSensitive: false,
  dotAll: true,
);

/// Lê o texto da notificação. Null = não é aviso de boleto.
AvisoBoleto? lerAvisoBoleto(String texto) {
  AvisoBoleto? montar(String tipo, String? emissor, String? valor) {
    final nome = (emissor ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final v = parseMoeda(valor ?? '');
    return nome.length < 2 || v <= 0 ? null : (tipo: tipo, emissor: nome, valor: v);
  }

  final n = _novo.firstMatch(texto);
  if (n != null) return montar('novo', n.group(1), n.group(2));
  final p = _pago.firstMatch(texto);
  if (p != null) return montar('pago', p.group(2), p.group(1));
  return null;
}

/// Manda o aviso ao servidor, que reconhece a conta ou pergunta no Planejar.
Future<void> enviarAvisoBoleto(AvisoBoleto a, DateTime quando) => enviarCaptura('/api/v1/boletos/avisos', {
      'tipo': a.tipo,
      'emissor': a.emissor,
      'valor': a.valor,
      'data': quando.toIso8601String().substring(0, 10),
    });
