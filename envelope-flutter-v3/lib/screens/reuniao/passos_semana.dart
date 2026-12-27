import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'passos.dart';

/// Os gastos da semana. Nunca diz quem gastou.
class PassoSemana extends ConsumerWidget {
  const PassoSemana({super.key});
  static const _maximo = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(dinheiroDaSemanaProvider);
    if (s == null) return const SemDinheiro();
    final d = s.d, altos = d.acima.take(4).toList(), marcados = ref.watch(conversaProvider).evitar, dif = d.gastoDaSemana - d.gastoDaSemanaAnterior;
    final outros = [for (final c in d.daSemana) if (!altos.any((a) => a.compra.id == c.id)) c]..sort((a, b) => b.valor.compareTo(a.valor));
    final resto = outros.skip(_maximo).fold(0.0, (v, c) => v + c.valor);
    void marcar(String id, bool evitar) => ref.read(conversaProvider.notifier).update((c) =>
        (passo: c.passo, lazer: c.lazer, evitar: c.evitar[id] == evitar ? ({...c.evitar}..remove(id)) : {...c.evitar, id: evitar}));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(
          UnicornType.astrix,
          humor: altos.isEmpty ? UnicornMood.celebrate : UnicornMood.thinking,
          altos.isEmpty ? 'Nenhum gasto ficou acima do costume nesta semana.' : '${altos.length == 1 ? 'Um gasto ficou' : '${altos.length} gastos ficaram'} acima do costume. Vamos olhar juntos?',
          mais: 'Eu comparo cada gasto com o costume da casa. Passou uma vez e meia do costume, eu destaco. Não mostro quem gastou: a conversa é sobre o gasto, não sobre a pessoa.'),
      CartaoCuidar(filhos: [
        Text('Gastos que variam, do dia ${d.inicioDaSemana.day} ao dia ${d.hoje.day}', style: apoio),
        Numero(reais(d.gastoDaSemana)),
        Text(dif.abs() < 1 ? 'Igual à semana anterior.' : '${reais(dif.abs())} ${dif > 0 ? 'a mais' : 'a menos'} que na semana anterior.', style: NBText.corpo),
      ]),
      for (final a in altos)
        CartaoCuidar(filhos: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: NBColors.ambarClaro, borderRadius: BorderRadius.circular(12)),
              child: Text('Acima do costume', style: NBText.rotulo.copyWith(color: NBColors.ambarTexto)),
            ),
          ),
          const SizedBox(height: 6),
          Text('${s.nomeDe(a.compra)}: ${reais(a.compra.valor)}', style: grande),
          Text('${nomeDoDia(a.compra.data)}. O costume da casa é ${reais(a.costume)}.', style: NBText.corpo),
          Fichas(const {'foi': 'Foi preciso', 'evita': 'Dava para evitar'},
              marcadas: [if (marcados[a.compra.id] case final v?) v ? 'evita' : 'foi'], onTap: (k) => marcar(a.compra.id, k == 'evita')),
        ]),
      CartaoCuidar(titulo: altos.isEmpty ? 'Os gastos' : 'Os outros gastos', filhos: [
        for (final (i, c) in outros.take(_maximo).indexed) Linha(s.nomeDe(c), traco: i > 0, texto: nomeDoDia(c.data), fim: Text(reais(c.valor), style: forte)),
        if (outros.length > _maximo) Linha('Mais ${outros.length - _maximo} gastos menores', fim: Text(reais(resto), style: forte)),
        if (outros.isEmpty) Text(altos.isEmpty ? 'Nenhum gasto anotado nesta semana.' : 'Não houve outros.', style: NBText.corpo),
      ]),
    ]);
  }
}

