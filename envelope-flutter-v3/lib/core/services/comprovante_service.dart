import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../constants.dart';
import '../plano/plano_mes.dart' show CaixaDoMes;
import 'gemini_decision_service.dart';
import 'gemini_key_service.dart';

/// O que o comprovante diz: valor pago, data e para quem.
typedef DadosComprovante = ({double valor, String? data, String favorecido});

/// Conta escolhida para o comprovante e de onde veio a escolha.
typedef ContaDoComprovante = ({Map<String, dynamic> conta, double confianca, bool porIa});

/// Comprovante de pagamento: o Gemini lê a imagem/PDF, o Gemini Decision 2
/// escolhe a conta entre as pendentes, e sem IA casa pelo valor.
class ComprovanteService {
  ComprovanteService._();

  /// Lê o comprovante. Null se a IA não respondeu (o usuário escolhe a conta à mão).
  static Future<DadosComprovante?> ler(Uint8List bytes, String mime) async {
    try {
      final resp = await GeminiKeyService.post({
        'contents': [
          {
            'parts': [
              {
                'text': 'Comprovante de pagamento brasileiro (Pix, boleto, TED ou débito). '
                    'Responda JSON {"valor": number, "data": "YYYY-MM-DD", "favorecido": string} '
                    'com o valor efetivamente pago, a data do pagamento e quem recebeu.'
              },
              {'inline_data': {'mime_type': mime, 'data': base64Encode(bytes)}},
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0},
      }, timeout: const Duration(seconds: 40));
      if (resp.statusCode != 200) return null;
      final texto = (jsonDecode(resp.body) as Map)['candidates'][0]['content']['parts'][0]['text'] as String;
      final j = jsonDecode(texto.trim()) as Map<String, dynamic>;
      final valor = (j['valor'] as num?)?.toDouble();
      if (valor == null || valor <= 0) return null;
      return (valor: valor, data: j['data'] as String?, favorecido: (j['favorecido'] ?? '').toString());
    } catch (e) {
      debugPrint('Comprovante: leitura falhou: $e');
      return null;
    }
  }

  /// Conta paga pelo comprovante, entre as [pendentes]. O Decision 2 decide
  /// com o favorecido e o valor; sem resposta, vale a conta de mesmo valor.
  static Future<ContaDoComprovante?> escolherConta(DadosComprovante d, List<Map<String, dynamic>> pendentes) async {
    if (pendentes.isEmpty) return null;
    // Opções pelo índice: boleto do MongoDB vem com '_id', fixo com 'id'.
    final porId = {for (var i = 0; i < pendentes.length; i++) 'conta_${i.toString().padLeft(3, '0')}': pendentes[i]};
    final ia = await GeminiDecisionService.escolher(
      instrucoes: 'Qual destas contas da família foi paga por este comprovante?',
      entrada: 'Comprovante: pago ${d.valor.toStringAsFixed(2)} reais em ${d.data ?? 'data não lida'} para "${d.favorecido}".',
      opcoes: {
        for (final e in porId.entries)
          e.key: '${e.value['nome']}, valor ${_falta(e.value).toStringAsFixed(2)} reais'
              '${e.value['observacao'] != null ? ', ${e.value['observacao']}' : ''}',
      },
    );
    if (ia != null && porId[ia.escolha] != null) {
      return (conta: porId[ia.escolha]!, confianca: ia.confianca, porIa: true);
    }
    final porValor = casarPorValor(d.valor, pendentes);
    return porValor == null ? null : (conta: porValor, confianca: 0.6, porIa: false);
  }

  /// Sem IA: a conta pendente cujo valor que falta é igual ao pago (até 1 centavo);
  /// se houver mais de uma, nenhuma (o usuário escolhe).
  static Map<String, dynamic>? casarPorValor(double valor, List<Map<String, dynamic>> pendentes) {
    final iguais = [for (final c in pendentes) if ((_falta(c) - valor).abs() <= 0.01) c];
    return iguais.length == 1 ? iguais.first : null;
  }

  static double _falta(Map<String, dynamic> c) => ((c['valor'] as num?)?.toDouble() ?? 0) - CaixaDoMes.pagoDe(c);

  /// Guarda o comprovante no Storage (pasta da família) e marca no fixo.
  /// Falhar aqui não impede o pagamento: só fica sem o arquivo.
  static Future<bool> guardar(Uint8List bytes, String mime, String familiaId, Map<String, dynamic> conta) async {
    try {
      final ext = mime.contains('pdf') ? 'pdf' : (mime.contains('png') ? 'png' : 'jpg');
      final caminho = '$familiaId/${conta['id'] ?? conta['_id']}/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await supabase.storage.from('comprovantes').uploadBinary(caminho, bytes);
      if (conta['origem'] == 'fixo') {
        await supabase
            .from('gastos_fixos')
            .update({'comprovante_url': caminho, 'comprovante_em': DateTime.now().toUtc().toIso8601String()})
            .eq('id', conta['id'])
            .eq('familia_id', familiaId);
      }
      return true;
    } catch (e) {
      debugPrint('Comprovante: não guardei o arquivo: $e');
      return false;
    }
  }
}
