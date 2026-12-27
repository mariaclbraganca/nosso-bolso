import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/compras_gastos_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../compras/despensa_screen.dart';
import '../../compras_gastos/acaba_tela.dart';
import '../../economia/economia_tela.dart';

/// O mercado no Início: a lista, quando falta algo, e a economia, sempre.
class HomeListaMercado extends ConsumerWidget {
  const HomeListaMercado({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = ref.watch(casaProvider).valueOrNull ?? const Casa({}), falta = [for (final k in casa.paraComprar) casa.nome(k), for (final p in ref.watch(reporNaListaProvider)) p.nome];
    final hoje = DateTime.now(), nova = (ref.watch(reposicaoProvider).valueOrNull ?? const <Produto>[]).where((p) => p.perguntar(hoje)).firstOrNull;
    void abrir(Widget tela) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: CartaoNB(
        child: Column(children: [
          if (falta.isNotEmpty) ...[
            _Linha(Icons.shopping_basket_outlined, 'Lista do mercado', junta(falta.length > 4 ? [...falta.take(3), 'mais ${falta.length - 3}'] : falta), () => abrir(const DespensaScreen())),
            const Divider(),
          ],
          if (nova != null) ...[
            _Linha(Icons.hourglass_bottom_rounded, 'Quanto dura: ${nova.nome}?', 'Uma pergunta, para eu avisar antes de acabar', () => abrir(const AcabaTela())),
            const Divider(),
          ],
          _Linha(Icons.sell_outlined, 'Economia no mercado', 'O que vai acabar e se o preço está bom', () => abrir(const EconomiaTela())),
        ]),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.icone, this.titulo, this.texto, this.onTap);
  final IconData icone;
  final String titulo, texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [
          Icon(icone, color: NBColors.verde),
          const SizedBox(width: NBSpacing.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: NBText.rotulo),
              Text(texto, style: NBText.legenda),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: NBColors.verde),
        ]),
        ),
      );
}
