import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../plano/sugestao_orcamento.dart';
import 'gemini_key_service.dart';

/// Resultado para a tela: sugestões, um comentário geral e se veio da IA.
typedef SugestaoOrcamento = ({List<SugestaoCategoria> itens, String? comentario, bool porIa});

/// O Gemini lê os números que o app já calculou e devolve um valor e um
/// motivo curto por categoria. Qualquer falha (sem chave, sem rede, resposta
/// estranha) cai na sugestão pela média (FALLBACK_OBRIGATORIO).
class SugestaoOrcamentoIa {
  static Future<SugestaoOrcamento> pedir({
    required List<ResumoCategoria> resumos,
    required String nomeMes,
    required double disponivelParaCategorias,
  }) async {
    if (resumos.isEmpty) return (itens: const <SugestaoCategoria>[], comentario: null, porIa: false);
    try {
      final resp = await GeminiKeyService.post({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': _prompt(resumos, nomeMes, disponivelParaCategorias)}
            ],
          }
        ],
        'generationConfig': {'temperature': 0.3, 'responseMimeType': 'application/json'},
      }, timeout: const Duration(seconds: 45));
      if (resp.statusCode != 200) throw Exception('Gemini ${resp.statusCode}');
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final texto = data['candidates'][0]['content']['parts'][0]['text'] as String;
      final json = jsonDecode(geminiExtrairJson(texto)) as Map<String, dynamic>;
      final comentario = (json['comentario']?.toString() ?? '').trim();
      return (
        itens: validarSugestaoIa(resumos, json['sugestoes']),
        comentario: comentario.isEmpty ? null : comentario,
        porIa: true,
      );
    } catch (e) {
      debugPrint('SugestaoOrcamentoIa: sem IA ($e)');
      return (itens: sugestaoSemIa(resumos), comentario: null, porIa: false);
    }
  }

  static String _prompt(List<ResumoCategoria> resumos, String nomeMes, double disponivel) => '''
Você é o Astrix, assistente financeiro de uma família brasileira. Sugira o orçamento de $nomeMes
para cada categoria, com base nos gastos reais abaixo (valores em reais, já calculados; não refaça somas).

Regras:
- Use a média dos 3 meses como ponto de partida; considere se a categoria passou do orçado.
- Gasto que apareceu em só 1 dos 3 meses (presente, seguro, conserto) é pontual: sugira 0 ou um valor
  pequeno e diga no motivo que é um gasto pontual, para planejar à parte.
- Se um mês ficou muito acima dos outros, não aumente tanto o orçamento.
- Escreva valores no formato brasileiro: R\$ 1.234,56.
- O total para as categorias deve caber em R\$ ${disponivel.toStringAsFixed(2)} quando possível.
- Motivo: uma frase curta, em português, tom positivo e profissional, citando os números.
- Não invente categorias. Use exatamente os ids recebidos.

Categorias: ${jsonEncode([for (final r in resumos) r.paraIa()])}

Responda só JSON: {"sugestoes": [{"id": "...", "valor": 0, "motivo": "..."}], "comentario": "uma frase geral sobre o mês"}
''';
}
