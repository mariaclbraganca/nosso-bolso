import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../core/services/alarme_reuniao.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../config/notificacoes_screen.dart' show pedirPermissoesSistema, permissoesSistemaProvider;
import '../sheets/comum.dart' show avisar;

final somReuniaoProvider = FutureProvider.autoDispose<SomReuniao>((_) => AlarmeReuniao.som());

/// A hora vale para a casa; o som, só para este celular.
class HorarioReuniao extends ConsumerWidget {
  const HorarioReuniao({super.key});

  Future<void> _hora(WidgetRef ref, int h) async {
    final mudou = ref.read(reuniaoProvider).valueOrNull?.mudou, n = ref.read(reuniaoProvider.notifier);
    if (await tentar(() => n.mudarHora(h))) await AlarmeReuniao.combinar(h, mudou);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({}), som = ref.watch(somReuniaoProvider).valueOrNull;
    final (notif, alarme) = ref.watch(permissoesSistemaProvider).valueOrNull ?? (null, null);
    return TelaSimples('Horário e som', filhos: [
      if (notif == false || alarme == false)
        CartaoCuidar(titulo: 'O alarme ainda não pode tocar', cor: NBColors.ambarClaro, filhos: [
          Text('Falta uma permissão deste celular. Toque no botão e escolha permitir.', style: NBText.corpo),
          BotaoLargo('Permitir o alarme', tipo: TipoBotao.principal, onTap: () async {
            await pedirPermissoesSistema(ref);
            await AlarmeReuniao.agendar();
          }),
        ]),
      CartaoCuidar(titulo: 'Todo domingo, às', filhos: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          BotaoRedondo('menos', dica: 'Uma hora mais cedo', cor: NBColors.afundado, onTap: !r.lida || r.hora <= 7 ? null : () => _hora(ref, r.hora - 1)),
          Flexible(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: FittedBox(fit: BoxFit.scaleDown, child: Text('${r.hora}h', style: NBText.tituloTela.copyWith(fontSize: 34))))),
          BotaoRedondo('mais', dica: 'Uma hora mais tarde', cor: NBColors.afundado, onTap: !r.lida || r.hora >= 21 ? null : () => _hora(ref, r.hora + 1)),
        ]),
        const SizedBox(height: 8),
        Text('O horário vale para a casa toda. Os outros celulares trocam quando o aplicativo for aberto neles.', style: apoio),
      ]),
      CartaoCuidar(titulo: 'Som neste celular', filhos: [
        for (final s in SomReuniao.values)
          Resposta(s.nome, texto: s.texto, marcada: som == s, onTap: () async {
            await AlarmeReuniao.trocarSom(s);
            ref.invalidate(somReuniaoProvider);
          }),
        LinkCuidar('Ouvir como fica', onTap: () {
          AlarmeReuniao.experimentar();
          avisar('Para parar, toque no aviso que apareceu.');
        }),
      ]),
    ]);
  }
}
