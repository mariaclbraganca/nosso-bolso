import 'package:flutter/material.dart';
import '../../../core/futuro/futuro_base.dart';
import '../../../core/futuro/falas_futuro.dart' show juntarNomes;
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart';
import 'pecas.dart';

/// A conta de um mês, item por item.
class FolhaMes extends StatelessWidget {
  const FolhaMes({super.key, required this.base, required this.k, required this.cenario});
  final FuturoBase base;
  final int k;
  final CenarioFuturo cenario;

  @override
  Widget build(BuildContext context) {
    final b = base, total = b.resultado(k, cenario);
    final orcado = cenario == CenarioFuturo.orcado;
    final categorias = orcado
        ? <LinhaFuturo>[
            for (final c in [...b.categorias]..sort((a, z) => z.valor.compareTo(a.valor))) (nome: c.nome, valor: c.valor, detalhe: null),
            if (k == 0 && b.soNoPrimeiro > 0.004) (nome: 'Só neste mês', valor: b.soNoPrimeiro, detalhe: 'Categorias temporárias e estimativas sem orçado'),
          ]
        : <LinhaFuturo>[(nome: 'Média de ${b.periodoDaMedia}', valor: b.media3Meses, detalhe: null)];
    return CascaSheet(
      filhos: [
        TituloValor(b.nomeInicio(k), brl(total), estiloValor: NBText.valorCartao.copyWith(color: corDoValor(total))),
        _Grupo('Renda certa', b.receitas(k)),
        _Grupo('Contas', b.contas(k)),
        _Grupo('Parcelas e assinaturas', b.itensDoCartao(k)),
        _Grupo('Categorias', categorias, explicacao: orcado ? 'Pelo ${b.origemDoOrcado}.' : null),
        if (b.incertas.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: NBSpacing.l),
            child: Text(
              'Só ${b.incertas.length == 1 ? 'entra' : 'entram'} quando cair na conta: '
              '${juntarNomes([for (final r in b.incertas) '${r.nome} (${brl(r.valor)})'])}.',
              style: NBText.legenda,
            ),
          ),
        const SizedBox(height: NBSpacing.l),
      ],
      botao: BotaoSecundario(rotulo: 'Fechar', onPressed: () => Navigator.pop(context)),
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo(this.titulo, this.linhas, {this.explicacao});
  final String titulo;
  final List<LinhaFuturo> linhas;
  final String? explicacao;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: NBSpacing.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TituloValor(titulo, brl(somaLinhas(linhas))),
          if (explicacao != null) Text(explicacao!, style: NBText.legenda),
          for (final (i, l) in linhas.indexed) ...[
            if (i > 0) const Divider(),
            LinhaFuturoItem(nome: l.nome, detalhe: l.detalhe, valor: brl(l.valor)),
          ],
        ]),
      );
}
