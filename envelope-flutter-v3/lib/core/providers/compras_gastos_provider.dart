import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/reposicao.dart';
import '../plano/ritmo_gastos.dart';
import 'casa_provider.dart' show GuardadoNotifier;
import 'economia_provider.dart';
import 'transacoes_provider.dart';
import '../services/economia_api.dart';
import 'usuarios_provider.dart';

export '../plano/reposicao.dart';
export '../plano/ritmo_gastos.dart';

class ReposicaoNotifier extends GuardadoNotifier<List<Produto>> {
  @override
  String get nome => 'reposicao';
  @override
  List<Produto> get vazio => const [];
  @override
  List<Produto> ler(Object json) => [for (final p in json as List) Produto((p as Map).cast<String, dynamic>())];
  @override
  Object escrever(List<Produto> v) => [for (final p in v) p.json];
  @override
  Future<Object> buscar() => ref.read(economiaApiProvider).reposicao();

  /// Troca ou inclui um produto. Desfazer é guardar o de antes.
  Future<void> guardar(Produto p) {
    final l = state.valueOrNull ?? vazio;
    return mudar(
      [
        for (final x in l) if (x.chave != p.chave) x else if (!p.fora) p,
        if (!p.fora && l.every((x) => x.chave != p.chave)) p,
      ],
      () => ref.read(economiaApiProvider).marcarProduto(p.chave, p.marca),
    );
  }
}

/// O que a família pôs na lista do mercado, fora a comida.
final reporNaListaProvider = Provider<List<Produto>>((ref) => [for (final p in ref.watch(reposicaoProvider).valueOrNull ?? const <Produto>[]) if (p.naLista) p]);

final reposicaoProvider = AsyncNotifierProvider<ReposicaoNotifier, List<Produto>>(ReposicaoNotifier.new);

/// Um gasto do mês com o nome como foi escrito.
typedef GastoLido = ({GastoNoTempo g, String nome, String categoria, int vezes, double porVez});

final _lidos = Provider.autoDispose<({List<CompraLida> compras, Map<String, String> nomes})>((ref) {
  final admin = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['role'] == 'admin';
  final t = [for (final x in ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[]) if (admin || x['visivel_apenas_admin'] != true) x];
  return (compras: lerCompras(t), nomes: {for (final x in t) '${x['id']}': '${x['descricao'] ?? ''}'.trim()});
});

List<GastoLido> _gastos(Ref ref, int meses, JeitoGasto jeito) {
  final l = ref.watch(_lidos), hoje = DateTime.now();
  return [
    for (final g in separarGastos(l.compras, DateTime.utc(hoje.year, hoje.month, hoje.day), meses: meses))
      if (g.jeito == jeito && g.nome.isNotEmpty)
        if ((g.compras.length * g.porMes / g.total).round().clamp(1, 99) case final int v)
          (g: g, nome: l.nomes[g.compras.last.id]!.replaceAll(RegExp(r'\s+'), ' '), categoria: g.compras.last.categoria, vezes: v, porVez: g.porMes / v),
  ];
}

/// Pequeno, mas muitas vezes: os últimos três meses com lançamentos.
final seRepeteProvider = Provider.autoDispose<List<GastoLido>>((ref) => [for (final g in _gastos(ref, 3, JeitoGasto.repete)) if (g.g.porMes >= 20) g].take(12).toList());

/// O que não é todo mês. [noPlano]: a categoria já tem limite e cobre o gasto.
final deVezEmQuandoProvider = Provider.autoDispose<({List<GastoLido> fora, List<GastoLido> noPlano, int meses})>((ref) {
  final comLimite = {for (final g in ref.watch(gastosDoMesProvider(mesDeHoje))) if (g.limite > 0) g.id};
  final l = [for (final g in _gastos(ref, 12, JeitoGasto.eventual)) if (g.g.total >= 100) g]..sort((a, b) => b.g.total.compareTo(a.g.total));
  return (
    fora: [for (final g in l) if (!comLimite.contains(g.categoria)) g],
    noPlano: [for (final g in l) if (comLimite.contains(g.categoria)) g],
    meses: mesesObservados(ref.watch(_lidos).compras).length.clamp(1, 12),
  );
});

/// O que a pessoa está experimentando. Sair da tela não perde nada.
final vezesProvider = StateProvider<Map<String, int>>((_) => const {});
final naoContarProvider = StateProvider<Set<String>>((_) => const {});
