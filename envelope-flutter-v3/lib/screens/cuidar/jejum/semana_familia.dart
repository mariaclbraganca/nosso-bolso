import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';

/// Cinco dias cuidados na semana. Da família só aparece que há alguém junto,
/// nunca quem está em jejum nem quanto tempo fez.
class SemanaEmFamilia extends ConsumerWidget {
  const SemanaEmFamilia(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = j.dias(DateTime.now()).where((d) => d.cuidado).length;
    final f = ref.watch(forcasProvider).valueOrNull ?? const {};
    final nomes = ((f['de'] as List?) ?? const []).cast<String>(), mandei = f['mandei'] == true;
    return CartaoCuidar(titulo: 'Semana em família', filhos: [
      Text('Cinco dias cuidados por pessoa. Descanso também conta.', style: NBText.corpo),
      const SizedBox(height: 10),
      Semantics(
        label: '${n > 5 ? 5 : n} de 5 dias',
        excludeSemantics: true,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 1; i <= 5; i++)
            CircleAvatar(
              radius: 22,
              backgroundColor: i <= n ? NBColors.verde : NBColors.afundado,
              child: i <= n
                  ? const Icone('ok', cor: Colors.white)
                  : Text('$i', style: NBText.rotulo.copyWith(fontSize: 16, color: NBColors.tintaSuave)),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      if (ref.watch(familiaEmJejumProvider).valueOrNull == true)
        Text('Alguém da família também está em jejum agora.', style: NBText.legenda.copyWith(fontSize: 14)),
      if (nomes.isNotEmpty)
        Text('${nomes.join(' e ')} ${nomes.length > 1 ? 'mandaram' : 'mandou'} uma força para você!',
            style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
      if (mandei)
        Text('Força enviada.', style: NBText.corpo.copyWith(fontWeight: FontWeight.w700))
      else
        BotaoLargo('Mandar uma força', onTap: () async {
          if (await tentar(ref.read(cuidarApiProvider).mandarForca)) ref.invalidate(forcasProvider);
        }),
    ]);
  }
}
