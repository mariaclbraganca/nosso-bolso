/// Monta o plano de um dia: parte do prato da pessoa e soma porções até a conta
/// de energia, sem pôr nada que ela não pode ou não quer.
library;

import 'dart:math';
import 'energia.dart';
import 'escolha.dart';
import 'respostas.dart';
import 'trocas.dart';

const refeicoesPlano = {'cafe': 'Café da manhã', 'lm': 'Lanche da manhã', 'almoco': 'Almoço', 'lt': 'Lanche da tarde', 'jantar': 'Jantar', 'ceia': 'Antes de dormir'};

class LinhaPlano {
  LinhaPlano(this.refeicao, this.grupo, this.comida, this.porcoes, this.maximo);
  final String refeicao;
  final GrupoTroca grupo;
  String comida;
  int porcoes, maximo;

  /// Vira chave no banco: sem ponto.
  String get id => '$refeicao-${grupo.name}';
  /// As porções da comida que está na linha, mesmo se ela veio de outro grupo.
  int get quanto => quantoDe(comida);
  int quantoDe(String k) => porcoesIguais(grupo, porcoes, k);

  /// Meio quilo de batata no café dá a mesma energia, mas ninguém come: de
  /// outro grupo só entra o que cabe no prato.
  bool cabe(String k) => trocas[k]!.grupo == grupo || gramasTroca(k, quantoDe(k)) <= 300;
  double get kcal => (grupo.kcal * porcoes).toDouble();
  double get proteina => trocas[comida]!.proteinaDaPorcao * porcoes;
}

class PlanoDoDia {
  PlanoDoDia._(this.refeicoes, this.kcal, this.proteina, {required this.faltaEnergia, required this.faltaProteina, required this.semCarne});
  final Map<String, List<LinhaPlano>> refeicoes;
  final double kcal, proteina;
  final bool faltaEnergia, faltaProteina, semCarne;
  Iterable<LinhaPlano> get linhas => refeicoes.values.expand((x) => x);
  LinhaPlano? linha(String id) => linhas.where((x) => x.id == id).firstOrNull;

  factory PlanoDoDia(RespostasPlano p) => _Montagem(p).pronto();
}

class _Montagem {
  _Montagem(this.p) : e = Energia(p);
  final RespostasPlano p;
  final Energia e;
  final _l = <String, List<LinhaPlano>>{};

  Iterable<LinhaPlano> get _tudo => _l.values.expand((x) => x);
  LinhaPlano? _acha(String id) => _tudo.where((x) => x.id == id).firstOrNull;
  double get _kcal => _tudo.fold(0, (t, x) => t + x.kcal);
  double get _prot => _tudo.fold(0, (t, x) => t + x.proteina);
  double get _falta => e.alvo - _kcal;

  void _poe(String ref, GrupoTroca g, int n, int maximo) {
    final k = escolheComida(p, g, ref);
    if (k != null) (_l[ref] ??= []).add(LinhaPlano(ref, g, k, n, maximo));
  }

  bool _soma(String id, [int n = 1]) {
    final x = _acha(id);
    if (x == null || x.porcoes + n > x.maximo || x.porcoes + n < 1) return false;
    if (n > 0 && x.grupo == GrupoTroca.carne && _prot > e.tetoProteina) return false;
    // O jantar não passa do almoço.
    if (n > 0 && id == 'jantar-arroz' && x.porcoes >= max(2, (_acha('almoco-arroz')?.porcoes ?? 5) - 1)) return false;
    x.porcoes += n;
    return true;
  }

  void _completa(List<String> ids) {
    for (var mexeu = true; _falta > 40 && mexeu;) {
      mexeu = false;
      for (final id in ids) {
        if (_falta > 40 && _soma(id)) mexeu = true;
      }
    }
  }

