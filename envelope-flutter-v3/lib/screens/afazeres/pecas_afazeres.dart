import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'cores.dart';
import 'opcoes_tela.dart';

/// Toda tela de Afazeres abre já com a cor da pessoa.
Future<T?> abrirColorida<T>(BuildContext context, Widget tela) => abrirTela<T>(context, ComMinhaCor(child: tela));

bool letraGrande(BuildContext c) => MediaQuery.textScalerOf(c).scale(10) > 13;

/// Escolhas lado a lado; uma embaixo da outra quando a letra é grande.
class LadoALado extends StatelessWidget {
  const LadoALado(this.filhos, {super.key});
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: letraGrande(context) || filhos.length > 4
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final f in filhos) Padding(padding: const EdgeInsets.only(bottom: 8), child: f)])
            : IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final (i, f) in filhos.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: f)],
                ]),
              ),
      );
}

/// Um afazer: o círculo dá baixa, o nome abre as opções.
class ItemAfazer extends ConsumerWidget {
  const ItemAfazer(this.x, {super.key});
  final Afazer x;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Paleta.de(context), com = ref.watch(afazeresProvider).valueOrNull?.comQuem(x) ?? '';
    void abre() => abrirColorida(context, OpcoesAfazer(x.chave));
    return Row(children: [
      if (x.situacao != Situacao.l)
        Semantics(
          button: true,
          label: '${x.feito ? 'Desmarcar' : 'Marcar como feito'}: ${x.texto}',
          excludeSemantics: true,
          onTap: () => ref.darBaixa(x),
          child: InkResponse(
            key: ValueKey('bola-${x.chave}'),
            radius: 26,
            onTap: () => ref.darBaixa(x),
            child: SizedBox.square(
              dimension: 50,
              child: Center(
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: x.feito ? c.forte : NBColors.cartao, border: Border.all(color: c.forte, width: 2.5)),
                  child: x.feito ? const Icone('ok', tamanho: 20, cor: Colors.white) : null,
                ),
              ),
            ),
          ),
        ),
      const SizedBox(width: 6),
      Expanded(
        child: InkWell(
          onTap: abre,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(x.texto, style: forte.copyWith(fontSize: 17, color: x.feito ? NBColors.tintaSuave : NBColors.tinta, decoration: x.feito ? TextDecoration.lineThrough : null)),
                if (com.isNotEmpty) Text(com, style: apoio),
              ]),
            ),
          ),
        ),
      ),
      BotaoRedondo('pontos', dica: 'Opções: ${x.texto}', onTap: abre, frente: NBColors.tintaSuave),
    ]);
  }
}

/// Um cartão com vários; não aparece quando não há nenhum.
class GrupoAfazeres extends StatelessWidget {
  const GrupoAfazeres(this.titulo, this.itens, {super.key, this.fim});
  final String? titulo;
  final List<Afazer> itens;
  final Widget? fim;

  @override
  Widget build(BuildContext context) => itens.isEmpty
      ? const SizedBox.shrink()
      : CartaoCuidar(titulo: titulo, filhos: [for (final x in itens) ItemAfazer(x, key: ValueKey(x.chave)), if (fim != null) fim!]);
}

/// Mascote pequeno e uma frase só, para a lista ficar à vista.
class FalaPequena extends StatelessWidget {
  const FalaPequena(this.quem, this.texto, {super.key});
  final UnicornType quem;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          ExcludeSemantics(child: UnicornWidget(type: quem, size: 54)),
          const SizedBox(width: 10),
          Expanded(child: Semantics(liveRegion: true, child: Text(texto, style: NBText.corpo))),
        ]),
      );
}

/// Seis dias a partir de depois de amanhã, e o calendário para mais longe.
class EscolherDia extends StatelessWidget {
  const EscolherDia({super.key, required this.hoje, required this.marcado, required this.onDia});
  final DateTime hoje;
  final DateTime? marcado;
  final ValueChanged<DateTime> onDia;

  @override
  Widget build(BuildContext context) {
    final dias = [for (var i = 2; i < 8; i++) somaDias(hoje, i)], longe = marcado != null && marcado!.isAfter(dias.last);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(
        builder: (c, m) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final d in dias) SizedBox(width: (m.maxWidth - 16) / 3, child: Opcao('${semanaCurta[diaDaSemana(d)].toLowerCase()}\n${d.day}', marcada: d == marcado, onTap: () => onDia(d))),
        ]),
      ),
      const SizedBox(height: 8),
      Opcao(longe ? nomeDoDia(marcado, hoje) : 'Mais para a frente', marcada: longe, onTap: () async {
        final d = await showDatePicker(context: context, initialDate: longe ? marcado : somaDias(hoje, 8), firstDate: hoje, lastDate: somaDias(hoje, 366));
        if (d != null) onDia(d);
      }),
      const SizedBox(height: 8),
    ]);
  }
}