/// A previsão do fim do mês, com o que cabe por dia.
class PassoRitmo extends ConsumerWidget {
  const PassoRitmo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(dinheiroDaSemanaProvider)?.d;
    if (d == null) return const SemDinheiro();
    if (d.cedoParaPrever || d.combinado <= 0) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        GuiaFala(UnicornType.astrix, humor: UnicornMood.focus, d.combinado <= 0 ? 'Sem um combinado para o mês, eu não consigo comparar.' : 'O mês acabou de começar. Ainda é cedo para prever o fim.'),
        CartaoCuidar(titulo: 'Quanto cabe por dia', filhos: [
          Numero(reais(d.podePorDia)),
          Text('Até o dia ${d.ultimoDia}, para ficar no combinado de ${reais(d.combinado)}.', style: NBText.corpo),
        ]),
      ]);
    }
    final passa = d.passa >= 1, total = (d.fecha > d.combinado ? d.fecha : d.combinado) * 1.06, vem = passa ? ambarDaBarra : const Color(0xFF9CC7BA);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(
          UnicornType.astrix,
          humor: passa ? UnicornMood.thinking : UnicornMood.celebrate,
          passa ? 'Neste ritmo, vai passar ${reais(d.passa)} do combinado.${d.restam > 0 ? ' Ainda dá tempo de ajustar.' : ''}' : 'Neste ritmo, vão sobrar ${reais(-d.passa)} do combinado.',
          mais: 'Eu pego o gasto médio por dia e continuo até o último dia. Uma compra fora do costume entra uma vez só, para não assustar à toa. É uma previsão, não uma certeza.'),
      CartaoCuidar(filhos: [
        Text('Previsão dos gastos que variam no dia ${d.ultimoDia}', style: apoio),
        Numero(reais(d.fecha)),
        const SizedBox(height: 6),
        BarraComRisco([(d.gasto / total, verdeDaBarra), ((d.fecha - d.gasto) / total, vem)], risco: d.combinado / total, leitura: 'Previsão ${reais(d.fecha)}, combinado ${reais(d.combinado)}'),
        const SizedBox(height: 4),
        Legenda(verdeDaBarra, 'Já gasto: ${reais(d.gasto)}'),
        Legenda(vem, 'Até o fim, neste ritmo: ${reais(d.fecha - d.gasto)}'),
        Legenda(NBColors.tinta, 'Combinado: ${reais(d.combinado)}', risco: true),
      ]),
      if (d.restam > 0)
        CartaoCuidar(titulo: passa ? 'Para fechar no combinado' : 'Pode continuar assim', cor: NBColors.ambarClaro, filhos: [
          Text(
              d.podePorDia < 1
                  ? 'O combinado do mês já foi usado. O melhor agora é gastar só com o que não pode esperar.'
                  : '${passa ? 'Gastar até' : 'Cabem até'} ${reais(d.podePorDia.floorToDouble())} por dia daqui em diante. Hoje a média é ${reais(d.porDia)}.',
              style: NBText.corpo),
        ]),
      CartaoCuidar(titulo: 'E o freela, neste ritmo?', filhos: [
        Text(
            d.faltaNesteRitmo < 1
                ? 'O dinheiro que já entrou cobre o mês.'
                : 'Faltam ${reais(d.faltaNesteRitmo)} até o fim do mês${d.faltaNesteRitmo - d.faltaDeFreela >= 1 ? '. Se fecharem no combinado, a falta cai para ${reais(d.faltaDeFreela)}' : ''}.',
            style: NBText.corpo),
      ]),
    ]);
  }
}

class PassoSete extends ConsumerWidget {
  const PassoSete({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(dinheiroDaSemanaProvider), hoje = ref.watch(relogioReuniaoProvider);
    if (s == null) return const SemDinheiro();
    final n = s.contas.length, saldo = s.saldo;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuiaFala(UnicornType.geronimo, humor: n == 0 ? UnicornMood.celebrate : UnicornMood.focus,
          n == 0 ? 'Nenhuma conta para pagar nos próximos sete dias.' : n == 1 ? 'É uma conta nos próximos sete dias.' : 'São $n contas nos próximos sete dias.'),
      if (n > 0) ...[
        CartaoCuidar(filhos: [
          Numero(reais(s.totalContas)),
          for (final (i, c) in s.contas.indexed) Linha('${c.conta['nome'] ?? 'Conta'}', traco: i > 0, texto: diaFalado(c.vence, hoje), fim: Text(reais(c.falta), style: forte)),
        ]),
        if (saldo != null)
          CartaoCuidar(titulo: 'O dinheiro já está na conta?', cor: NBColors.ambarClaro, filhos: [
            Text(saldo >= s.totalContas ? 'Sim. O saldo de hoje paga ${n == 1 ? 'esta conta' : 'todas elas'}.' : 'Ainda não. Faltam ${reais(s.totalContas - saldo)} para pagar ${n == 1 ? 'esta conta' : 'todas elas'}.', style: NBText.corpo),
          ]),
      ],
    ]);
  }
}