  PlanoDoDia pronto() {
    final refs = p.varias('refs'), livre = refs.isEmpty || refs.length < 4, semCarne = !p.podem(GrupoTroca.carne).any((k) => k != 'ovo');
    final arroz = ((p.numero('marroz') ?? 4) / 2).round().clamp(1, 5), feijao = ((p.numero('mfeijao') ?? 1) * 2).round().clamp(1, 4);
    final carne = min(switch (p.um('mcarne')) { 'meia' => 1, 'duas' => 3, _ => 2 }, p.peso < 70 ? 2 : 3);
    const a = GrupoTroca.arroz, b = GrupoTroca.pao, c = GrupoTroca.carne, f = GrupoTroca.feijao, l = GrupoTroca.leite, r = GrupoTroca.fruta, v = GrupoTroca.verde, g = GrupoTroca.gordura;
    void junto(String ref, List<(GrupoTroca, int, int)> x) {
      for (final (grupo, n, m) in x) {
        _poe(ref, grupo, n, m);
      }
    }

    if (livre || refs.contains('cafe')) junto('cafe', [(b, 1, 3), (c, 1, 2), (l, 1, 1), (r, 1, 1)]);
    if (refs.contains('lm')) junto('lm', [(r, 1, 1), (g, 1, 3)]);
    junto('almoco', [(v, 1, 1), (a, arroz, arroz + 2), (f, semCarne ? max(3, feijao) : feijao, semCarne ? 6 : 4), (c, carne, 3), (g, 1, 1)]);
    if (livre || refs.contains('lt')) junto('lt', [(b, 1, 3), (l, 1, 1), (r, 1, 1)]);
    junto('jantar', [(v, 1, 1), (a, min(2, arroz), 5), (f, semCarne ? 2 : 1, semCarne ? 5 : 3), (c, 1, 3), (g, 1, 1)]);
    if (refs.contains('ceia')) junto('ceia', [(r, 1, 1)]);

    for (final id in const ['jantar-carne', 'almoco-carne', 'cafe-carne', 'jantar-feijao', 'almoco-feijao']) {
      while (_prot < e.proteina && _falta > 30 && _soma(id)) {}
    }
    const sobe = ['jantar-carne', 'cafe-pao', 'jantar-arroz', 'almoco-feijao', 'almoco-arroz', 'lt-pao', 'jantar-feijao', 'cafe-carne', 'almoco-carne', 'jantar-arroz', 'lm-gordura'];
    _completa(sobe);
    if (_falta > 120 && !_l.containsKey('lm')) junto('lm', [(r, 1, 1), (g, 2, 4)]);
    if (_falta > 120 && !_l.containsKey('ceia')) junto('ceia', [(l, 1, 2), (r, 1, 1)]);
    if (_falta > 120) _poe('lt', c, 1, 2);
    for (final x in _tudo) {
      if (x.grupo == a || x.grupo == b) x.maximo = min(8, x.maximo + 2);
    }
    _completa([...sobe, 'lt-carne', 'ceia-leite']);
    for (final id in const ['jantar-arroz', 'almoco-arroz', 'jantar-arroz', 'almoco-arroz', 'almoco-feijao', 'almoco-carne', 'almoco-arroz']) {
      if (_falta < -60) _soma(id, -1);
    }
    for (final id in const ['lt-pao', 'jantar-gordura', 'lt-leite', 'cafe-leite']) {
      if (_falta < -60) _l.forEach((_, x) => x.removeWhere((y) => y.id == id));
    }
    for (final id in const ['jantar-carne', 'almoco-carne', 'cafe-carne']) {
      if (_prot > e.tetoProteina * 1.2 && _soma(id, -1)) _soma('jantar-arroz');
    }
    _l.removeWhere((_, x) => x.isEmpty);
    final kcal = _kcal, prot = _prot;
    for (final x in _tudo) {
      final t = p.trocasFeitas[x.id];
      if (t != null && p.aceita(x.id, x.grupo, t) && x.cabe(t)) x.comida = t;
    }
    return PlanoDoDia._({for (final k in refeicoesPlano.keys) if (_l[k] != null) k: _l[k]!}, kcal, prot,
        faltaEnergia: e.alvo - kcal > 200, faltaProteina: prot < e.proteina * .9, semCarne: semCarne);
  }
}
