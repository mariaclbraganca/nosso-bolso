import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/adaptacao.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/andamento.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/escolha_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/evolucao.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/montar_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/movimentos.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/perfil_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/perguntas.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/protecao.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semana_treino.dart';
import 'package:nosso_bolso_v3/core/cuidar/exercicio/semanas_dificeis.dart';
import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';

PerfilTreino perfil({List<String> saude = const ['nenhum'], List<String> dores = const [], List<String> casa = const ['cad'], Map<String, dynamic> mais = const {}, Map<String, dynamic> dados = const {}}) =>
    PerfilTreino(respostas: {'saude': saude, 'dores': dores, 'casa': casa, ...mais}, dados: {'ok': true, ...dados});
Escolha escolha(PerfilTreino p, {DiaTreino dia = const DiaTreino(), Adaptacao? a}) => Escolha(p, a ?? Adaptacao(p, const {}), dia);
({String grupo, String mov, String r}) it(String g, String m, String r) => (grupo: g, mov: m, r: r);
Set<String> movs(List<Passo> l) => {for (final x in l) if (x.mov.isNotEmpty) x.mov};
TreinoFeito treino(DateTime d, {String p = 'forca'}) => TreinoFeito(d, {'p': p, 'min': 5, 'forca': p == 'forca'});

