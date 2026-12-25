import 'package:flutter/material.dart';
import '../../../core/futuro/custos.dart' show plural;
import '../../../core/futuro/falas_futuro.dart' show juntarNomes;
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../ui/theme/nb_theme.dart';
import 'pecas.dart';

/// Referência usada pelos bancos para o tamanho das parcelas.
const _limiteDaRenda = 0.3;

/// Como fica no mês: o que juntar, as parcelas e a sobra antes e depois.
class CartaoComoFica extends StatelessWidget {
  const CartaoComoFica({super.key, required this.sim, required this.s});
  final Simulador sim;
  final Simulacao s;

  @override
  Widget build(BuildContext context) {
    final b = sim.base, c = sim.conta(s), k = sim.quando(s), juntar = c.naHora > s.jaTem ? c.naHora - s.jaTem : 0.0;
    final guardar = sim.guardarPorMes(s), meses = guardar.ate < 1 ? 1 : guardar.ate, hoje = b.resultado(k, sim.cenario), depois = sim.depois(s, k);
    final peso = b.rendaCerta > 0 ? c.parcela / b.rendaCerta : 0.0, passa = peso > _limiteDaRenda;
    LinhaFuturoItem linha(String nome, double v, [String? detalhe, bool colorir = false]) =>
        LinhaFuturoItem(nome: nome, valor: brl(v), detalhe: detalhe, cor: colorir ? corDoValor(v) : null);
    return CartaoLista(
      titulo: 'Como fica no mês',
      linhas: [
        if (c.naHora > 0) ...[
          linha('Juntar até a data', juntar, c.parcela > 0 ? 'O que é pago à vista, mais as entradas' : 'Tirando o que já está guardado'),
          linha('Dá por mês', guardar.valor, 'Durante ${plural(meses, 'mês', 'meses')}, para pagar o que vence em ${b.nome(guardar.ate)}'),
        ],
        if (c.parcela > 0) linha('Parcelas', c.parcela),
        if (c.juros > 0.5) linha('Total de juros', c.juros),
        if (c.mensalNovo > 0) linha('Gastos novos todo mês', c.mensalNovo),
        if (c.contasQueSaem > 0) linha('Contas que deixam de existir', -c.contasQueSaem, juntarNomes(s.contasQueSaem)),
        if (s.mudancaRenda != 0) linha('Mudança na renda', s.mudancaRenda),
        linha('Sobra do mês hoje', hoje, 'Em ${b.nome(k)}, já sem as parcelas que terminam antes', true),
        linha('Com a simulação e as ações', depois, null, true),
      ],
      fim: [
        if (c.parcela > 0 && b.rendaCerta > 0)
          Text(
            'As parcelas levam ${(peso * 100).round()}% da renda certa. '
            '${passa ? 'Passa dos 30% usados como referência; o banco pode não aprovar.' : 'Fica dentro dos 30% usados como referência; quem decide é o banco.'}',
            style: NBText.legenda.copyWith(color: passa ? NBColors.estouro : null),
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          title: Text('Ver mês a mês', style: NBText.rotulo.copyWith(color: NBColors.verde)),
          children: [
            _tresColunas('', 'Hoje', 'Com a simulação'),
            for (var q = k - 3 < 0 ? 0 : k - 3; q < k + 9; q++) ...[
              const Divider(),
              _tresColunas(b.nomeInicio(q), brl(b.resultado(q, sim.cenario)), brl(sim.depois(s, q)), corDoValor(sim.depois(s, q))),
            ],
            const SizedBox(height: NBSpacing.s),
            Text('Sem contar o que é pago de uma vez.', style: NBText.legenda),
          ],
        ),
      ],
    );
  }

  Widget _tresColunas(String mes, String hoje, String depois, [Color? cor]) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(flex: 5, child: Text(mes, style: NBText.legenda.copyWith(color: NBColors.tinta))),
          Expanded(flex: 5, child: Text(hoje, textAlign: TextAlign.end, style: NBText.legenda)),
          Expanded(flex: 6, child: Text(depois, textAlign: TextAlign.end, style: NBText.rotulo.copyWith(color: cor))),
        ]),
      );
}
