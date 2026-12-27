/// Como a nota fiscal diz que a compra foi paga.
library;

const _rotulos = {
  'cartao de credito': 'credito',
  'cartao de debito': 'debito',
  'pagamento instantaneo': 'pix',
  'pix': 'pix',
  'vale alimentacao': 'va',
};

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàâã]'), 'a')
    .replaceAll(RegExp('[éê]'), 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp('[óôõ]'), 'o')
    .replaceAll('ç', 'c')
    .trim();

/// Lê só o trecho entre "Forma de pagamento" e "Troco" do texto da SEFAZ.
/// Devolve null (e o app pergunta) quando não acha, não reconhece ou há mais
/// de uma forma: errar aqui descontaria do saldo o que vai para a fatura.
String? formaDoCupom(String textoNota) {
  final linhas = textoNota.split('\n').map(_norm).toList();
  final inicio = linhas.indexWhere((l) => l.startsWith('forma de pagamento'));
  if (inicio < 0) return null;
  final formas = <String?>{};
  for (final l in linhas.skip(inicio + 1).take(20)) {
    if (l.startsWith('troco') || l.startsWith('informac')) break;
    if (l.isEmpty || l.startsWith('valor pago') || RegExp(r'^[r$\s\d.,]+$').hasMatch(l)) continue;
    formas.add(_rotulos.entries.where((r) => l.startsWith(r.key)).firstOrNull?.value);
  }
  return formas.length == 1 ? formas.single : null;
}
