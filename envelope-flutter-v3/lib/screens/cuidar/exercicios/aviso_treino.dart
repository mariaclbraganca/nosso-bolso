import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/convite_dia.dart';
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/providers/vigia_guia_provider.dart' show guiaAvisaProvider;
import '../../../core/services/convite_treino_service.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';

/// Mantém o convite do celular igual ao que a pessoa escolheu.
final conviteTreinoProvider = Provider<void>((ref) {
  final m = ref.watch(meuTreinoProvider);
  if (m == null) return;
  final p = m.perfil, quando = p.primeira('quando'), quer = p.conversou && p.dados['aviso'] == true && !ref.watch(guiaAvisaProvider);
  ConviteTreinoService.sincronizar(
    quer ? proximosConvites(m.agora, quando: quando, cuidouHoje: m.deHoje.isNotEmpty || m.hojeNao) : const [],
    textoDoConvite(quando, p.alerta ? 3 : m.ad.dur),
  );
});

/// Um convite por dia, desligado até a pessoa querer.
class AvisoDiario extends ConsumerWidget {
  const AvisoDiario(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quando = m.perfil.primeira('quando'), h = horaDoConvite[quando];
    return CartaoCuidar(titulo: 'Convite do dia', filhos: [
      if (h == null)
        Text('Você disse que cada dia é um dia, então o app espera por você. Para receber um convite, escolha um momento em "${perguntaDe('quando').titulo}".', style: apoio)
      else
        Chave(
          'Me chamar uma vez por dia',
          '${perguntaDe('quando').nome(quando!)}, perto das ${h.$1}h${h.$2 == 0 ? '' : h.$2}. Se você ignorar três dias seguidos, ele para e espera.',
          ligada: m.perfil.dados['aviso'] == true,
          onMudou: (v) => ref.mudarTreino({'aviso': v}),
        ),
    ]);
  }
}
