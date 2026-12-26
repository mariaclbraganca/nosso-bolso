import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../shell/abas_modulos.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import 'arco_jejum.dart';
import 'cartoes_leitura.dart';
import 'folhas_dia.dart';
import 'folhas_jejum.dart';
import 'navegacao.dart';
import 'semana_familia.dart';

/// Tela principal: o arco, os horários e o botão do momento.
class TelaPrincipalJejum extends ConsumerWidget {
  const TelaPrincipalJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falta = ref.watch(mostrarFaltaProvider), fala = ref.watch(falaJejumProvider);
    return RelogioVivo(builder: (context, agora) {
      final m = j.em(agora), a = j.ativo;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Topo(j, m, agora),
        _Quadro(j, m, agora),
        const SizedBox(height: 18),
        ArcoJejum(
          momento: m,
          plano: j.plano,
          mostrarFalta: falta,
          onTrocar: () => m.parado ? ref.irJejum(TelaJejum.planos) : ref.read(mostrarFaltaProvider.notifier).state = !falta,
        ),
        if (!m.parado)
          Row(children: [
            _Hora(m.emJejum ? 'Início' : 'Próximo início', quando(m.inicio, agora),
                () => a != null ? mudarInicio(context, ref, a) : mudarProximo(context, ref, m.inicio)),
            _Hora(m.emJejum ? 'Fim' : 'Próximo fim', quando(m.fim, agora),
                () => a != null ? mudarFim(context, ref, a, m.fim) : ref.irJejum(TelaJejum.planos),
                fim: true),
          ]),
        if (m.emJejum)
          BotaoLargo(m.chegou ? 'Concluir jejum' : 'Encerrar jejum',
              tipo: m.chegou ? TipoBotao.principal : TipoBotao.cinza, onTap: () => encerrarJejum(context, ref))
        else ...[
          BotaoLargo('Começar jejum de ${j.plano} horas', tipo: TipoBotao.principal, onTap: () => comecarJejum(context, ref)),
          BotaoLargo('Registrar refeição', tipo: TipoBotao.cinza, onTap: () => registrarRefeicao(context, ref)),
        ],
        FalaCuidar(
          UnicornType.raposa,
          m.chegou ? UnicornMood.celebrate : m.emJejum ? UnicornMood.love : UnicornMood.focus,
          m.emJejum ? falaEmJejum(j, m.chegou) : fala ?? 'Coma com calma e até ficar bem.',
        ),
        if (m.emJejum) LinkCuidar('Não me sinto bem', onTap: () => naoMeSintoBem(context, ref)),
        const SizedBox(height: 12),
        SemanaEmFamilia(j),
        const ParaLer(),
        const DicaDoDia(),
      ]);
    });
  }
}

class _Topo extends ConsumerWidget {
  const _Topo(this.j, this.m, this.agora);
  final MeuJejum j;
  final MomentoJejum m;
  final DateTime agora;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = j.ativo?.meta?.round() ?? j.plano, ml = j.agua(agora);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        BotaoRedondo('volta', dica: 'Voltar para Alimentação', onTap: () => ref.read(abaAlimentacaoProvider.notifier).state = 0),
        const SizedBox(width: 8),
        Flexible(
          child: Semantics(
            button: true,
            label: 'Plano de $h horas. Mudar',
            excludeSemantics: true,
            child: Material(
              color: NBColors.cartao,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => ref.irJejum(TelaJejum.planos),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: FittedBox(
                    child: Row(children: [
                      Text('$h:${24 - h}', style: NBText.secao),
                      const SizedBox(width: 4),
                      const Icone('vai', tamanho: 18, cor: NBColors.tinta),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        BotaoRedondo('pontos', dica: 'Mais opções', onTap: () => maisOpcoes(context, ref)),
        const SizedBox(width: 8),
        Stack(alignment: Alignment.center, children: [
          BotaoRedondo('garrafa',
              dica: 'Água: $ml de ${j.metaAgua} ml', frente: CorCuidar.agua, onTap: () => ref.irJejum(TelaJejum.agua)),
          IgnorePointer(
            child: SizedBox.square(
              dimension: 44,
              child: CircularProgressIndicator(value: (ml / j.metaAgua).clamp(0, 1), strokeWidth: 4, color: CorCuidar.agua),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// O balão que diz em que etapa a pessoa está.
class _Quadro extends ConsumerWidget {
  const _Quadro(this.j, this.m, this.agora);
  final MeuJejum j;
  final MomentoJejum m;
  final DateTime agora;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icone, titulo, texto) = m.chegou
        ? ('ok', 'Você chegou onde queria!', 'Encerre quando for comer.')
        : !m.emJejum && j.descansoHoje(agora)
            ? ('lua', 'Hoje é dia de descanso', 'Está no seu plano. Coma bem.')
            : m.parado
                ? ('prato', 'Quando quiser, é só começar', 'Seu plano é ${j.plano} horas. Dá para mudar.')
                : (m.etapa.icone, m.etapa.nome, m.etapa.resumo);
    return Material(
      color: NBColors.cartao,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => ref.irJejum(m.parado ? TelaJejum.planos : TelaJejum.corpo),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Icone(icone, tamanho: 34, cor: CorCuidar.brasa),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo, style: NBText.secao.copyWith(height: 1.25)),
                Text(texto, style: NBText.legenda.copyWith(fontSize: 14)),
              ]),
            ),
            const Icone('vai', cor: NBColors.tintaSuave),
          ]),
        ),
      ),
    );
  }
}

class _Hora extends StatelessWidget {
  const _Hora(this.rotulo, this.valor, this.onTap, {this.fim = false});
  final String rotulo, valor;
  final VoidCallback onTap;
  final bool fim;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          label: '$rotulo: $valor. Mudar',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: fim ? Alignment.centerRight : Alignment.centerLeft,
                child: Column(crossAxisAlignment: fim ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                  Text(rotulo, style: NBText.legenda.copyWith(fontSize: 14)),
                  Row(children: [
                    Text(valor, style: NBText.rotulo.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    const CircleAvatar(radius: 13, backgroundColor: NBColors.verdeClaro, child: Icone('lapis', tamanho: 18, cor: NBColors.verde)),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      );
}
