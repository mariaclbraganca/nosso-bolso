import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/contas_lista.dart';
import '../../core/plano/contas_proximas.dart' show mesDoDia;
import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/plano/plano_mes.dart';
import '../../core/providers/cartoes_provider.dart';
import '../../core/providers/contas_provider.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/fixos_provider.dart';
import '../../core/providers/mes_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cartoes/cartoes_screen.dart';
import '../sheets/comum.dart';
import '../cuidar/pecas/tela_simples.dart' show BotaoGrande, abrirTela;
import 'conta_por_vez.dart';
import 'contas_acoes.dart';
import 'planos_screen.dart';
import 'sheet_pagamento_conta.dart';
import 'widgets/contas_card.dart';
import 'widgets/contas_resumo.dart';
import 'widgets/fixos_card.dart';
import 'widgets/form_fixo_sheet.dart';

export '../../core/plano/contas_lista.dart';

String _norm(Object? s) => (s as String? ?? '').toLowerCase().replaceAll(RegExp('[ãâá]'), 'a').trim();

/// A fatura deste cartão já virou conta no mês? ("Fatura Nubank", "Fatura Azul"
/// para o principal; "Cartão Bia" ou "Fatura Cartão Bia" para os outros.)
bool faturaJaLancada(Cartao cartao, List<Cartao> todos, List<Map<String, dynamic>> contas) {
  final outros = [for (final c in todos) if (c.id != cartao.id) _norm(c.nome).replaceFirst('cartao ', '')];
  final meu = _norm(cartao.nome).replaceFirst('cartao ', '');
  return contas.any((c) {
    final n = _norm(c['nome']);
    if (!cartao.principal) return n == _norm(cartao.nome) || (n.startsWith('fatura') && n.contains(meu));
    return n.startsWith('fatura') && !outros.any((o) => o.isNotEmpty && n.contains(o));
  });
}

/// Contas do mês: gastos fixos (Supabase) e boletos juntos, mais a fatura de
/// cada cartão que vence no mês enquanto ainda não virou conta.
class ContasTab extends ConsumerWidget {
  const ContasTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = ref.watch(mesAtualProvider);
    final boletos = ref.watch(contasMesProvider(mes));
    final contas = juntarContas(ref.watch(fixosMesAtualProvider), boletos.valueOrNull ?? const []);
    final totalContas = contas.fold(0.0, (s, c) => s + ((c['valor'] as num?)?.toDouble() ?? 0));
    final pagoContas = contas.fold(0.0, (s, c) => s + CaixaDoMes.pagoDe(c));
    final cartoes = ref.watch(cartoesProvider).valueOrNull ?? const [Cartao.padrao];
    final faturas = [
      for (final c in cartoes)
        if (!faturaJaLancada(c, cartoes, contas)) (cartao: c, valor: ref.watch(faturaDoCartaoProvider((cartaoId: c.id, mesVenc: mes)))),
    ];
    final total = totalContas + faturas.fold(0.0, (s, f) => s + f.valor);
    final pendentes = [for (final c in contas) if (c['pago'] != true) c];

    return ListView(
      padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 12, NBSpacing.margemTela, 120),
      children: [
        if (pendentes.isNotEmpty && mes == mesDoDia(DateTime.now()))
          BotaoGrande('Pagar uma conta por vez', 'O Geronimo mostra a mais urgente primeiro', icone: 'etiqueta', onTap: () => abrirTela(context, const ContaPorVez())),
        ResumoAPagar(mes: mes, total: total, pago: pagoContas, saldo: ref.watch(saldoGeralProvider).valueOrNull ?? 0),
        for (final f in faturas)
          if (f.valor > 0) ...[
            const SizedBox(height: NBSpacing.m),
            CartaoFaturaDoMes(
              cartao: f.cartao,
              mes: mes,
              valor: f.valor,
              onVer: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CartoesScreen(cartaoId: f.cartao.id))),
              onPagar: () => ContasAcoes.pagarFatura(context, ref, mes, f.cartao, f.valor),
            ),
          ],
        if (boletos.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Não consegui carregar os boletos agora; mostrando só as contas mensais.', style: NBText.legenda),
          ),
        const SizedBox(height: NBSpacing.l),
        if (contas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: UnicornVazio(
              type: UnicornType.geronimo,
              titulo: 'Nenhuma conta neste mês',
              texto: 'Cadastre as contas para receber lembretes antes de vencer.',
            ),
          )
        else
          for (final c in contas)
            c['origem'] == 'fixo'
                ? FixosCard(
                    fixo: c,
                    selecionado: false,
                    modoSelecao: false,
                    onTogglePago: (v) => v == true
                        ? abrirPagamentoConta(context, ref, c)
                        : ContasAcoes.pagarFixo(ref, c['id'] as String, false),
                    onTap: () => c['pago'] == true ? null : abrirPagamentoConta(context, ref, c),
                    onLongPress: () => ContasAcoes.abrir(context, ref, FormFixoSheet(fixoParaEditar: c)),
                    onEditar: () => ContasAcoes.abrir(context, ref, FormFixoSheet(fixoParaEditar: c)),
                    onExcluir: () => ContasAcoes.excluir(context, ref, c),
                    onPagarParte: () => pagarParteDialogo(context, c),
                  )
                : ContasCard(
                    conta: c,
                    onTogglePago: (v) => v ? abrirPagamentoConta(context, ref, c) : ContasAcoes.pagarBoleto(ref, c, false),
                    onExcluir: () => ContasAcoes.excluir(context, ref, c),
                  ),
        const SizedBox(height: NBSpacing.m),
        Row(children: [
          Expanded(child: BotaoSecundario(rotulo: '+ Nova conta', onPressed: () => ContasAcoes.novaConta(context, ref))),
          const SizedBox(width: NBSpacing.s),
          Expanded(
            child: BotaoSecundario(
              rotulo: 'Ler comprovante',
              onPressed: pendentes.isEmpty
                  ? () => avisar('Nenhuma conta pendente neste mês.')
                  : () => lerComprovante(context, ref, pendentes),
            ),
          ),
        ]),
      ],
    );
  }
}

/// Contas como aba própria da barra (o mês troca nas setas ou no título).
class ContasScreen extends ConsumerWidget {
  const ContasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void mudar(int n) => ref.read(mesAtualProvider.notifier).state = somarMeses(ref.read(mesAtualProvider), n);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Mês anterior', onPressed: () => mudar(-1), icon: const Icon(Icons.chevron_left_rounded)),
        title: const TituloMes(),
        centerTitle: true,
        actions: [IconButton(tooltip: 'Próximo mês', onPressed: () => mudar(1), icon: const Icon(Icons.chevron_right_rounded))],
      ),
      body: const SafeArea(bottom: false, child: ContasTab()),
    );
  }
}
