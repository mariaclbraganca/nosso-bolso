part of 'gemini_monitor_service.dart';

class MonitorAnalise {
  final String status;        // 'ok' | 'atencao' | 'alerta'
  final String titulo;
  final String resumo;        // 1-2 linhas para o card fechado
  final List<MonitorInsight> insights;
  final String? projecaoMes;  // ex: "no ritmo atual, vão ultrapassar R$ 800 até o fim do mês"
  final String? padraoDetectado; // padrão de consumo identificado
  final List<String> acoesRecomendadas;
  final DateTime geradoEm;

  const MonitorAnalise({
    required this.status,
    required this.titulo,
    required this.resumo,
    required this.insights,
    this.projecaoMes,
    this.padraoDetectado,
    required this.acoesRecomendadas,
    required this.geradoEm,
  });

  factory MonitorAnalise.fromJson(Map<String, dynamic> j, DateTime geradoEm) {
    return MonitorAnalise(
      status: j['status'] as String? ?? 'ok',
      titulo: j['titulo'] as String? ?? 'Análise financeira',
      resumo: j['resumo'] as String? ?? '',
      insights: (j['insights'] as List? ?? [])
          .map((i) => MonitorInsight.fromJson(i as Map<String, dynamic>))
          .toList(),
      projecaoMes: j['projecao_mes'] as String?,
      padraoDetectado: j['padrao_detectado'] as String?,
      acoesRecomendadas: List<String>.from(j['acoes_recomendadas'] as List? ?? []),
      geradoEm: geradoEm,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'titulo': titulo,
    'resumo': resumo,
    'insights': insights.map((i) => i.toJson()).toList(),
    'projecao_mes': projecaoMes,
    'padrao_detectado': padraoDetectado,
    'acoes_recomendadas': acoesRecomendadas,
    'gerado_em': geradoEm.toIso8601String(),
  };
}

class MonitorInsight {
  final String categoria;   // ex: "Alimentação", "Transporte"
  final String tipo;        // 'positivo' | 'negativo' | 'neutro'
  final String mensagem;
  final double? valorReferencia;
  final double? variacaoPercent;

  const MonitorInsight({
    required this.categoria,
    required this.tipo,
    required this.mensagem,
    this.valorReferencia,
    this.variacaoPercent,
  });

  factory MonitorInsight.fromJson(Map<String, dynamic> j) => MonitorInsight(
    categoria: j['categoria'] as String? ?? '',
    tipo: j['tipo'] as String? ?? 'neutro',
    mensagem: j['mensagem'] as String? ?? '',
    valorReferencia: (j['valor_referencia'] as num?)?.toDouble(),
    variacaoPercent: (j['variacao_percent'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'categoria': categoria,
    'tipo': tipo,
    'mensagem': mensagem,
    'valor_referencia': valorReferencia,
    'variacao_percent': variacaoPercent,
  };
}