void main() {
  group('segurança', () {
    test('caso de saúde sem médico: só respiração, seja como for que chegou', () {
      for (final caso in casosDeCuidado) {
        for (final h in jeitosDeChegar.keys) {
          final s = escolha(perfil(saude: [caso])).sugerir(h);
          expect((s.pratica, s.minutos), ('respirar', 3), reason: '$caso $h');
        }
      }
    });
    test('médico liberou: treina, sempre no passo mais leve', () {
      final p = perfil(saude: ['cor'], mais: {'medico_treino': true}, dados: {'nv': {'pernas': 1, 'empurrar': 1}});
      final e = escolha(p);
      expect(e.sugerir('bem').pratica, 'forca');
      expect(movs(montarTreino(e, e.sugerir('bem'))), isNot(contains('agacha')));
      expect(e.pode('cachorro'), isFalse);
    });
    test('nenhuma combinação de dores deixa passar um movimento que usa a parte', () {
      final r = regioes.keys.toList();
      for (var b = 0; b < 1 << r.length; b++) {
        final dores = [for (var i = 0; i < r.length; i++) if (b >> i & 1 == 1) r[i]];
        for (final casa in [<String>[], ['cad']]) {
          final p = perfil(dores: dores, casa: casa), e = escolha(p);
          for (final h in ['bem', 'tenso', 'cansa']) {
            for (final d in duracoes) {
              final a = Adaptacao(p, {'dur': d, 'dias': 3}), s = escolha(p, a: a).sugerir(h), l = montarTreino(escolha(p, a: a), s);
              expect(l, isNotEmpty);
              for (final m in movs(l)) {
                expect(e.pode(m), isTrue, reason: '$m com $dores');
              }
            }
          }
        }
      }
    });
    test('jejum longo: sem força nem cabeça para baixo; comeu há pouco: só avisa', () {
      final e = escolha(perfil(), dia: const DiaTreino(horasSemComer: 15));
      final s = e.sugerir('bem');
      expect(s.pratica, 'yoga');
      expect(s.porque.first, contains('15 horas'));
      expect(e.pode('cachorro'), isFalse);
      expect(e.travaForca(), 'Depois da sua refeição');
      final comeu = escolha(perfil(), dia: const DiaTreino(comeuHaPouco: true)), depois = comeu.sugerir('bem');
      expect((depois.pratica, depois.porque.first), ('forca', avisoComeu));
      expect(comeu.travaForca(), '');
      expect(comeu.pode('cachorro'), isFalse, reason: 'de cabeça para baixo com o estômago cheio');
      expect(escolha(perfil(saude: ['cor']), dia: const DiaTreino(comeuHaPouco: true)).sugerir('bem').pratica, 'respirar');
      expect(escolha(perfil(), dia: const DiaTreino(semanaCheia: true)).sugerir('cansa').pratica, 'respirar');
    });
    test('dor no meio do treino tira também os próximos que usam a parte', () {
      final p = perfil(), e = escolha(p, a: Adaptacao(p, const {'dur': 20, 'dias': 3}));
      for (final r in regioes.keys) {
        final a = Andamento(e, e.sugerir('bem'))..pos = 1;
        final novo = a.trocar(dor: r);
        expect(novo, isNotNull);
        for (final x in a.passos.skip(1).where((x) => x.tipo == TipoPasso.movimento)) {
          expect(x.m.forca, isNot(contains(r)), reason: '$r em ${x.mov}');
        }
      }
    });
  });

  group('montar', () {
    test('o tempo fica perto do combinado', () {
      final p = perfil();
      for (final d in duracoes) {
        final e = escolha(p, a: Adaptacao(p, {'dur': d, 'dias': 3})), n = minutosDe(montarTreino(e, e.sugerir('bem')));
        expect(n, inInclusiveRange((d * .6).floor(), (d * 1.35).ceil()), reason: 'força $d');
        final y = minutosDe(montarTreino(e, Sugestao('yoga', 'costas', d, const [])));
        expect(y, inInclusiveRange((d * .6).floor(), (d * 1.35).ceil()), reason: 'yoga $d');
      }
    });
    test('treino curto reveza os grupos e começa pelo que faltou', () {
      final p = perfil(), a = Adaptacao(p, const {'dur': 3});
      final vistos = <String>{};
      for (var i = 0; i < 3; i++) {
        final l = montarTreino(escolha(p, a: a), const Sugestao('forca', '', 3, []));
        final gs = {for (final x in l) if (x.grupo.isNotEmpty) x.grupo};
        vistos.addAll(gs);
        a.registrar([for (final g in gs) it(g, 'x', 'certo')]);
      }
      expect(vistos, passosDoGrupo.keys.toSet());
      a.registrar([it('pernas', 'cadeira', 'certo'), it('quadril', 'ponte', 'falta')]);
      expect(escolha(p, a: a).movimentosDeForca().first, 'ponte');
    });
  });

  group('adaptação', () {
    test('fácil sobe já; na medida sobe no segundo; difícil só alivia no segundo e dá para desfazer', () {
      final a = Adaptacao(perfil(), const {});
      expect(a.registrar([it('pernas', 'cadeira', 'facil')]).single.leve, isFalse);
      expect(a.extra('pernas'), 2);
      expect(a.registrar([it('costas', 'superh', 'certo')]), isEmpty);
      expect(a.registrar([it('costas', 'superh', 'certo')]), hasLength(1));
      a.registrar([it('empurrar', 'parede', 'dificil'), it('abdomen', 'inseto', 'certo'), it('costas', 'superh', 'certo')]);
      expect(a.extra('empurrar'), 0);
      a.registrar([it('empurrar', 'parede', 'dificil'), it('abdomen', 'inseto', 'certo'), it('costas', 'superh', 'certo')]);
      expect(a.extra('empurrar'), -2);
      expect(a.antes, isNotNull);
      final volta = Adaptacao(a.perfil, a.json)..desfazer(null);
      expect(volta.extra('empurrar'), 0);
      expect(volta.antes, isNull);
    });
    test('passo novo é sempre perguntado, e recusar não insiste no mesmo treino', () {
      final a = Adaptacao(perfil(), const {'g': {'empurrar': {'x': 4}}});
      a.registrar([it('empurrar', 'parede', 'facil')]);
      expect(a.propostas, ['empurrar']);
      expect(a.passo('empurrar'), 0);
      a.aceitarPasso('empurrar');
      expect((a.passo('empurrar'), a.extra('empurrar')), (1, -2));
      expect(a.propostas, isEmpty);
    });
    test('sem cadeira não propõe a flexão inclinada; quem tem caso de saúde não sobe', () {
      final a = Adaptacao(perfil(casa: ['chao']), const {'g': {'empurrar': {'x': 4}}})..registrar([it('empurrar', 'parede', 'facil')]);
      expect(a.propostas, isEmpty);
      expect(a.extra('empurrar'), 6);
      final b = Adaptacao(perfil(saude: ['pref']), const {})..registrar([it('pernas', 'cadeira', 'facil')]);
      expect(b.extra('pernas'), 0);
    });
    test('dois treinos difíceis aliviam tudo; dois pela metade encurtam', () {
      final a = Adaptacao(perfil(), const {'dur': 10, 'g': {'empurrar': {'x': 2}}});
      final d = [it('empurrar', 'parede', 'dificil'), it('pernas', 'cadeira', 'dificil')];
      a.registrar(d);
      expect(a.registrar(d).single.t, startsWith('Corpo todo'));
      expect((a.extra('empurrar'), a.extra('costas')), (0, -2));
      a.registrar([it('pernas', 'cadeira', 'falta')], incompleto: true);
      a.registrar([it('pernas', 'cadeira', 'falta')], incompleto: true);
      expect(a.dur, 5);
    });
    test('nunca sai dos limites, seja qual for a sequência', () {
      const r = ['facil', 'certo', 'dificil', 'falta'];
      final a = Adaptacao(perfil(), const {});
      for (var i = 0; i < 4000; i++) {
        final x = (i * 2654435761) % 4294967296;
        a.registrar([for (final (k, g) in passosDoGrupo.keys.indexed) it(g, passosDoGrupo[g]![a.passo(g)], r[(x >> (k * 3)) % 4])], incompleto: x % 7 == 0, completo: x % 7 != 0);
        if (x % 5 == 0) a.fecharSemana(x % 4, 3);
        if (x % 53 == 0) a.ausencia(x % 60);
        if (x % 3 == 0) [...a.propostas].forEach(a.aceitarPasso);
        if (x % 11 == 0 && a.maior != null) a.aceitarSemana();
        for (final g in passosDoGrupo.keys) {
          expect(a.extra(g), inInclusiveRange(-4, 6));
          expect(a.passo(g), inInclusiveRange(0, passosDoGrupo[g]!.length - 1));
        }
        expect(duracoes, contains(a.dur));
        expect(a.dias, inInclusiveRange(2, 5));
        expect(a.log.length, lessThanOrEqualTo(12));
      }
    });
  });

  group('tempo', () {
    final seg = DateTime(2026, 12, 7); // segunda-feira
    test('repetir a conferência não muda nada, e a ausência alivia uma vez só', () {
      final p = perfil(), t = [treino(seg)], agora = seg.add(const Duration(days: 9, hours: 8));
      final a = Adaptacao(p, const {});
      passarOTempo(a, p, t, agora, comecou: seg);
      final b = Adaptacao(p, const {});
      passarOTempo(b, p, t, agora, comecou: seg);
      expect(a.json.toString(), b.json.toString());
      expect((a.volta, a.extra('pernas')), (9, -2));
      a.desfazer(chaveDia(seg));
      passarOTempo(a, p, t, agora, comecou: seg);
      expect((a.volta, a.extra('pernas')), (0, 0));
    });
    test('duas semanas completas propõem; duas fracas diminuem', () {
      final p = perfil();
      List<TreinoFeito> semanas(int n, List<int> dias) => [for (var s = 0; s < n; s++) for (final d in dias) treino(somaDias(seg, s * 7 + d))];
      final a = Adaptacao(p, const {});
      passarOTempo(a, p, semanas(2, [0, 2, 4]), somaDias(seg, 14), comecou: seg);
      expect(a.maior, {'dur': 10});
      final b = Adaptacao(p, const {});
      passarOTempo(b, p, semanas(2, [4]), somaDias(seg, 14), comecou: seg);
      expect(b.dias, 2);
    });
    test('quem começou no meio da semana não é cobrado por ela', () {
      final p = perfil(), qui = somaDias(seg, 3), a = Adaptacao(p, const {});
      passarOTempo(a, p, [treino(qui)], somaDias(seg, 7), comecou: qui);
      expect((a.fraca, a.forte), (0, 0));
    });
    test('o dia perdido anda para a frente, sem dívida', () {
      final p = perfil(), a = Adaptacao(p, const {}), qua = somaDias(seg, 2);
      final s = semanaDe(qua, p, a, const []);
      expect([for (final d in s) d.tipo].where((t) => t.isNotEmpty), ['forca', 'yoga', 'forca']);
      expect(s.take(2).every((d) => d.tipo.isEmpty), isTrue);
      final dom = semanaDe(somaDias(seg, 6), p, a, const []);
      expect(dom.where((d) => d.tipo.isNotEmpty), hasLength(1));
      expect(tipoDeHoje(qua, semanaDe(qua, p, a, [treino(somaDias(qua, -1))]), [treino(somaDias(qua, -1))]), 'yoga');
    });
    test('conversa da Sweet só com muitos dias sem ânimo, e não todo dia', () {
      Map<String, String> dias(int n, String c) => {for (var i = 0; i < n; i++) chaveDia(somaDias(seg, -i)): c};
      expect(semanasDificeis(dias(8, 'animo'), seg), isTrue);
      expect(semanasDificeis(dias(3, 'animo'), seg), isFalse);
      expect(semanasDificeis(dias(10, 'bem'), seg), isFalse);
      expect(semanasDificeis(dias(8, 'animo'), seg, ultima: somaDias(seg, -5)), isFalse);
    });
  });

  test('andamento: notas mudam as próximas repetições e o ruim encurta', () {
    final p = perfil(), e = escolha(p, a: Adaptacao(p, const {'dur': 10}));
    final a = Andamento(e, e.sugerir('bem'));
    final n = a.passos.length;
    a.proximo(); // aquecimento
    final antes = a.reps(a.atual);
    a.proximo();
    a.notar('facil');
    a.notar('dificil');
    expect(a.ajuste, -2);
    a.proximo();
    expect(a.reps(a.atual), antes - 2);
    a.avaliar('ruim');
    expect(a.passos.length, lessThan(n));
    expect(a.passos.last.nota, 'alongamento');
    while (!a.acabou) {
      a.proximo();
    }
    expect(a.resultado().first.r, 'dificil');
    expect(a.incompleto, isFalse);
  });

  test('entrevista: uma resposta, várias e o "nenhum"', () {
    expect(responder(perguntaDe('obj'), ['vida'], 'dor'), ['dor']);
    expect(responder(perguntaDe('saude'), ['nenhum'], 'diab'), ['diab']);
    expect(responder(perguntaDe('saude'), ['diab', 'rim'], 'nenhum'), ['nenhum']);
    expect(responder(perguntaDe('casa'), ['cad'], 'ela'), ['cad', 'ela']);
    expect(responder(perguntaDe('casa'), ['cad'], 'cad'), isEmpty);
  });

  test('medidas: vírgula vale, absurdo não, e diferença pequena é igual', () {
    expect(lerMedida('cintura', '93,5').valor, 93.5);
    expect(lerMedida('cintura', '').erro, isNull);
    expect(lerMedida('cintura', '9').erro, isNotNull);
    expect(lerMedida('peso', 'abc').erro, isNotNull);
    const a = Retrato(semana: 1, medidas: {'cintura': 94}), b = Retrato(semana: 5, medidas: {'cintura': 93}), c = Retrato(semana: 9, medidas: {'cintura': 91});
    expect(leituraDaMedida(const [a, b], 'cintura'), contains('igual'));
    expect(leituraDaMedida(const [a, b, c], 'cintura'), '3 cm a menos desde a semana 1.');
    final l = guardarRetrato(const [], const Retrato(semana: 4, mente: [0, null, 1]), [2, 1, 1]);
    expect(l, hasLength(2));
    expect(l.last.mente, [0, 1, 1]);
    expect(guardarRetrato(l, const Retrato(semana: 4), const []), hasLength(2));
  });
}
