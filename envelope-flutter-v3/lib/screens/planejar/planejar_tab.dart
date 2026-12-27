import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/plano/plano_mensal.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/fixos_provider.dart';
import '../../core/providers/orcamento_mes_provider.dart';
import '../../core/providers/plano_mensal_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../compras_gastos/compras_gastos_tela.dart';
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../meta_gasto/meta_escolher.dart';
import '../sheets/comum.dart';
import 'plano_acoes.dart';
import 'widgets/avisos_boleto.dart';
import 'widgets/categorias_plano_card.dart';
import 'widgets/contas_plano_card.dart';
import 'widgets/linha_plano.dart';
import 'widgets/receitas_plano_card.dart';
import 'widgets/resumo_plano.dart';

/// Planejar: o plano do mês de hoje e o do seguinte, sempre aberto a mudanças.
class PlanejarTab extends ConsumerWidget {
  const PlanejarTab({super.key});

  void _recarregar(WidgetRef ref, String mes) {
    ref.invalidate(itensOrcamentoProvider(mes));
    ref.invalidate(orcadoGravadoProvider(mes));
    ref.invalidate(estadoPlanoProvider(mes));
    ref.invalidate(entradasMesProvider(mes));
    ref.invalidate(entradasMesProvider(somarMeses(mes, -1)));
    ref.invalidate(compromissosCartaoProvider);
    for (final p in [envelopesProvider, transacoesStreamProvider, fixosStreamProvider]) {
      if (ref.read(p).hasError) ref.invalidate(p);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = ref.watch(mesPlanoProvider);
    final plano = ref.watch(planoMensalProvider(mes));
    return Column(children: [
      const Padding(padding: EdgeInsets.fromLTRB(NBSpacing.margemTela, 0, NBSpacing.margemTela, NBSpacing.s), child: Align(alignment: Alignment.centerLeft, child: MesesDoPlano())),
      Expanded(
        child: plano.when(
          skipLoadingOnReload: true,
          loading: () => const UnicornCarregando(texto: 'Abrindo o plano…'),
          error: (e, _) => UnicornErro(mensagem: 'Não consegui abrir o plano agora.', onTentar: () => _recarregar(ref, mes)),
          data: (p) => RefreshIndicator(
            onRefresh: () async => _recarregar(ref, mes),
            child: ListaDoPlano(plano: p),
          ),
        ),
      ),
      if (plano.valueOrNull?.rascunho ?? false) _BarraSalvar(mes: mes),
    ]);
  }
}

class ListaDoPlano extends StatelessWidget {
  const ListaDoPlano({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final p = plano, nome = nomeMes(p.mes);
    // Column (e não lista sob demanda): o campo em edição não pode ser
    // descartado ao rolar, senão perderia o valor digitado.
    return SingleChildScrollView(
      key: PageStorageKey('plano-${p.mes}'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 4, NBSpacing.margemTela, NBSpacing.x4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ResumoPlano(plano: p),
        AvisosBoleto(plano: p),
        if (p.rascunho)
          CartaoRascunho(key: ValueKey(p.mes), plano: p)
        else
          BlocoPlano(
            titulo: 'Plano de $nome',
            legenda: 'Continua aberto: troque valores, inclua ou tire itens quando quiser. Cada mudança é salva na hora.',
            filhos: const [],
          ),
        CategoriasPlanoCard(plano: p),
        if (!p.rascunho)
          BlocoPlano(
            titulo: 'Meta de gasto',
            legenda: 'Escolha um gasto do mês para diminuir. O limite não muda.',
            filhos: [BotaoSecundario(rotulo: 'Escolher um gasto para diminuir', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EscolherGastoTela())))],
          ),
        BlocoPlano(
          titulo: 'Compras e gastos',
          legenda: 'O que está acabando, o que se repete no mês e o que aparece de vez em quando.',
          filhos: [BotaoSecundario(rotulo: 'Ver compras e gastos', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ComprasGastosTela())))],
        ),
        ReceitasPlanoCard(plano: p),
        FaturasPlanoCard(plano: p),
        ContasPlanoCard(plano: p),
        ReservasPlanoCard(plano: p),
      ]),
    );
  }
}

class _BarraSalvar extends StatefulWidget {
  const _BarraSalvar({required this.mes});
  final String mes;

  @override
  State<_BarraSalvar> createState() => _BarraSalvarState();
}

class _BarraSalvarState extends State<_BarraSalvar> {
  bool _salvando = false;

  Future<void> _salvar() async {
    FocusManager.instance.primaryFocus?.unfocus(); // grava o campo em edição
    setState(() => _salvando = true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    await PlanoAcoes(context, widget.mes).salvarPlano();
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(NBSpacing.m),
        decoration: const BoxDecoration(color: NBColors.cartao, border: Border(top: BorderSide(color: NBColors.linha))),
        child: BotaoPrincipal(rotulo: 'Salvar plano de ${nomeMes(widget.mes)}', carregando: _salvando, onPressed: _salvar),
      );
}
