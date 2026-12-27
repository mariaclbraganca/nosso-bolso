import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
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

  static Map<String, dynamic> _pedido(Uint8List bytes, String mime, {required bool direto}) => {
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
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0,
          // Ler três campos não pede raciocínio longo: sem ele, responde antes.
          if (direto) 'thinkingConfig': {'thinkingBudget': 0},
        },
      };

  /// Lê o comprovante. Insiste quando o serviço está ocupado. Null se não
  /// respondeu (a pessoa informa à mão).
  static Future<DadosComprovante?> ler(Uint8List bytes, String mime,
      {Future<http.Response> Function(Map<String, dynamic> corpo)? enviar, Duration pausa = const Duration(seconds: 1)}) async {
    final post = enviar ?? (c) => GeminiKeyService.post(c, timeout: const Duration(seconds: 25));
    var direto = true;
    for (var vez = 0; vez < 3; vez++) {
      try {
        final resp = await post(_pedido(bytes, mime, direto: direto));
        if (resp.statusCode == 200) return _dados(resp.body);
        if (resp.statusCode == 400 && direto) {
          direto = false; // o serviço não aceitou a opção: pede do jeito antigo
          continue;
        }
        if (resp.statusCode < 500) return null;
      } catch (e) {
        debugPrint('Comprovante: leitura falhou: $e');
        if (e is! TimeoutException) return null;
        if (vez > 0) return null; // duas esperas longas já bastam
      }
      if (vez < 2) await Future<void>.delayed(pausa * (vez + 1));
    }
    return null;
  }

  static DadosComprovante? _dados(String corpo) {
    final texto = (jsonDecode(corpo) as Map)['candidates'][0]['content']['parts'][0]['text'] as String;
    final j = jsonDecode(texto.trim()) as Map<String, dynamic>;
    final valor = (j['valor'] as num?)?.toDouble();
    if (valor == null || valor <= 0) return null;
    return (valor: valor, data: j['data'] as String?, favorecido: (j['favorecido'] ?? '').toString());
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
