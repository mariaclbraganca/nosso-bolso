import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/jejum_avisos.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/services/jejum_notification_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/pecas.dart';

/// Deixa os avisos do celular iguais ao estado do jejum. Fica ligado no app
/// inteiro, para valer mesmo sem abrir o módulo.
final avisosJejumProvider = Provider<void>((ref) {
  final j = ref.watch(meuJejumProvider);
  if (j == null) return;
  final agora = DateTime.now(), m = j.em(agora), a = j.fechado ? null : j.ativo;
  final usa = j.registros.isNotEmpty && !j.fechado;
  JejumNotificationService.sincronizar(
    inicio: a?.inicio,
    meta: a?.meta,
    avisos: avisosDoJejum(
      agora: agora,
      avisarFim: j.aviso('fim'),
      avisarComeco: usa && j.aviso('comeco') && !j.descansoHoje(m.inicio),
      avisarAgua: j.aviso('agua'),
      aguaHoje: j.agua(agora),
      metaAgua: j.metaAgua,
      fimDoJejum: a == null ? null : m.fim,
      proximoInicio: m.emJejum || m.parado ? null : m.inicio,
    ),
  );
});

Future<void> abrirAvisos(BuildContext context) => abrirFolha(context, 'Avisos', (c, _) => [
      const AvisosJejum(),
      BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
    ]);

/// Chaves dos avisos; muda na hora.
class AvisosJejum extends ConsumerWidget {
  const AvisosJejum({super.key, this.so});
  final String? so;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = ref.watch(meuJejumProvider);
    if (j == null) return const SizedBox.shrink();
    const nomes = {'fim': 'Quando o jejum terminar', 'comeco': 'Perto da hora de começar', 'agua': 'Lembrar de beber água'};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final e in nomes.entries)
        if (so == null || so == e.key)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.value, style: NBText.rotulo.copyWith(fontSize: 16)),
            value: j.aviso(e.key),
            onChanged: (v) => ref.read(cuidarProvider.notifier).guardarSecao('jejum', {
              'avisos': {for (final k in nomes.keys) k: k == e.key ? v : j.aviso(k)},
            }),
          ),
      Text('Nenhum aviso entre 21h e 8h.', style: NBText.legenda.copyWith(fontSize: 14)),
    ]);
  }
}
