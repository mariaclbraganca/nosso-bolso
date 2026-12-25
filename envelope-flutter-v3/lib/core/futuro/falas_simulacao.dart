/// O que o time diz numa simulação e como reage ao que a pessoa muda.
/// Vale para qualquer objetivo: só usa os custos e o diagnóstico.
library;

import '../../ui/theme/nb_theme.dart' show brl;
import '../plano/falas.dart' show Fala;
import '../providers/unicorn_team.dart';
import 'custos.dart';
import 'falas_futuro.dart' show fala, juntarNomes;
import 'simulacao.dart';
import 'simulador.dart';

final falasDaListaDeSimulacoes = <Fala>[
  fala(UnicornType.happy, UnicornMood.focus, 'Qual é o próximo sonho? Montem os custos, e eu ajudo a achar o caminho.'),
  fala(UnicornType.astrix, UnicornMood.wave, 'Não sabem o valor de tudo? Incluam mesmo assim. Eu marco o que falta orçar.'),
  fala(UnicornType.geronimo, UnicornMood.thinking,
      'Deixem uma folga para imprevistos. É melhor sobrar do que apertar no meio do caminho.'),
];

/// O diagnóstico em uma ou duas frases.
String explicacao(Simulador sim, Simulacao s) {
  final v = sim.veredito(s), d = sim.diagnostico(s), c = sim.conta(s), k = sim.quando(s), b = sim.base;
  final depois = sim.depois(s, k);
  if (v == Veredito.faltaOrcar) return 'Inclua os custos abaixo. O diagnóstico aparece assim que houver o primeiro valor.';
  if (v == Veredito.melhora) {
    return 'Alivia ${brl(-c.mes)} por mês a partir de ${b.nome(k)}.'
        '${depois < -0.004 ? ' O mês ainda fica faltando ${brl(-depois)}, mas menos do que hoje.' : ''}';
  }
  if (d.ok) {
    return 'Dá para fazer em ${b.nome(k)}. '
        '${c.mes > 0 && d.pior != null ? 'No mês mais apertado ainda sobram ${brl(d.pior!)}.' : 'Sobram ${brl(d.sobra)} depois de pagar tudo.'}';
  }
  final quem = d.mesDaFalta, p = <String>[];
  if (!d.okNaHora && quem != null) {
    p.add(d.falta - d.doObjetivo > 1 && d.doObjetivo > 0
        ? 'Até ${b.nome(quem)} faltam ${brl(d.falta)}. Só ${brl(d.doObjetivo)} são deste objetivo; o resto são os meses no vermelho.'
        : 'Em ${b.nome(quem)} faltam ${brl(d.falta)} para pagar o que vence até lá.');
  } else {
    p.add('Com o peso mensal, o mês mais apertado fica ${brl(-(d.pior ?? 0))} no vermelho.');
  }
  if (sim.acoes.every((a) => s.acoes.contains(a.chave))) {
    p.add('Nem com todas as ações ligadas dá: falta renda nova, mais prazo ou um custo menor.');
  }
  return p.join(' ');
}

String _minuscula(String t) => t.isEmpty ? t : '${t[0].toLowerCase()}${t.substring(1)}';

