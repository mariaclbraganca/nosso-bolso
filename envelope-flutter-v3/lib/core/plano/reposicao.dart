/// O que acaba e a casa repõe, fora a comida. Junta os cupons com o que a
/// família disse de cada produto; a conta é a de [DuracaoCompra].
library;

import '../cuidar/alimentos.dart' show limpar;
import '../cuidar/horarios.dart' show chaveDia;
import 'duracao_compra.dart';

export 'duracao_compra.dart';

/// Os mais comuns, para incluir sem cupom. As chaves são as do servidor.
const produtosComuns = {
  'racao': 'Ração', 'papel-higienico': 'Papel higiênico', 'creme-dental': 'Creme dental', 'sabonete': 'Sabonete', 'shampoo': 'Shampoo',
  'desodorante': 'Desodorante', 'absorvente': 'Absorvente', 'sabao-em-po': 'Sabão em pó', 'sabao-liquido': 'Sabão líquido', 'amaciante': 'Amaciante',
  'detergente': 'Detergente', 'agua-sanitaria': 'Água sanitária', 'esponja': 'Esponja', 'saco-de-lixo': 'Saco de lixo',
};
const duracoes = {15: '15 dias', 30: '1 mês', 60: '2 meses', 0: 'Não sei'};

String chaveDoProduto(String nome) {
  final k = limpar(nome).replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  return k.length > 40 ? k.substring(0, 40) : k;
}

DateTime _dia(Object? s) => DateTime.tryParse('$s') ?? DateTime(2000);
int _dias(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

class Produto {
  Produto(this.json);
  final Map<String, dynamic> json;
  String get chave => '${json['chave']}';
  String get nome => '${json['nome']}';
  Map<String, dynamic> get marca => ((json['marca'] as Map?) ?? const {}).cast<String, dynamic>();

  List<Reposicao> get _cupons => [
        for (final c in (json['compras'] as List?) ?? const [])
          (data: _dia((c as Map)['em']), quantidade: (c['quanto'] as num?)?.toDouble() ?? 0, valor: (c['valor'] as num?)?.toDouble() ?? 0),
      ];

  /// Cupons e "Comprei de novo". A mesma compra dos dois jeitos vale uma vez.
  late final List<Reposicao> compras = () {
    final cupons = _cupons, l = [...cupons];
    for (final d in (marca['compras'] as List?) ?? const []) {
      final dia = _dia(d);
      if (cupons.any((c) => _dias(c.data, dia).abs() <= 2)) continue;
      final antes = l.where((c) => !c.data.isAfter(dia)).fold<Reposicao?>(null, (a, c) => a == null || c.data.isAfter(a.data) ? c : a);
      l.add((data: dia, quantidade: antes?.quantidade ?? (cupons.isEmpty ? 1 : cupons.first.quantidade), valor: 0));
    }
    l.sort((a, b) => a.data.compareTo(b.data));
    // Um cupom sem tamanho estraga a soma: aí conta por compra.
    return l.any((c) => c.quantidade <= 0) ? [for (final c in l) (data: c.data, quantidade: 1.0, valor: c.valor)] : l;
  }();
  Reposicao? get ultima => compras.lastOrNull;

  /// O que a pessoa disse vale até a compra seguinte.
  bool get _valeODito => ultima != null && marca['em'] != null && !ultima!.data.isAfter(_dia(marca['em']));
  int? get dito => _valeODito ? marca['dura'] as int? : null;
  late final DuracaoCompra conta = DuracaoCompra(compras, diasDitos: dito);
  int? get dura => conta.dura?.clamp(1, 1000);
  bool get fora => marca['fora'] == true;
  bool get naLista => marca['lista'] == true && (ultima == null || _valeODito);

  int ha(DateTime hoje) => ultima == null ? 0 : _dias(ultima!.data, hoje);
  int? restam(DateTime hoje) => dura == null ? null : dura! - ha(hoje);

  /// Muito tempo depois do fim: compraram e o cupom não veio para cá.
  bool semNoticia(DateTime hoje) => dura == null || restam(hoje)! < -30;

  /// Uma vez só para cada produto novo, enquanto a compra é recente.
  bool perguntar(DateTime hoje) => dura == null && marca['dura'] == null && ultima != null && ha(hoje) <= 60;

  /// "24 rolos"; vazio quando o cupom não disse o tamanho.
  String get quantia {
    final q = _cupons.lastOrNull?.quantidade ?? 0;
    if (q <= 0 || _cupons.last.data != ultima?.data) return '';
    String n(double v) => (v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1)).replaceAll('.', ',');
    return switch (json['base']) {
      'g' => q >= 1000 ? '${n(q / 1000)} kg' : '${n(q)} g',
      'ml' => q >= 1000 ? '${n(q / 1000)} ${q >= 2000 ? 'litros' : 'litro'}' : '${n(q)} ml',
      _ => '${n(q)} ${json['um']}${q > 1 ? 's' : ''}',
    };
  }

  Produto _com(Map<String, dynamic> m, DateTime hoje) {
    final base = {...marca};
    if (!_valeODito && marca['dura'] != 0) base.remove('dura'); // vencido: não volta a valer
    final n = {...base, ...m, 'em': chaveDia(hoje)}..removeWhere((_, v) => v == null || v == false);
    return Produto({...json, 'marca': n});
  }

  Produto acabou(DateTime hoje) => _com({'dura': ha(hoje) < 1 ? 1 : ha(hoje), 'lista': true}, hoje);
  Produto aindaTem(DateTime hoje) => _com({'dura': (restam(hoje) ?? 0) > 0 ? dura! + 7 : ha(hoje) + 7}, hoje);
  Produto respondeu(int dias, DateTime hoje) => _com({'dura': dias}, hoje);
  Produto lista(bool sim, DateTime hoje) => _com({'lista': sim}, hoje);
  Produto semAcompanhar(DateTime hoje) => _com({'fora': true}, hoje);
  Produto comprei(DateTime hoje) {
    final l = [...?(marca['compras'] as List?), chaveDia(hoje)];
    return Produto({...json, 'marca': {if (marca['nome'] != null) 'nome': marca['nome'], if (marca['dura'] == 0) 'dura': 0, 'em': chaveDia(hoje.subtract(const Duration(days: 1))), 'compras': l.length > 30 ? l.sublist(l.length - 30) : l}});
  }

  static Produto novo(String chave, String nome, int dias, DateTime hoje) => Produto({
        'chave': chave, 'nome': nome, 'base': 'un', 'um': 'unidade', 'compras': const [],
        'marca': {'nome': nome, 'dura': dias, 'em': chaveDia(hoje), 'compras': [chaveDia(hoje)]},
      });
}
