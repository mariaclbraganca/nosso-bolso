/// Lê os avisos de Pix do Nubank. Dart puro, com teste.
library;

import '../utils/moeda.dart';

typedef PixLido = ({bool recebido, double valor, String nome});

const _v = r'R\$\s*([\d.,]*\d)';
const _pix = r'(?:pix|transfer[êe]ncia)';

RegExp _r(String s) => RegExp(s, caseSensitive: false);

/// "Você recebeu uma transferência de R$ 0,10 de Ana." e "Recebemos sua
/// transferência de R$ 0,01." (sem remetente). Vira receita sem perguntar,
/// então só vale com o texto exato.
final _recebido = _r('(?:voc[êe]\\s+recebeu\\s+(?:uma?\\s+)?$_pix\\s+de|recebemos\\s+sua\\s+transfer[êe]ncia\\s+de)\\s+$_v(?:\\s+de\\s+(.+?))?(?:\\.+\\s*\$|\\s*\$)');

final _enviados = [
  // "Você enviou R$ 50,00 para Ana" e "Você fez um Pix de R$ 50,00 para Ana"
  _r('voc[êe]\\s+(?:pagou|enviou|transferiu|fez)\\s+(?:(?:uma?\\s+)?$_pix\\s+(?:de|no valor de)\\s+)?$_v\\s+(?:para|pra)\\s+(.+)'),
  // "Sua transferência de R$ 50,00 para Ana foi realizada", "Pix enviado: R$ 50,00 para Ana"
  _r('$_pix(?:\\s+(?:enviad|realizad|conclu[íi]d|feit)[oa])?\\s*[:,.!-]?\\s*(?:de|no valor de)?\\s*$_v\\s+(?:para|pra)\\s+(.+)'),
];
final _enviadoNomeAntes = _r('$_pix\\s+enviad[oa]\\s+(?:para|pra)\\s+(.+?)[,:.-]?\\s+(?:no valor de\\s+|de\\s+)?$_v');

/// Ainda não saiu dinheiro, ou ele voltou.
final _naoAconteceu = _r(r'agendad|n[ãa]o\s+(?:foi|conseg)|falh|cancelad|devolv|estorn|recusad|em an[áa]lise|pendente');

PixLido? lerPixNubank(String texto) {
  final t = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
  final r = _recebido.firstMatch(t);
  if (r != null) return _monta(true, r.group(1)!, r.group(2) ?? 'Pix recebido');
  if (_naoAconteceu.hasMatch(t)) return null;
  for (final e in _enviados) {
    final m = e.firstMatch(t);
    if (m != null) return _monta(false, m.group(1)!, m.group(2)!);
  }
  final m = _enviadoNomeAntes.firstMatch(t);
  return m == null ? null : _monta(false, m.group(2)!, m.group(1)!);
}

PixLido? _monta(bool recebido, String valor, String nome) {
  final v = parseMoeda(valor);
  final n = nome
      .split(_r(r'\s+(?:foi|com sucesso|via pix|pelo pix|em \d)|[.!;]\s|[.!…]+\s*$'))
      .first
      .trim();
  return v <= 0 || n.isEmpty ? null : (recebido: recebido, valor: v, nome: n);
}

bool falaDePix(String texto) => _r('\\b$_pix').hasMatch(texto);

/// Só o formato do aviso, sem valor nem nome de ninguém: serve para o app
/// aprender um texto novo sem mandar dado da família para fora.
String formatoDoAviso(String texto) => texto
    .replaceAll(RegExp(r'\d'), '0')
    .replaceAllMapped(_r(r'\b(para|pra)\s+(?!R\$).+?(?=\s+(?:foi|no|com|em)\b|[.,!;:]|$)'), (m) => '${m[1]} NOME')
    .replaceAllMapped(RegExp(r'[A-ZÀ-Ú][\wÀ-ú]*'), (m) => _conhecidas.contains(m[0]!.toLowerCase()) ? m[0]! : 'NOME')
    .replaceAll(RegExp(r'NOME(?:\s+(?:d[aeo]s?\s+)?NOME)+'), 'NOME');

/// Palavras de aviso que podem ficar; o resto com maiúscula é tratado como nome.
const _conhecidas = {
  'r', 'pix', 'nubank', 'você', 'voce', 'sua', 'seu', 'tudo', 'transferência', 'transferencia', 'enviada', 'enviado', 'realizada', 'realizado',
  'recebida', 'recebido', 'recebemos', 'enviamos', 'pagamento', 'comprovante', 'confira', 'veja', 'olá', 'oi', 'pronto', 'dinheiro', 'nome', 'o', 'a',
};
