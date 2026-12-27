import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/plano_alimentar/em_casa.dart';
import '../../../../core/cuidar/plano_alimentar/escolha.dart';
import '../../../../core/cuidar/plano_alimentar/montar.dart';
import '../../../../core/cuidar/plano_alimentar/textos.dart';
import '../../../../core/cuidar/plano_alimentar/trocas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../navegacao.dart';
import 'casa_plano.dart';

String porcoes(int n) => '$n ${n > 1 ? 'porções' : 'porção'}';

/// Verdura fica à vontade, menos para quem usa anticoagulante.
bool aVontade(MeuPlano m, GrupoTroca g) => g == GrupoTroca.verde && !m.p.usa('coag');
String medidaNoPlano(MeuPlano m, String k, int n) => !aVontade(m, trocas[k]!.grupo)
    ? medidaTroca(k, n, semGramas: m.p.semNumeros)
    : k == 'salada' ? 'pelo menos meio prato, pode repetir' : 'pelo menos 3 colheres de sopa, pode repetir';

/// Uma comida com a cor do grupo dela.
class ComidaDoPlano extends StatelessWidget {
  const ComidaDoPlano(this.comida, this.medida, {super.key, this.apoioGrupo, this.casa = EmCasa.naoSei, this.onTrocar});
  final String comida, medida;
  final String? apoioGrupo;
  final EmCasa casa;
  final VoidCallback? onTrocar;

  @override
  Widget build(BuildContext context) {
    final t = trocas[comida]!;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        button: onTrocar != null,
        child: Material(
          color: CorCuidar.neutro,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTrocar,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              decoration: BoxDecoration(border: Border(left: BorderSide(color: Color(t.grupo.cor), width: 6))),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.nome, style: forte.copyWith(fontSize: 17)),
                    Text(medida, style: NBText.corpo),
                    if (apoioGrupo != null) Text(apoioGrupo!, style: apoio.copyWith(color: Color(t.grupo.cor), fontWeight: FontWeight.w600)),
                    if (casa != EmCasa.naoSei)
                      Text(casa == EmCasa.tem ? 'Tem em casa' : 'Acabou. Está na lista do mercado',
                          style: apoio.copyWith(color: casa == EmCasa.tem ? NBColors.verdeProfundo : NBColors.ambarTexto, fontWeight: FontWeight.w600)),
                  ]),
                ),
                if (onTrocar != null) Text('Trocar', style: NBText.rotulo.copyWith(color: NBColors.verde, fontSize: 15)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma refeição inteira, com a opção "OU" pronta embaixo.
class RefeicaoDoPlano extends ConsumerWidget {
  const RefeicaoDoPlano(this.m, this.ref, this.linhas, {super.key});
  final MeuPlano m;
  final String ref;
  final List<LinhaPlano> linhas;

  @override
  Widget build(BuildContext context, WidgetRef r) {
    final ou = m.rascunho ? const <Parte>[] : opcaoOu(m.p, ref, linhas);
    return CartaoCuidar(titulo: refeicoesPlano[ref], filhos: [
      for (final x in linhas)
        _VoltaAqui(
          x.id,
          child: m.rascunho
              ? ComidaDoPlano(x.comida, 'quantidade: o profissional preenche')
              : ComidaDoPlano(x.comida, medidaNoPlano(m, x.comida, x.porcoes),
                  casa: emCasa(x.comida, m.m.casa.situacao),
                  apoioGrupo: aVontade(m, x.grupo) ? null : '${porcoes(x.porcoes)} de ${x.grupo.nome.toLowerCase()}',
                  onTrocar: () {
                    r.read(linhaPlanoProvider.notifier).state = x.id;
                    r.irComida(TelaComida.planoTroca);
                  }),
        ),
      if (ou.isNotEmpty)
        Destaque('OU, no lugar de tudo isso',
            cor: NBColors.ambarClaro,
            filho: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (k, n) in ou)
                Padding(padding: const EdgeInsets.only(top: 4), child: Text('${trocas[k]!.nome}: ${medidaNoPlano(m, k, n)}', style: NBText.corpo)),
            ])),
      ReceitasDoPlano(m, ref, linhas),
    ]);
  }
}

/// Depois de trocar, a tela volta para a comida que mudou, não para o topo.
class _VoltaAqui extends ConsumerStatefulWidget {
  const _VoltaAqui(this.id, {required this.child});
  final String id;
  final Widget child;

  @override
  ConsumerState<_VoltaAqui> createState() => _VoltaAquiState();
}

class _VoltaAquiState extends ConsumerState<_VoltaAqui> {
  @override
  void initState() {
    super.initState();
    if (ref.read(linhaPlanoProvider) != widget.id) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(linhaPlanoProvider.notifier).state = null;
      Scrollable.ensureVisible(context, alignment: .4);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Título e linhas de texto, só quando há o que dizer.
class CartaoRecados extends StatelessWidget {
  const CartaoRecados(this.titulo, this.recados, {super.key});
  final String titulo;
  final List<Recado> recados;

  @override
  Widget build(BuildContext context) => recados.isEmpty
      ? const SizedBox.shrink()
      : CartaoCuidar(titulo: titulo, filhos: [for (final (k, (t, x)) in recados.indexed) Linha(t, texto: x, traco: k > 0)]);
}
