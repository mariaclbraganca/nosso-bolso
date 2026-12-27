import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/economia_provider.dart';
import '../../core/services/economia_api.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../sheets/comum.dart' show avisar, mensagemErro;
import 'meta_escolher.dart';
import 'meta_fim.dart';

/// Cartão do Início: a meta em andamento ou o mês que terminou.
class CartaoMetaGasto extends ConsumerWidget {
  const CartaoMetaGasto({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fim = ref.watch(metaGastoProvider(mesPassado)).valueOrNull, agora = ref.watch(metaGastoProvider(mesDeHoje)).valueOrNull;
    final terminou = fim != null && fim.separado == null, m = terminou ? fim : agora;
    final g = m == null ? null : ref.watch(gastosDoMesProvider(m.mes)).where((g) => g.id == m.envelopeId).firstOrNull;
    if (m == null || g == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: CartaoNB(
        onTap: () => abrirTela(context, terminou ? FimDaMetaTela(m) : const VerMetaTela()),
        child: Row(children: [
          const Icone('estrela', cor: NBColors.verde),
          const SizedBox(width: NBSpacing.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(terminou ? 'A meta de ${nomeMes(m.mes)} terminou' : 'Meta de gasto: ${g.nome}', style: NBText.rotulo),
              Text(terminou ? 'Toque para ver como ficou' : 'Gastou ${brl(g.gasto)}. A meta é ${brl(m.alvo)}.', style: NBText.legenda),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: NBColors.verde),
        ]),
      ),
    );
  }
}

class VerMetaTela extends ConsumerWidget {
  const VerMetaTela({super.key});

  Future<void> _parar(BuildContext context, WidgetRef ref, MetaGasto m) async {
    final c = ProviderScope.containerOf(context, listen: false);
    try {
      await ref.apagarMetaDeGasto(m.mes);
      if (context.mounted) Navigator.pop(context);
      avisar('Meta apagada. O limite continua o mesmo.', desfazer: () async {
        await c.read(economiaApiProvider).guardarMeta(m);
        c.invalidate(metaGastoProvider(m.mes));
      });
    } catch (e) {
      avisar('Não consegui apagar. ${mensagemErro(e)}', erro: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lida = ref.watch(metaGastoProvider(mesDeHoje)), m = lida.valueOrNull;
    final g = ref.watch(gastosDoMesProvider(mesDeHoje)).where((g) => g.id == m?.envelopeId).firstOrNull;
    if (m == null || g == null) {
      return TelaSimples('Como está a minha meta', filhos: [
        if (lida.isLoading)
          const SizedBox(height: 240, child: UnicornCarregando(texto: 'Abrindo a meta…'))
        else ...[
          const GuiaFala(UnicornType.geronimo, 'Não há meta de gasto neste mês.'),
          BotaoLargo('Escolher um gasto', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const EscolherGastoTela())),
        ],
      ]);
    }
    final c = contaDaMeta(g, m.mes, DateTime.now()), passou = g.gasto > m.alvo, estourou = g.gasto > g.limite, ideia = ideiaParaGastarMenos(g.nome);
    final semana = brl(c.porSemana(m.alvo).floorToDouble());
    return TelaSimples('Como está a minha meta', filhos: [
      GuiaFala(
          passou ? UnicornType.geronimo : UnicornType.happy,
          estourou
              ? 'Passou do limite em ${brl(g.gasto - g.limite)}. Vamos ver de onde tirar.'
              : passou
                  ? 'Passou da meta, mas ainda está dentro do limite. Faltam ${brl(g.limite - g.gasto)} para chegar nele.'
                  : c.diasQueFaltam < 7
                      ? 'Até o fim do mês, dá para gastar $semana e continuar na meta.'
                      : 'Em sete dias, dá para gastar $semana e continuar na meta.',
          humor: passou ? UnicornMood.thinking : UnicornMood.celebrate,
          mais: 'A barra cheia é o que já foi gasto. O primeiro risco é a sua meta. O segundo risco é o limite.'),
      CartaoCuidar(titulo: g.nome, filhos: [
        Text('Gastou ${brl(g.gasto)} até o dia ${DateTime.now().day}', style: NBText.corpo),
        const SizedBox(height: 12),
        TrilhoDaMeta(gasto: g.gasto, alvo: m.alvo, limite: g.limite),
        const SizedBox(height: 10),
        Par('Sua meta', brl(m.alvo)),
        Par('Limite do mês', brl(g.limite)),
        if (ideia != null) Nota('Um jeito de conseguir: $ideia.'),
      ]),
      const Nota('A meta não muda o “Pode gastar”. Ele só melhora quando entra dinheiro de verdade.'),
      BotaoLargo('Mudar a meta', onTap: () => abrirTela(context, c.cabe ? ValorDaMetaTela(g) : const EscolherGastoTela())),
      LinkCuidar('Parar esta meta', onTap: () => _parar(context, ref, m)),
    ]);
  }
}

/// A barra do gasto com um risco na meta e outro no limite.
class TrilhoDaMeta extends StatelessWidget {
  const TrilhoDaMeta({super.key, required this.gasto, required this.alvo, required this.limite});
  final double gasto, alvo, limite;

  @override
  Widget build(BuildContext context) {
    final tudo = [gasto, limite, 1.0].reduce((a, b) => a > b ? a : b);
    return Semantics(
      label: 'Gastou ${brl(gasto)}. Meta ${brl(alvo)}. Limite ${brl(limite)}.',
      excludeSemantics: true,
      child: LayoutBuilder(builder: (_, b) {
        Widget risco(double v, bool emCima) => Positioned(
              left: (v / tudo * b.maxWidth - 3).clamp(0, b.maxWidth - 3),
              top: emCima ? 14 : 20,
              child: Container(width: 3, height: 28, color: NBColors.tinta),
            );
        Widget nome(double v, String t, bool emCima) => Positioned(
              top: emCima ? 0 : null,
              bottom: emCima ? null : 0,
              left: v / tudo < .5 ? v / tudo * b.maxWidth : null,
              right: v / tudo < .5 ? null : b.maxWidth - v / tudo * b.maxWidth,
              child: Text(t, textScaler: TextScaler.noScaling, style: apoio.copyWith(fontSize: 13, height: 1)),
            );
        return SizedBox(
          height: 62,
          child: Stack(children: [
            Positioned(left: 0, right: 0, top: 20, height: 22, child: Container(decoration: BoxDecoration(color: NBColors.linha, borderRadius: BorderRadius.circular(8)))),
            Positioned(left: 0, top: 20, height: 22, width: gasto / tudo * b.maxWidth, child: Container(decoration: BoxDecoration(color: gasto > limite ? NBColors.estouro : gasto > alvo ? NBColors.ambarBarra : NBColors.verde, borderRadius: BorderRadius.circular(8)))),
            risco(alvo, true), risco(limite, false), nome(alvo, 'Meta', true), nome(limite, 'Limite', false),
          ]),
        );
      }),
    );
  }
}
