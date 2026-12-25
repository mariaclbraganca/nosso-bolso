import 'package:flutter/material.dart';
import '../../../core/futuro/custos.dart';
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/sugestoes_custo.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import 'pecas.dart';
import 'simulacao_acoes.dart';

/// A lista de custos: o que é pago uma vez, o que pesa todo mês e os atalhos
/// para incluir mais.
class CartaoCustos extends StatelessWidget {
  const CartaoCustos(this.a, {super.key});
  final AcoesSimulacao a;

  @override
  Widget build(BuildContext context) {
    final s = a.s, c = a.sim.conta(s), nomes = {for (final x in s.custos) x.nome};
    final soMensal = c.total <= 0 && c.mensalNovo > 0;
    bool usa(Set<PorCusto> p) => s.custos.any((x) => p.contains(x.por));
    final pessoas = usa(const {PorCusto.pessoa, PorCusto.pessoaDia});
    final dias = usa(const {PorCusto.dia, PorCusto.noite, PorCusto.pessoaDia});
    final uma = [for (final x in s.custos) if (!x.por.todoMes) x], mes = [for (final x in s.custos) if (x.por.todoMes) x];
    return CartaoNB(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TituloValor('Quanto vai custar', soMensal ? '${brl(c.mensalNovo)} por mês' : brl(c.total),
            estiloValor: NBText.valorCartao.copyWith(fontSize: soMensal ? 17 : 22)),
        if (s.pessoas > 1 && c.total > 0) Text('${brl(c.total / s.pessoas)} por pessoa', style: NBText.legenda),
        if (pessoas || dias) const SizedBox(height: NBSpacing.s),
        if (pessoas) _Passo('Pessoas', s.pessoas, (n) => a.passo(pessoas: n)),
        if (dias) _Passo('Dias', s.dias, (n) => a.passo(dias: n)),
        if (uma.isNotEmpty) ..._grupo('Uma vez', c.total, uma),
        if (mes.isNotEmpty) ..._grupo('Todo mês', c.mensalNovo, mes),
        const SizedBox(height: NBSpacing.l),
        Text(s.custos.isEmpty ? 'Comece pelos custos que você já imagina' : 'Incluir mais', style: NBText.rotulo.copyWith(fontSize: 14)),
        const SizedBox(height: NBSpacing.s),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final x in atalhoDe(s.tipo).custos)
            if (!nomes.contains(x.nome))
              ChipNB(rotulo: '${x.emoji} ${x.nome}', selecionado: false, onTap: () => a.incluirCusto(x)),
          ChipNB(rotulo: '+ Outro custo', selecionado: false, onTap: () => a.incluirCusto(null)),
        ]),
      ]),
    );
  }

  List<Widget> _grupo(String titulo, double total, List<CustoSimulado> custos) => [
        const SizedBox(height: NBSpacing.l),
        TituloValor(titulo, brl(total), menor: true),
        for (final (i, c) in custos.indexed) ...[if (i > 0) const Divider(), _linha(c)],
      ];

  Widget _linha(CustoSimulado c) {
    final s = a.s, v = valorDoCusto(s, c), inicio = a.sim.inicioDo(s, c);
    final detalhe = [
      if (v > 0) comoCalculou(s, c),
      if (!c.por.todoMes && inicio < a.sim.quando(s)) 'Paga em ${a.sim.base.nome(inicio)}',
      textoParcelas(s, c),
    ].where((t) => t.isNotEmpty).join('. ');
    return LinhaFuturoItem(
      nome: '${c.emoji} ${c.nome}',
      detalhe: detalhe,
      valor: brl(v),
      fim: v < 0.005 ? const SeloNB('Falta orçar', cor: NBColors.ambarTexto, fundo: NBColors.ambarClaro) : null,
      onTap: () => a.editarCusto(c),
    );
  }
}

class _Passo extends StatelessWidget {
  const _Passo(this.rotulo, this.valor, this.onPasso);
  final String rotulo;
  final int valor;
  final ValueChanged<int> onPasso;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(rotulo, style: NBText.corpo)),
        IconButton(
          tooltip: 'Menos ${rotulo.toLowerCase()}',
          onPressed: valor <= 1 ? null : () => onPasso(-1),
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(width: 32, child: Text('$valor', textAlign: TextAlign.center, style: NBText.secao)),
        IconButton(
          tooltip: 'Mais ${rotulo.toLowerCase()}',
          onPressed: () => onPasso(1),
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ]);
}
