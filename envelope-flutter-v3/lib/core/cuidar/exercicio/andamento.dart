/// Um treino em andamento: onde está, como a pessoa está achando e as trocas.
/// Sem relógio nem tela; quem conta o tempo é o guia.
library;

import 'escolha_treino.dart';
import 'montar_treino.dart';
import 'movimentos.dart';
import 'perfil_treino.dart';

class Andamento {
  Andamento(this.escolha, this.sugestao, {List<Passo>? passos}) : passos = passos ?? montarTreino(escolha, sugestao) {
    meio = _meio();
  }

  Escolha escolha;
  final Sugestao sugestao;
  final List<Passo> passos;
  /// [segundos] é o tempo de verdade, sem as pausas.
  int pos = 0, ajuste = 0, feitos = 0, segundos = 0;
  String gosto = '';
  bool encurtou = false, parou = false;

  /// Onde perguntar se está sendo bom.
  late final int meio;

  Passo get atual => passos[pos];
  bool get acabou => pos >= passos.length;
  bool get temForca => passos.any((x) => x.forca);
  int reps(Passo x) {
    final n = x.repeticoes + (x.forca ? ajuste : 0);
    return n < 4 ? 4 : n;
  }

  int _meio() {
    if (sugestao.pratica == 'pausa') return -1;
    final d = [for (var i = 1; i < passos.length; i++) if (passos[i].tipo == TipoPasso.descanso) i];
    final entre = [for (final i in d) if (passos[i - 1].serie < passos[i - 1].series) i], u = entre.isEmpty ? d : entre;
    return u.isNotEmpty ? u[u.length ~/ 2] : passos.length > 2 ? passos.length ~/ 2 : -1;
  }

  /// Devolve true quando o treino acabou.
  bool proximo() {
    if (atual.tipo != TipoPasso.descanso) {
      feitos++;
      atual.feito = true;
    }
    pos++;
    return acabou;
  }

  /// Descanso: como foi o movimento anterior. Trocar a resposta desfaz a outra.
  void notar(String r) {
    const peso = {'facil': 2, 'certo': 0, 'dificil': -2};
    ajuste += peso[r]! - (peso[atual.nota3] ?? 0);
    atual.nota3 = r;
  }

  /// Ficou ruim no meio: alivia o resto e tira o último movimento.
  void avaliar(String g) {
    final era = gosto;
    gosto = g;
    if (g != 'ruim' || era == 'ruim') return;
    ajuste -= 2;
    if (passos.skip(pos + 1).where((x) => x.tipo == TipoPasso.movimento).length <= 2) return;
    var k = passos.length - 2;
    while (k > pos + 1 && passos[k].tipo != TipoPasso.movimento) {
      k--;
    }
    encurtou = true;
    final saiu = passos.removeAt(k);
    final antes = k - 1 > pos ? passos[k - 1] : null;
    if (antes != null && (antes.tipo == TipoPasso.descanso || (saiu.nota.startsWith('lado') && antes.mov == saiu.mov))) passos.removeAt(k - 1);
  }

  void cansou() {
    ajuste -= 2;
    atual.cansou = true;
  }

  /// Troca o movimento atual e os iguais que faltam; com dor, tira também os
  /// outros que usam aquela parte. Devolve o novo, ou null se não há opção.
  String? trocar({String? dor}) {
    final fora = atual.mov, calmo = sugestao.pratica == 'yoga' || !atual.forca;
    if (dor != null) escolha = Escolha(escolha.p, escolha.a, escolha.dia.comDor([...escolha.dia.dorHoje, dor]));
    final cand = (calmo
            ? const ['joelho', 'crianca', 'borbol', 'paredep', 'frente', 'relaxa']
            : const ['ponte', 'inseto', 'parede', 'superh', 'perdig', 'cadeira', 'agacha', 'joelho', 'paredep', 'relaxa'])
        .where((i) => i != fora && escolha.pode(i))
        .toList();
    if (cand.isEmpty) return null;
    final usa = {for (final x in passos.skip(pos)) if (x.tipo == TipoPasso.movimento && x.mov != fora) x.mov};
    final novo = cand.firstWhere((i) => !usa.contains(i), orElse: () => cand.first);
    void por(Passo x, String i) {
      x
        ..mov = i
        ..grupo = ''
        ..extra = 0
        ..segundos = null;
      if (movimentos[i]!.segundos != null && i != 'prancha') x.forca = false;
      if (x.nota.startsWith('lado') && !movimentos[i]!.lados) x.nota = '';
    }

    for (final x in passos.skip(pos)) {
      if (x.mov == fora) por(x, novo);
    }
    if (dor != null) {
      for (final x in passos.skip(pos + 1)) {
        if (x.tipo == TipoPasso.movimento && !escolha.pode(x.mov)) por(x, cand.firstWhere((i) => i != novo, orElse: () => novo));
      }
    }
    return novo;
  }

  bool get dificil => passos.any((x) => x.nota3 == 'dificil');

  /// Parou antes de terminar o que contava.
  bool get incompleto => parou && passos.any((x) => x.tipo == TipoPasso.movimento && !x.feito && (x.grupo.isNotEmpty || sugestao.pratica == 'yoga'));

  /// O que aconteceu em cada grupo, para a adaptação.
  List<({String grupo, String mov, String r})> resultado() {
    final por = <String, ({String mov, List<bool> ok, List<String> notas})>{};
    for (final (k, x) in passos.indexed) {
      if (x.grupo.isEmpty) continue;
      final d = k + 1 < passos.length && passos[k + 1].tipo == TipoPasso.descanso ? passos[k + 1].nota3 : '';
      final b = por.putIfAbsent(x.grupo, () => (mov: x.mov, ok: [], notas: []));
      b.ok.add(x.feito);
      b.notas.add(x.cansou ? 'dificil' : d);
    }
    return [
      for (final e in por.entries)
        (
          grupo: e.key,
          mov: e.value.mov,
          r: e.value.notas.contains('dificil')
              ? 'dificil'
              : e.value.ok.every((x) => x)
                  ? (e.value.notas.where((x) => x.isNotEmpty).lastOrNull == 'facil' ? 'facil' : 'certo')
                  : 'falta',
        ),
    ];
  }
}

/// Grupos que o treino trabalhou, para o histórico.
List<String> gruposTrabalhados(Andamento a) => {for (final x in a.passos) if (x.feito && x.grupo.isNotEmpty) x.grupo}.toList();

/// Dor pede proteção: a região entra na lista até a pessoa dizer que passou.
List<String> proteger(PerfilTreino p, String r) => {...p.protege, r}.toList();