List<Fala> falasDaSimulacao(Simulador sim, Simulacao s) {
  final v = sim.veredito(s), texto = explicacao(sim, s);
  if (v == Veredito.faltaOrcar) {
    return [
      fala(UnicornType.astrix, UnicornMood.wave, texto),
      fala(UnicornType.happy, UnicornMood.focus, 'Comecem por um custo só. O primeiro passo é o mais importante!'),
    ];
  }
  final d = sim.diagnostico(s), cabe = v.nivel == NivelVeredito.ok, hoje = sim.livre(s, 0), maior = sim.maiorCusto(s);
  final semValor = [for (final c in s.custos) if (valorDoCusto(s, c) < 0.005) _minuscula(c.nome)];
  final soltas = [for (final a in sim.acoes) if (!s.acoes.contains(a.chave) && a.porMes > 0 && !a.incerta) a]
    ..sort((a, b) => b.porMes.compareTo(a.porMes));
  return [
    switch (v) {
      Veredito.cabe => fala(UnicornType.sweet, UnicornMood.celebrate, texto),
      Veredito.melhora => fala(UnicornType.sweet, UnicornMood.love, texto),
      Veredito.comAjustes => fala(UnicornType.happy, UnicornMood.focus, 'Com alguns ajustes dá! $texto'),
      _ => fala(UnicornType.geronimo, UnicornMood.thinking, texto),
    },
    if (!cabe && hoje < -0.004)
      fala(UnicornType.astrix, UnicornMood.thinking,
          'O mês já começa faltando ${brl(-hoje)}. Fechar essa conta vem antes de guardar.'),
    if (!d.okPorMes && !d.okNaHora)
      fala(UnicornType.geronimo, UnicornMood.thinking,
          'E depois tem o peso mensal: o mês mais apertado fica ${brl(-d.pior!)} no vermelho.'),
    if (!cabe && soltas.isNotEmpty)
      fala(UnicornType.happy, UnicornMood.focus,
          'Um bom começo: ${_minuscula(soltas.first.titulo)}. Só isso já dá ${brl(soltas.first.porMes)} por mês.'),
    if (semValor.isNotEmpty)
      fala(UnicornType.astrix, UnicornMood.thinking,
          '${semValor.length == 1 ? 'Falta' : 'Faltam'} orçar: ${juntarNomes(semValor)}. O resultado real é pior que este.'),
    if (maior != null && s.custos.length > 1)
      fala(UnicornType.astrix, UnicornMood.wave,
          'O maior custo é ${_minuscula(maior.nome)}, com ${brl(valorDoCusto(s, maior))}. É onde pesquisar preço rende mais.'),
    if (cabe)
      fala(UnicornType.geronimo, UnicornMood.thinking,
          'Isso vale se as categorias ficarem em ${brl(sim.base.gastoCategorias(sim.cenario))} por mês. Vale conferir de vez em quando.'),
  ];
}

/// Reação ao que acabou de mudar (null = nada relevante). [festa]: começou a caber.
({Fala fala, bool festa})? reacaoDaSimulacao(Simulador sim, Simulacao antes, Simulacao depois) {
  if (depois.custos.isEmpty && depois.vazia) return null;
  final va = sim.veredito(antes), vd = sim.veredito(depois);
  if (vd == Veredito.faltaOrcar) return null;
  final da = sim.diagnostico(antes), dd = sim.diagnostico(depois), dif = da.extra - dd.extra;
  final cabia = va.nivel == NivelVeredito.ok, cabe = vd.nivel == NivelVeredito.ok;
  if (cabe && !cabia) {
    return (
      fala: fala(UnicornType.sweet, UnicornMood.celebrate,
          vd == Veredito.cabe ? 'Agora cabe! ${depois.nome} em ${sim.base.nome(sim.quando(depois))}.' : 'Assim o mês melhora!'),
      festa: true,
    );
  }
  if (cabia && !cabe) {
    return (fala: fala(UnicornType.geronimo, UnicornMood.chaos, 'Opa! Assim deixa de caber: faltam ${brl(dd.extra)} por mês.'), festa: false);
  }
  if (dif > 1) {
    return (
      fala: fala(UnicornType.happy, UnicornMood.celebrate, 'Boa! Ficou ${brl(dif)} por mês mais perto. Ainda faltam ${brl(dd.extra)}.'),
      festa: false,
    );
  }
  if (dif < -1) return (fala: fala(UnicornType.geronimo, UnicornMood.thinking, 'Atenção: assim pede mais ${brl(-dif)} por mês.'), festa: false);
  return null;
}
