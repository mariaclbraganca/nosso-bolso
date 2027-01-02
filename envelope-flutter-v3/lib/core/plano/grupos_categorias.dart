/// Como o Início separa as categorias do mês: as que estão no plano, as que
/// tiveram gasto sem valor separado e as que ficam guardadas atrás de um toque.
library;

double _n(Object? v) => (v as num?)?.toDouble() ?? 0;
String _nome(Map<String, dynamic> e) => ((e['nome_envelope'] as String?) ?? '').toLowerCase();
bool _guarda(Map<String, dynamic> e) => e['is_reserva'] == true || e['natureza'] == 'reserva' || e['natureza'] == 'objetivo';

class GruposCategorias {
  GruposCategorias(List<Map<String, dynamic>> envelopes, this.gastos) {
    for (final e in envelopes) {
      (_noPlano(e) ? noPlano : gastoDe(e) > 0.004 ? foraDoPlano : outras).add(e);
    }
    noPlano.sort((a, b) => _desempate(_n(b['valor_planejado']).compareTo(_n(a['valor_planejado'])), a, b));
    foraDoPlano.sort((a, b) => _desempate(gastoDe(b).compareTo(gastoDe(a)), a, b));
    outras.sort((a, b) => _nome(a).compareTo(_nome(b)));
  }

  final Map<String, double> gastos;
  final noPlano = <Map<String, dynamic>>[], foraDoPlano = <Map<String, dynamic>>[], outras = <Map<String, dynamic>>[];

  double gastoDe(Map<String, dynamic> e) => gastos[e['id']] ?? 0;
  double get totalFora => foraDoPlano.fold(0.0, (s, e) => s + gastoDe(e));

  /// Dinheiro guardado numa reserva nunca some da tela, mesmo sem valor no mês.
  static bool _noPlano(Map<String, dynamic> e) =>
      _n(e['valor_planejado']) > 0.004 || _n(e['estimativa_mes']) > 0.004 || (_guarda(e) && _n(e['saldo_atual']).abs() > 0.004);

  static int _desempate(int c, Map<String, dynamic> a, Map<String, dynamic> b) => c != 0 ? c : _nome(a).compareTo(_nome(b));
}

enum TomAnel { normal, atencao, passou, guardado }

/// O que o anel mostra: quanto já foi, quanto resta e em que cor.
class AnelCategoria {
  const AnelCategoria._(this.valor, this.fracao, this.tom, this.legenda);
  final double valor;
  final double fracao;
  final TomAnel tom;
  final String legenda;

  factory AnelCategoria(Map<String, dynamic> e, double gasto) {
    if (_guarda(e)) {
      final saldo = _n(e['saldo_atual']), alvo = _n(e['valor_objetivo']);
      if (saldo < -0.004) return AnelCategoria._(-saldo, 1, TomAnel.passou, 'faltam');
      return AnelCategoria._(saldo, alvo > 0 ? (saldo / alvo).clamp(0.0, 1.0) : 0, TomAnel.guardado, 'guardados');
    }
    // Com estimativa maior que o orçado, o gasto se compara com ela.
    final orcado = _n(e['valor_planejado']), estimativa = _n(e['estimativa_mes']);
    final porEstimativa = estimativa > 0.004 && estimativa > orcado;
    final teto = porEstimativa ? estimativa : orcado, resta = teto - gasto;
    if (resta < -0.004) return AnelCategoria._(-resta, 1, TomAnel.passou, 'passou');
    final fracao = teto > 0 ? (gasto / teto).clamp(0.0, 1.0) : 0.0;
    return AnelCategoria._(resta < 0 ? 0 : resta, fracao, fracao > 0.85 ? TomAnel.atencao : TomAnel.normal,
        porEstimativa ? 'restam, estimativa' : 'restam');
  }
}
