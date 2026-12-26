part of 'adaptacao.dart';

/// O treino terminou: o que muda no próximo.
extension AdaptarTreino on Adaptacao {
  /// [itens]: o que aconteceu em cada grupo — facil, certo, dificil ou falta.
  List<Mudanca> registrar(List<({String grupo, String mov, String r})> itens, {bool ruim = false, bool incompleto = false, bool completo = false}) {
    final foto = _foto, m = <Mudanca>[];
    if (itens.isNotEmpty) {
      volta = 0;
      treinos++;
      novo = '';
      falta = [for (final x in itens) if (x.r == 'falta') x.grupo];
      duro = itens.where((x) => x.r == 'dificil').length * 2 > itens.length ? duro + 1 : 0;
    }
    if (duro >= 2) {
      duro = 0;
      grupos.forEach((g, e) {
        e
          ..extra = _limite(e.extra - 2)
          ..bom = 0
          ..dificil = 0;
        if (itens.any((x) => x.grupo == g)) {
          e.vez = treinos;
          if (itens.any((x) => x.grupo == g && x.r != 'falta')) e.feitos++;
        }
      });
      propostas = [];
      m.add((t: 'Corpo todo: menos repetições.', q: 'Foram dois treinos seguidos difíceis.', leve: true));
    } else {
      for (final x in itens) {
        if (x.r != 'falta') _umGrupo(x.grupo, x.mov, x.r, ruim, m);
      }
    }
    if (incompleto) {
      final i = duracoes.indexOf(dur);
      if (++incompletos >= 2) {
        incompletos = 0;
        if (i > 0) {
          _dur = duracoes[i - 1];
          maior = null;
          forte = 0;
          m.insert(0, (t: 'Treinos de $dur minutos.', q: 'Dois treinos seguidos ficaram pela metade. Melhor um que caiba inteiro.', leve: true));
        }
      }
    } else if (completo) {
      incompletos = 0;
    }
    return _anotar(m, foto);
  }

  void _umGrupo(String g, String mov, String r, bool ruim, List<Mudanca> m) {
    final e = grupos[g]!, n = nomeDoGrupo[g]!, trilha = passosDoGrupo[g]!;
    e.vez = treinos;
    e.feitos++;
    if (r == 'dificil') {
      e.bom = 0;
      propostas.remove(g);
      if (++e.dificil < 2) return;
      e.dificil = 0;
      if (e.extra > -2) {
        e.extra = e.extra - 2 < -2 ? -2 : e.extra - 2;
        m.add((t: '$n: menos repetições.', q: 'Ficou difícil em dois treinos seguidos.', leve: true));
      } else if (e.passo > 0) {
        e.passo--;
        e.extra = 2;
        m.add((t: '$n: voltei para ${movimentos[trilha[e.passo]]!.nome}.', q: 'Continuou difícil. Firmar a base primeiro faz subir melhor.', leve: true));
      } else if (e.extra > -4) {
        e.extra = -4;
        m.add((t: '$n: só o essencial por enquanto.', q: 'É o passo mais leve desta trilha. Se incomodar, a gente troca.', leve: true));
      }
      return;
    }
    e.dificil = 0;
    if (ruim || perfil.leve) return;
    e.bom += r == 'facil' ? 2 : 1;
    if (e.bom < 2) return;
    e.bom = 0;
    final proximo = e.passo + 1 < trilha.length ? trilha[e.passo + 1] : null;
    if (e.extra < 4) {
      e.extra += 2;
      m.add((t: '$n: um pouco mais.', q: r == 'facil' ? 'Você achou fácil.' : 'Foram dois treinos completos e na medida.', leve: false));
    } else if (proximo != null && serve(proximo, perfil, const DiaTreino()) && trilha[e.passo] == mov) {
      if (!propostas.contains(g)) propostas.add(g);
    } else if (e.extra < 6) {
      e.extra = 6;
      m.add((t: '$n: um pouco mais.', q: 'Você segue firme neste movimento.', leve: false));
    }
  }
}
