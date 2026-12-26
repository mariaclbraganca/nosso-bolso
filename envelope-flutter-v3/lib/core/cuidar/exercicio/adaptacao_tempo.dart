part of 'adaptacao.dart';

/// Propostas, desfazer, semanas e dias sem treinar.
extension AdaptarTempo on Adaptacao {
  // ── Respostas da pessoa ──────────────────────────────────────────────
  void aceitarPasso(String g) {
    final e = grupos[g]!;
    if (e.passo + 1 >= passosDoGrupo[g]!.length) return;
    e
      ..passo += 1
      ..extra = -2
      ..bom = 0
      ..dificil = 0;
    propostas.remove(g);
    antes = null;
    _dizer('${nomeDoGrupo[g]}: agora ${movimentos[passosDoGrupo[g]![e.passo]]!.nome}.');
  }

  void recusarPasso(String g) => propostas.remove(g);

  void aceitarSemana() {
    _dias = maior?['dias'] ?? _dias;
    _dur = maior?['dur'] ?? _dur;
    maior = antes = null;
    _dizer('Sua semana: $dias dias, $dur minutos.');
  }

  void recusarSemana() => maior = null;

  /// O combinado de dias e minutos volta ao que a pessoa respondeu.
  void recomecarRitmo() => _dur = _dias = 0;

  void _dizer(String t) => log = [(t: t, q: 'Eu propus e você topou.', leve: false), ...log].take(12).toList();

  /// Volta para como estava antes da última mudança para mais leve.
  void desfazer(String? ultimoTreino) {
    final a = antes;
    if (a == null) return;
    grupos = _lerGrupos(a['g']);
    _dur = (a['dur'] as num).round();
    _dias = (a['dias'] as num).round();
    log = log.skip((a['n'] as num).round()).toList();
    if (volta > 0) semVolta = ultimoTreino;
    antes = null;
    novo = '';
    volta = 0;
  }

  // ── O tempo passando ─────────────────────────────────────────────────
  List<Mudanca> fecharSemana(int feitos, int previstos) {
    final foto = _foto, m = <Mudanca>[];
    maior = null;
    if (feitos >= previstos) {
      fraca = 0;
      if (++forte >= 2 && !perfil.alerta) {
        forte = 0;
        final i = duracoes.indexOf(dur);
        maior = dias < 3 ? {'dias': 3} : dur < 10 ? {'dur': duracoes[i + 1]} : dias < 5 ? {'dias': dias + 1} : dur < 20 ? {'dur': 20} : null;
      }
    } else if (feitos * 2 <= previstos) {
      forte = 0;
      if (++fraca >= 2) {
        fraca = 0;
        if (dias > 2) {
          _dias = dias - 1;
          m.add((t: 'Sua semana agora tem $dias dias.', q: 'Em duas semanas seguidas, couberam menos dias que o combinado.', leve: true));
        } else if (dur > 3) {
          _dur = duracoes[duracoes.indexOf(dur) - 1];
          m.add((t: 'Treinos de $dur minutos.', q: 'Dois dias já é o mínimo, então diminuí o tempo.', leve: true));
        }
      }
    } else {
      fraca = forte = 0;
    }
    return _anotar(m, foto);
  }

  List<Mudanca> ausencia(int d) {
    if (d < 7) return const [];
    final foto = _foto;
    volta = d;
    incompletos = fraca = forte = 0;
    falta = [];
    propostas = [];
    maior = null;
    for (final e in grupos.values) {
      e.bom = e.dificil = 0;
      if (d >= 30 && e.passo > 0) {
        e.passo--;
        e.extra = 0;
      } else {
        e.extra = _limite(e.extra - (d < 14 ? 2 : 4));
      }
    }
    if (d >= 30) _dur = curto;
    return _anotar([
      (
        t: d < 14 ? 'Recomeço com menos repetições.' : d < 30 ? 'Recomeço bem leve, nos mesmos movimentos.' : 'Recomeço um passo antes, com treinos curtos.',
        q: 'Seu corpo guarda parte da força. Em poucos treinos bons você sobe de novo.',
        leve: true,
      )
    ], foto);
  }
}
