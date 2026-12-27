/// Economia no mercado: o que vai acabar e se o preço está bom. Só conta com
/// os cupons da própria família; sem cupom, o app diz que ainda não sabe.
library;

import '../cuidar/despensa/comidas.dart';
import '../providers/despensa_provider.dart';

/// [preco] é o de um quilo, um litro ou uma unidade.
typedef PrecoDoMes = ({String mes, double preco});

class ProdutoPreco {
  const ProdutoPreco({required this.chave, required this.nome, required this.medida, required this.historico});
  factory ProdutoPreco.deJson(Map j) => ProdutoPreco(
        chave: '${j['chave']}', nome: '${j['nome']}', medida: '${j['medida']}',
        historico: [for (final h in (j['historico'] as List?) ?? const []) (mes: '${(h as Map)['mes']}', preco: (h['preco'] as num).toDouble())],
      );
  final String chave, nome, medida;
  final List<PrecoDoMes> historico;

  double get costume => historico.isEmpty ? 0 : historico.fold(0.0, (s, h) => s + h.preco) / historico.length;

  /// Quanto costuma vir em cada um, na [medida].
  double get tamanhoNormal {
    final c = comidas[chave];
    if (c == null || c.um == 'kg') return 1;
    return medida == 'unidade' ? c.vem : c.vem / 1000;
  }

  List<double> get tamanhos => {
        ...switch (medida) { 'kg' => [.25, .5, 1.0, 2.0, 5.0], 'litro' => [.5, 1.0, 2.0, 12.0], _ => [1.0, 12.0, 20.0, 30.0] },
        tamanhoNormal,
      }.toList()
        ..sort();

  String tamanhoEscrito(double t) {
    String n(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : (v * 10 == (v * 10).roundToDouble() ? 1 : 2)).replaceAll('.', ',');
    return switch (medida) {
      'kg' => t < 1 ? '${(t * 1000).round()} g' : '${n(t)} kg',
      'litro' => t < 1 ? '${(t * 1000).round()} ml' : t == 12 ? 'Caixa com 12' : '${n(t)} ${t < 2 ? 'litro' : 'litros'}',
      _ => '${n(t)} ${t == 1 ? 'unidade' : 'unidades'}',
    };
  }
}

/// De quanto o preço precisa mudar para deixar de ser "normal".
const _folga = .04;

/// O preço de hoje perto do costume: 1 mais caro, -1 mais barato, 0 normal.
({int nivel, double porMedida, double diferenca}) compararPreco(ProdutoPreco p, double preco, double tamanho) {
  final hoje = preco / tamanho, c = p.costume;
  final dif = ((hoje - c) * tamanho * 100).round() / 100;
  return (nivel: c <= 0 || (hoje / c - 1).abs() < _folga ? 0 : (dif > 0 ? 1 : -1), porMedida: hoje, diferenca: dif);
}

/// O que saiu mais barato ou mais caro que o costume neste mês.
typedef Troca = ({String nome, double pagou, double costume});
typedef Precos = ({List<ProdutoPreco> produtos, List<Troca> mes, double economia});
Precos lerPrecos(Map j) => (
      produtos: [for (final p in (j['produtos'] as List?) ?? const []) ProdutoPreco.deJson(p as Map)],
      mes: [
        for (final t in (j['mes'] as List?) ?? const []) (nome: '${(t as Map)['nome']}', pagou: (t['pagou'] as num).toDouble(), costume: (t['costume'] as num).toDouble()),
      ],
      economia: ((j['economia'] as num?) ?? 0).toDouble(),
    );

typedef Acaba = ({String chave, String nome, int dias, bool levar});

/// O que acaba primeiro fica em cima. Entra só o que a casa já ensinou quanto dura.
List<Acaba> oQueAcaba(Casa casa, DateTime agora) {
  final hoje = DateTime.utc(agora.year, agora.month, agora.day), l = <Acaba>[];
  for (final e in casa.lista.entries) {
    if (e.value['tem'] == false) continue;
    final em = DateTime.tryParse('${e.value['em']}'), c = casa.compra(e.key, 7), r = c.ritmo, corrigido = c.corrigido;
    if (em == null || (r == null && corrigido == null)) continue;
    final dura = corrigido == null || corrigido <= 0 ? r?.dias : ((r?.quanto ?? comidas[e.key]?.vem ?? 0) / corrigido).round();
    if (dura == null || dura <= 0) continue;
    final passou = hoje.difference(DateTime.utc(em.year, em.month, em.day)).inDays;
    l.add((chave: e.key, nome: casa.nome(e.key), dias: dura - passou, levar: casa.levar(e.key)));
  }
  return l..sort((a, b) => a.dias != b.dias ? a.dias.compareTo(b.dias) : a.nome.compareTo(b.nome));
}

String quandoAcaba(int dias) => switch (dias) {
      < 0 => 'Talvez já tenha acabado',
      0 => 'Acaba hoje',
      1 => 'Acaba amanhã',
      <= 7 => 'Acaba em $dias dias',
      _ => 'Dura mais $dias dias',
    };
