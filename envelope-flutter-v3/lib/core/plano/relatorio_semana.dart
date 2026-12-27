/// A parte do dinheiro no relatório de domingo. Só junta o que o plano do mês
/// e os lançamentos já dizem; não calcula saldo.
library;

import 'plano_mensal.dart';
import 'ritmo_gastos.dart';

double _max0(double v) => v > 0 ? v : 0;

enum PassoDaCategoria { passou, rapido, noRitmo, semPlano }

typedef CategoriaDaSemana = ({CategoriaPlano categoria, PassoDaCategoria passo});

class RelatorioSemana {
  RelatorioSemana({required this.plano, required List<CompraLida> compras, required DateTime hoje})
      : hoje = DateTime.utc(hoje.year, hoje.month, hoje.day),
        _todas = compras;

  final PlanoMensal plano;
  final DateTime hoje;
  final List<CompraLida> _todas;

  /// Só as categorias do plano: vale-alimentação e reserva têm conta própria.
  late final List<CompraLida> compras = () {
    final ids = {'', for (final c in plano.categorias) c.id, for (final c in plano.livres) c.id};
    return [for (final c in _todas) if (ids.contains(c.categoria) && !c.data.isAfter(hoje)) c];
  }();

  int get ultimoDia => DateTime.utc(hoje.year, hoje.month + 1, 0).day;
  int get restam => ultimoDia - hoje.day;

  /// Na primeira semana, poucas compras enganam: a tela avisa que ainda é cedo.
  bool get cedoParaPrever => hoje.day < 7;

  // Como o mês começa
  double get comeca => plano.totalContas + plano.parcelas;
  Iterable<Map<String, dynamic>> get _extras => plano.receitas.where((r) => r['tipo'] == 'eventual');
  double get entraCerto => plano.entra - freelaRecebido;
  double get freelaRecebido => _extras.fold(0.0, (s, r) => s + valorDaReceita(r));

  /// Dinheiro extra que o mês pede, sem mexer no que está guardado.
  double get precisaDeFreela => _max0(comeca + combinado - entraCerto);
  double get faltaDeFreela => _max0(precisaDeFreela - freelaRecebido);

  /// Domingos que ainda vêm, no mínimo um, para dividir o que falta.
  int get semanasQueFaltam => restam < 7 ? 1 : (restam / 7).ceil();

  // Gastos que variam
  double get combinado => plano.totalCategorias;
  double get gasto => plano.semCategoria + plano.categorias.fold(0.0, (s, c) => s + c.gasto);

  List<CategoriaDaSemana> get categorias => [
        for (final c in plano.categorias)
          (
            categoria: c,
            passo: c.valor <= 0
                ? PassoDaCategoria.semPlano
                : c.gasto > c.valor + .004
                    ? PassoDaCategoria.passou
                    : c.gasto / c.valor > hoje.day / ultimoDia + .08
                        ? PassoDaCategoria.rapido
                        : PassoDaCategoria.noRitmo,
          ),
      ];

  // A semana
  DateTime get inicioDaSemana => hoje.subtract(const Duration(days: 6));
  List<CompraLida> _entre(DateTime de, DateTime ate) => [for (final c in compras) if (!c.data.isBefore(de) && !c.data.isAfter(ate)) c];
  late final List<CompraLida> daSemana = _entre(inicioDaSemana, hoje);
  double get gastoDaSemana => daSemana.fold(0.0, (s, c) => s + c.valor);
  double get gastoDaSemanaAnterior =>
      _entre(inicioDaSemana.subtract(const Duration(days: 7)), inicioDaSemana.subtract(const Duration(days: 1))).fold(0.0, (s, c) => s + c.valor);
  late final List<AcimaDoCostume> acima = acimaDoCostume(compras, inicioDaSemana, hoje);

  // Como o mês vai fechar
  /// Mensalidade e compra fora do costume contam uma vez: não se repetem todo
  /// dia até o fim do mês.
  late final double umaVezSo = () {
    final inicio = DateTime.utc(hoje.year, hoje.month);
    final ids = {
      for (final a in acimaDoCostume(compras, inicio, hoje)) a.compra.id,
      for (final g in separarGastos(compras, hoje)) if (g.jeito == JeitoGasto.mensal) for (final c in g.compras) c.id,
    };
    return _entre(inicio, hoje).where((c) => ids.contains(c.id)).fold(0.0, (s, c) => s + c.valor);
  }();

  double get porDia => _max0(gasto - umaVezSo) / hoje.day;
  double get fecha => gasto + porDia * restam;

  /// Positivo: vai passar do combinado. Negativo: vai sobrar.
  double get passa => fecha - combinado;

  /// Quanto cabe por dia daqui em diante para fechar no combinado.
  double get podePorDia => restam == 0 ? 0 : _max0(combinado - gasto) / restam;
  double get faltaNesteRitmo => _max0(comeca + fecha - entraCerto - freelaRecebido);
}
