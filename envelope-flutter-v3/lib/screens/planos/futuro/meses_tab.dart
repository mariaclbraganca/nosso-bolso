import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/falas_futuro.dart';
import '../../../core/futuro/futuro_base.dart';
import '../../../core/providers/futuro_provider.dart';
import '../../../core/providers/sincronia_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/time_fala.dart';
import 'folha_mes.dart';
import 'pecas.dart';

/// Próximos meses: quanto sobra ou falta em cada um, no orçado ou no ritmo
/// dos últimos 3 meses.
class MesesTab extends ConsumerWidget {
  const MesesTab({super.key, required this.base});
  final FuturoBase base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cenario = ref.watch(cenarioFuturoProvider), b = base;
    final meses = [for (var k = 0; k < mesesNaTela; k++) b.resultado(k, cenario)];
    return PaginaFuturo(onAtualizar: () async => relerDados(ref.invalidate), filhos: [
      TimeFala(key: const PageStorageKey('fala-meses'), falas: falasDosMeses(b, cenario)),
      _Resumo(base: b, meses: meses),
      _Cenarios(base: b, valor: cenario, onChanged: (c) => ref.read(cenarioFuturoProvider.notifier).state = c),
      CartaoLista(
        titulo: 'Próximos meses',
        explicacao: 'Renda certa menos contas, parcelas e categorias. Toque no mês para ver a conta.',
        linhas: [
          for (final (k, v) in meses.indexed)
            LinhaFuturoItem(
              nome: b.nomeInicio(k),
              valor: brl(v),
              cor: corDoValor(v),
              detalhe: switch (b.alivio(k)) {
                > 0.004 => 'Alivia ${brl(b.alivio(k))} em parcelas',
                < -0.004 => 'Pesa mais ${brl(-b.alivio(k))} em parcelas',
                _ => null,
              },
              onTap: () => abrirSheet(context, FolhaMes(base: b, k: k, cenario: cenario)),
            ),
        ],
      ),
    ]);
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({required this.base, required this.meses});
  final FuturoBase base;
  final List<double> meses;

  @override
  Widget build(BuildContext context) {
    // "A partir de" só vale se dali em diante nenhum mês da tela faltar.
    final ultimaFalta = meses.lastIndexWhere((v) => v < -0.004);
    final fecha = ultimaFalta < meses.length - 1, k = fecha ? ultimaFalta + 1 : meses.length - 1;
    final cor = fecha ? NBColors.verdeProfundo : NBColors.estouro;
    return CartaoNB(
      cor: fecha ? NBColors.verdeClaro : NBColors.estouroClaro,
      borda: fecha ? NBColors.verdeClaro : NBColors.estouroClaro,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(fecha ? 'O mês fecha a partir de ${base.nome(k)}' : 'Quanto falta por mês em ${base.nome(k)}',
            style: NBText.corpo.copyWith(color: cor)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(brl(meses[k].abs()), style: NBText.tituloTela.copyWith(color: cor))),
      ]),
    );
  }
}

class _Cenarios extends StatelessWidget {
  const _Cenarios({required this.base, required this.valor, required this.onChanged});
  final FuturoBase base;
  final CenarioFuturo valor;
  final ValueChanged<CenarioFuturo> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget opcao(CenarioFuturo c, String texto) => Expanded(
          child: Semantics(
            button: true,
            selected: c == valor,
            child: Material(
              color: c == valor ? NBColors.cartao : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => onChanged(c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(texto, textAlign: TextAlign.center, style: NBText.legenda.copyWith(color: NBColors.tinta)),
                    Text(brl(base.gastoCategorias(c)), style: NBText.rotulo),
                  ]),
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: NBColors.afundado, borderRadius: BorderRadius.circular(NBRadius.campo)),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          opcao(CenarioFuturo.orcado, 'Se cumprir o orçado'),
          opcao(CenarioFuturo.media, 'Como nos últimos 3 meses'),
        ]),
      ),
    );
  }
}
