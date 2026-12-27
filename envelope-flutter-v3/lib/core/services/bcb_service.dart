import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class TaxasBrasil {
  final double selicMensal;    // % a.m. ex: 1.08
  final double cdiMensal;      // % a.m. ex: 1.07
  final double ipcaAnual;      // % a.a. ex: 5.5
  final double? poupancaOficial; // % a.m. publicada pelo Banco Central
  final String dataReferencia; // ex: "jul/2026"

  const TaxasBrasil({
    required this.selicMensal,
    required this.cdiMensal,
    required this.ipcaAnual,
    required this.dataReferencia,
    this.poupancaOficial,
  });

  /// O Banco Central publica Selic e CDI em % ao ANO; as contas usam % ao mês.
  factory TaxasBrasil.doAno({
    required double selic,
    required double cdi,
    required double ipca,
    required String referencia,
    double? poupanca,
  }) =>
      TaxasBrasil(
        selicMensal: mensalDe(selic),
        cdiMensal: mensalDe(cdi),
        ipcaAnual: ipca,
        poupancaOficial: poupanca,
        dataReferencia: referencia,
      );

  /// Taxa ao mês que, em 12 meses de juros compostos, dá a taxa do ano.
  static double mensalDe(double anualPct) => (math.pow(1 + anualPct / 100, 1 / 12) - 1) * 100;

  double get selicAnual => (pow1(1 + selicMensal / 100, 12) - 1) * 100;
  /// Selic acima de 8,5% a.a.: 0,5% a.m. (+ TR, que só vem na taxa oficial).
  /// Selic até 8,5% a.a.: 70% da Selic.
  double get poupancaMensal => poupancaOficial ?? (selicAnual > 8.5 ? 0.5 : mensalDe(selicAnual * 0.7));
  double get ipcaMensal => ipcaAnual / 12;

  // Selic anual arredondada para exibição
  static double pow1(double base, int exp) {
    double result = 1.0;
    for (var i = 0; i < exp; i++) {
      result *= base;
    }
    return result;
  }
}

class BcbService {
  // 432 = Selic meta, % a.a. | 4389 = CDI, % a.a. | 13522 = IPCA 12 meses | 195 = poupança, % a.m.
  static const _urlBase = 'https://api.bcb.gov.br/dados/serie/bcdata.sgs';
  static const _suffix = '/dados/ultimos/1?formato=json';

  static TaxasBrasil? _cache;
  static DateTime? _cacheTime;
  static const _cacheDuration = Duration(hours: 6);

  static Future<TaxasBrasil> buscar() async {
    // Cache por 6h — Selic muda no máximo a cada 45 dias
    if (_cache != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!) < _cacheDuration) {
      return _cache!;
    }

    try {
      final results = await Future.wait([
        _get('432'),
        _get('4389'),
        _get('13522'),
        _get('195'),
      ]).timeout(const Duration(seconds: 8));

      final now = DateTime.now();
      final meses = ['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
      final dataRef = '${meses[now.month - 1]}/${now.year}';

      _cache = TaxasBrasil.doAno(
        selic: double.parse(results[0]),
        cdi: double.parse(results[1]),
        ipca: double.parse(results[2]),
        poupanca: double.parse(results[3]),
        referencia: dataRef,
      );
      _cacheTime = DateTime.now();
      return _cache!;
    } catch (e) {
      debugPrint('BcbService: erro ao buscar taxas: $e — usando fallback');
      // Reserva: taxas de dezembro de 2026, se o Banco Central não responder.
      return TaxasBrasil.doAno(selic: 13.75, cdi: 13.65, ipca: 4.82, poupanca: 0.67, referencia: 'aproximadas, de dez/2026');
    }
  }

  static Future<String> _get(String serie) async {
    final uri = Uri.parse('$_urlBase.$serie$_suffix');
    final resp = await http.get(uri);
    if (resp.statusCode != 200) throw Exception('BCB HTTP ${resp.statusCode}');
    final list = jsonDecode(resp.body) as List;
    return (list.first as Map<String, dynamic>)['valor'] as String;
  }
}
