/// Cupom de papel lido pela foto. A IA só sugere: a pessoa confere o total
/// antes de guardar (o valor da compra é o total da nota, nunca a soma).
library;

import 'dart:convert';

const perguntaCupom = '''Estas fotos são do mesmo cupom fiscal brasileiro, na ordem, de cima para baixo.
Leia TODAS as linhas de produto. Se uma linha aparece em duas fotos, conte uma vez só. Não invente: o que não der para ler fica de fora.
Responda só JSON:
{"supermercado":"nome da loja","data_compra":"AAAA-MM-DD","valor_total":0.0,"forma_pagamento":null,"cortado":false,"itens":[{"nome_original":"como está no papel","nome_padronizado":"nome sem abreviação","quantidade":1,"unidade":"un","valor_unitario":0.0,"valor_total_item":0.0,"categoria":"Outros"}]}
valor_total = o "Valor a pagar" ou "Total" impresso, já com desconto. NÃO some os itens; se não estiver visível, use null.
data_compra = a data da compra impressa; se não estiver visível, null.
forma_pagamento = credito, debito, pix ou va (vale-alimentação), só se estiver escrito; mais de uma forma, ou dúvida: null.
unidade = un, kg, L, pct ou cx. Números com ponto decimal.
categoria = uma de: Proteínas, Carboidratos, Hortifrúti, Laticínios, Padaria, Bebidas, Lanches, Temperos e Condimentos, Limpeza, Higiene Pessoal, Congelados, Grãos e Cereais, Outros.
cortado = true se falta um pedaço do cupom ou parte está ilegível.''';

/// Corpo do pedido à IA, com uma ou mais partes do cupom.
Map<String, dynamic> pedidoDoCupom(List<({String tipo, List<int> bytes})> fotos) => {
      'contents': [
        {
          'parts': [
            for (final f in fotos) {'inline_data': {'mime_type': f.tipo, 'data': base64Encode(f.bytes)}},
            {'text': perguntaCupom},
          ],
        },
      ],
      'generationConfig': {'temperature': 0},
    };

double _n(Object? v) => v is num && v.isFinite && v > 0 ? v.toDouble() : 0;
String _t(Object? v) => v is String ? v.trim() : '';

class CupomLido {
  CupomLido._(this.loja, this.data, this.total, this.forma, this.cortado, this.itens);

  /// Aceita a resposta torta da IA; [hoje] corta data no futuro.
  factory CupomLido.de(Map<String, dynamic> m, DateTime hoje) {
    final d = DateTime.tryParse(_t(m['data_compra']));
    final valeData = d != null && !d.isAfter(hoje) && hoje.difference(d).inDays <= 366;
    final f = m['forma_pagamento'];
    return CupomLido._(
      _t(m['supermercado']),
      valeData ? DateTime(d.year, d.month, d.day) : null,
      _n(m['valor_total']),
      const {'credito', 'debito', 'pix', 'va'}.contains(f) ? f as String : null,
      m['cortado'] == true,
      [
        for (final i in m['itens'] is List ? m['itens'] as List : const [])
          if (i is Map && (_t(i['nome_original']).isNotEmpty || _t(i['nome_padronizado']).isNotEmpty))
            {
              for (final k in const ['nome_original', 'nome_padronizado', 'categoria', 'unidade'])
                if (_t(i[k]).isNotEmpty) k: _t(i[k]),
              'quantidade': _n(i['quantidade']) == 0 ? 1.0 : _n(i['quantidade']),
              'valor_unitario': _n(i['valor_unitario']),
              'valor_total_item': _n(i['valor_total_item']),
            },
      ],
    );
  }

  final String loja;
  final DateTime? data;
  final double total;
  final String? forma;
  final bool cortado;
  final List<Map<String, dynamic>> itens;

  double get soma => itens.fold(0.0, (s, i) => s + (i['valor_total_item'] as double));

  /// O que a pessoa precisa olhar no papel antes de guardar; null = tudo bate.
  String? aviso(double total, String Function(double) brl) {
    if (total <= 0) return 'Não achei o total. Olhe no papel e escreva o valor.';
    if (cortado) return 'Parece que falta um pedaço do cupom. Confira o total no papel.';
    if ((soma - total).abs() > .05) {
      return 'Os itens que li somam ${brl(soma)}. Confira o total no papel: pode ser desconto ou um item que não li.';
    }
    return null;
  }

  /// O que vai para o servidor, com o que a pessoa conferiu na tela.
  Map<String, dynamic> extraido({required String loja, required DateTime data, required double total}) => {
        'supermercado': loja.trim().isEmpty ? 'Compra' : loja.trim(),
        'data_compra': data.toIso8601String().substring(0, 10),
        'valor_total': total,
        'itens': itens,
      };
}
