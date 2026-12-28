/// Metas de saúde e desempenho para vitaminas e minerais, além da referência
/// do laboratório. A pessoa escolhe; não é tratamento e não indica suplemento.
/// Fontes: B12, Krzywański 2020 (Nutrients 12:1038); vitamina D, NIH/ODS e
/// revisões com atletas; ferritina, Instituto Australiano do Esporte;
/// magnésio, Costello 2016 e Rosanoff 2022; ácido fólico, OMS.
library;

import 'anamnese.dart';
import 'exames.dart';

class Estudo {
  const Estudo(this.de, this.ate, this.forca, this.porque, this.fonte, {this.semMedicoAte, this.nunca, this.aviso = ''});
  final double de;

  /// null = o teto é o da referência do laudo.
  final double? ate;
  final String forca, porque, fonte, aviso;

  /// Acima disto, só se o médico definiu. Acima de [nunca], o app não guarda.
  final double? semMedicoAte, nunca;
}

const estudosDeMeta = <String, Estudo>{
  'b12': Estudo(400, 700, 'Estudo inicial', 'Em 243 atletas, a hemoglobina melhorou até perto de 400 e parou de mudar acima de 700. O estudo não mediu desempenho.',
      'Nutrients, 2020', semMedicoAte: 800, nunca: 2000, aviso: 'Acima de 700, o estudo com atletas não viu ganho.'),
  'vitd': Estudo(40, 50, 'Sugestão, sem prova firme', 'Para atletas, há quem sugira 40, e uma revisão de 2017 conta que muitos miram acima de 50. Os resultados não combinam entre si. Acima de 50 pode fazer mal, e mais ainda acima de 60.',
      'Instituto de saúde dos EUA (NIH) e revisões com atletas', semMedicoAte: 50, nunca: 100, aviso: 'Acima de 50 já há sinal de efeito ruim, e mais ainda acima de 60.'),
  'ferr': Estudo(50, null, 'Usada na prática', 'Para quem treina, muitos profissionais querem pelo menos 50. Subir muito além disso não tem ganho provado, e ferro demais faz mal.',
      'Instituto Australiano do Esporte', semMedicoAte: 300, nunca: 1000, aviso: 'Ferritina alta não é meta: ferro demais faz mal.'),
  'magn': Estudo(2.1, null, 'Ainda se discute', 'Pesquisadores propõem pelo menos 2,1 para afastar falta escondida. Outros acham a prova fraca.', 'Advances in Nutrition, 2016',
      semMedicoAte: 2.6, nunca: 4, aviso: 'Acima de 2,6 já passa da referência comum.'),
  'fola': Estudo(4, null, 'Só saúde geral', 'Não achei faixa ligada a desempenho. A meta é não ficar abaixo de 4.', 'Organização Mundial da Saúde', semMedicoAte: 20, nunca: 100, aviso: 'Não achei ganho em subir mais.'),
};

class Meta {
  const Meta(this.de, this.ate, {this.minha = false, this.medico = false});
  final double de;
  final double? ate;

  /// Digitada pela pessoa, e não a dos estudos. [medico]: foi ele quem definiu.
  final bool minha, medico;
  Map<String, dynamic> get json => {'de': de, if (ate != null) 'ate': ate, 'minha': minha, 'medico': medico};
  String get faixa => ate == null ? 'a partir de ${numero(de)}' : '${numero(de)} a ${numero(ate!)}';

  static Meta? deJson(Object? j) => j is Map && j['de'] is num
      ? Meta((j['de'] as num).toDouble(), (j['ate'] as num?)?.toDouble(), minha: j['minha'] == true, medico: j['medico'] == true)
      : null;
}

enum Lugar { semExame, abaixo, dentro, acima }

/// Por que a meta digitada não pode ser guardada; null = pode.
String? erroDaMeta(String k, double? de, double? ate, {bool medico = false}) {
  final e = estudosDeMeta[k]!;
  if (de == null || ate == null || de <= 0 || ate <= de) return 'Preencha os dois números. O primeiro precisa ser o menor.';
  if (e.nunca != null && ate > e.nunca!) return 'Este número é alto demais. Confira com o médico.';
  if (!medico && e.semMedicoAte != null && ate > e.semMedicoAte!) return '${e.aviso} Para guardar esta meta, ela precisa ter sido definida pelo médico.';
  return null;
}

class MetasExames {
  MetasExames(this.exames, this.eu, Object? guardadas) {
    if (guardadas is Map) {
      for (final k in estudosDeMeta.keys) {
        if (Meta.deJson(guardadas[k]) case final m?) metas[k] = m;
      }
    }
  }
  final MeusExames exames;
  final Anamnese eu;
  final Map<String, Meta> metas = {};

  /// Doença em acompanhamento, rim alterado ou menor de idade: sem meta do app.
  bool get pode => exames.pausa.isEmpty && (eu.idade == null || eu.idade! >= 18);

  Resultado? resultado(String k) => exames.ultimo?.itens[k];
  double? teto(String k) => metas[k]?.ate ?? resultado(k)?.ate;

  Lugar lugar(String k) {
    final m = metas[k], r = resultado(k);
    if (m == null || r == null) return Lugar.semExame;
    final t = teto(k);
    return r.valor < m.de ? Lugar.abaixo : t != null && r.valor > t ? Lugar.acima : Lugar.dentro;
  }

  /// "Faltam 23 pg/mL para a sua meta."
  String frase(String k) {
    final u = marcadores[k]!.unidade, r = resultado(k);
    String conta(double v) => '${numero(double.parse(v.toStringAsFixed(2)))} $u';
    return switch (lugar(k)) {
      Lugar.semExame => 'Ainda não tem exame guardado.',
      Lugar.abaixo => 'Faltam ${conta(metas[k]!.de - r!.valor)} para a sua meta.',
      Lugar.dentro => 'Está na sua meta.',
      Lugar.acima => 'Passou ${conta(r!.valor - teto(k)!)} da sua meta. Não precisa subir mais.',
    };
  }

  /// Para debater na consulta: o número, a meta, o estudo e o que ele não prova.
  List<(String, String)> get paraConsulta => [
        if (pode)
          for (final k in metas.keys)
            if (lugar(k) == Lugar.abaixo || lugar(k) == Lugar.acima)
              (
                marcadores[k]!.nome,
                '${numero(resultado(k)!.valor)} ${marcadores[k]!.unidade}. Laudo: ${resultado(k)!.referencia}. Minha meta: ${metas[k]!.faixa}. '
                    'Estudos: ${Meta(estudosDeMeta[k]!.de, estudosDeMeta[k]!.ate).faixa} (${estudosDeMeta[k]!.fonte}). ${estudosDeMeta[k]!.porque}'
              ),
      ];

  Iterable<String> em(Lugar l) => metas.keys.where((k) => lugar(k) == l);
}
