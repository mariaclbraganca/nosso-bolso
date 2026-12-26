import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_dias.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import 'arco_jejum.dart';
import 'folhas_dia.dart';
import 'navegacao.dart';
import 'peso_jejum.dart';

/// Aba Hoje: a semana, o jejum, as refeições e a água num lugar só.
class HojeJejum extends ConsumerWidget {
  const HojeJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = DateTime.now(), fala = ref.watch(falaJejumProvider), falta = ref.watch(mostrarFaltaProvider);
    final refeicoes = j.refeicoes(hoje), ml = j.agua(hoje);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoJejum(
        'Hoje',
        fim: Semantics(
          button: true,
          label: '${j.cuidados} dias cuidados',
          excludeSemantics: true,
          child: ActionChip(
            avatar: const Icone('chama', cor: CorCuidar.brasa),
            label: Text('${j.cuidados}', style: NBText.rotulo.copyWith(fontSize: 16)),
            backgroundColor: NBColors.cartao,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onPressed: () => ref.irJejum(TelaJejum.meu),
          ),
        ),
      ),
      _Semana(j),
      if (fala != null) ...[FalaCuidar.raposa(fala, humor: UnicornMood.celebrate), const SizedBox(height: 14)],
      CartaoCuidar(titulo: 'Jejum', icone: 'prato', onAbrir: () => ref.irJejum(TelaJejum.jejum), filhos: [
        RelogioVivo(builder: (_, agora) {
          final m = j.em(agora);
          if (m.parado) return Text('Seu plano é ${j.plano} horas. Comece quando quiser.', style: NBText.corpo);
          return Column(children: [
            Text(rotuloDoTempo(m, j.plano, falta), style: NBText.legenda.copyWith(fontSize: 15)),
            FittedBox(child: Text(valorDoTempo(m, j.plano, falta), style: NBText.saldo.copyWith(fontSize: 40, height: 1.2))),
            Text(m.etapa.nome, textAlign: TextAlign.center, style: NBText.legenda.copyWith(fontSize: 15)),
          ]);
        }),
      ]),
      CartaoCuidar(titulo: 'Refeições', filhos: [
        if (refeicoes.isEmpty) Text('Nada registrado ainda. Uma foto basta: não precisa contar calorias.', style: NBText.corpo),
        for (final r in refeicoes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r['q']}', style: NBText.rotulo.copyWith(fontSize: 16)),
                  Text('${r['t']}', style: NBText.legenda.copyWith(fontSize: 14)),
                ]),
              ),
              Text('${r['h']}', style: NBText.rotulo.copyWith(fontSize: 16)),
            ]),
          ),
        BotaoLargo('Registrar refeição', tipo: TipoBotao.principal, onTap: () => registrarRefeicao(context, ref)),
      ]),
      CartaoCuidar(titulo: 'Água', icone: 'garrafa', onAbrir: () => ref.irJejum(TelaJejum.agua), filhos: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: '$ml', style: NBText.valorCartao.copyWith(fontSize: 26)),
                TextSpan(text: ' / ${j.metaAgua} ml', style: NBText.corpo),
              ])),
              const SizedBox(height: 8),
              BarraProgresso(ml / j.metaAgua, CorCuidar.agua),
            ]),
          ),
          const SizedBox(width: 14),
          BotaoRedondo('mais',
              dica: 'Bebi um copo de ${j.copo} ml',
              cor: CorCuidar.agua,
              frente: Colors.white,
              onTap: () => ref.read(cuidarProvider.notifier).guardarDia(hoje, {'agua_ml': (ml + j.copo).clamp(0, 8000)})),
        ]),
      ]),
      CartaoCuidar(titulo: 'É fome mesmo?', filhos: [
        Text('Às vezes é sede, cansaço ou vontade. Três perguntas ajudam a perceber.', style: NBText.corpo),
        BotaoLargo('Descobrir', onTap: () => eFomeMesmo(context, ref)),
      ]),
      CartaoPeso(j),
    ]);
  }
}

class BarraProgresso extends StatelessWidget {
  const BarraProgresso(this.valor, this.cor, {super.key});
  final double valor;
  final Color cor;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: LinearProgressIndicator(
          value: valor.clamp(0, 1),
          minHeight: 12,
          color: cor,
          backgroundColor: NBColors.afundado,
          borderRadius: BorderRadius.circular(6),
        ),
      );
}

/// Os sete dias em faixa; o toque corrige.
class _Semana extends ConsumerWidget {
  const _Semana(this.j);
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = DateTime.now(), dias = j.dias(agora), a = j.ativo;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        for (final (k, d) in dias.indexed) Expanded(child: _dia(context, ref, d, k == 6, k == 6 && a != null ? agora.difference(a.inicio).inMinutes / 60 : d.horas)),
      ]),
    );
  }

  Widget _dia(BuildContext context, WidgetRef ref, DiaJejum d, bool hoje, double horas) {
    final folga = d.descanso && horas == 0, s = diaDaSemana(d.data);
    return Semantics(
      button: true,
      label: '${semanaLonga[s]}: ${folga ? 'descanso' : horas > 0 ? horasTexto(horas) : 'sem registro'}. Corrigir',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => corrigirDia(context, ref, d),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(color: hoje ? NBColors.afundado : null, borderRadius: BorderRadius.circular(12)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(children: [
              Text(hoje ? 'Hoje' : semanaCurta[s], style: NBText.legenda),
              Text('${d.data.day}', style: NBText.rotulo.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Container(
                width: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: folga ? NBColors.lavandaClara : horas > 0 ? NBColors.verde : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(folga ? 'folga' : horas > 0 ? '${horas.round()}h' : '–',
                    style: NBText.legenda.copyWith(
                        fontWeight: FontWeight.w700,
                        color: folga ? CorCuidar.lavandaTexto : horas > 0 ? Colors.white : NBColors.tintaSuave)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
