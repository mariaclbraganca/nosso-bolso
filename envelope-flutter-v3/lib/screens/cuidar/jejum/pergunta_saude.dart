import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/jejum_textos.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart' show UnicornMood;
import '../pecas/folha.dart';
import '../pecas/pecas.dart';
import 'navegacao.dart';

/// A pergunta de saúde, uma vez só. Vale para o jejum e para os exercícios.
/// Devolve true quando a pessoa respondeu.
Future<bool> perguntarSaude(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final antes = ref.read(estadoCuidarProvider).secao('entrevista')['saude'] as List?;
  final marcadas = <String>{...?antes?.cast<String>()};
  final r = await abrirFolha<List<String>>(context, 'Algum destes casos é o seu?', (c, mudar) {
    void tocar(String k) => mudar(() {
          final sozinha = k == 'nenhum' || k == 'pref';
          if (marcadas.remove(k)) return;
          sozinha ? marcadas.clear() : marcadas.removeAll(['nenhum', 'pref']);
          marcadas.add(k);
        });
    return [
      Text('Aqui é só sobre o corpo, não sobre as emoções. Se tiver dúvida sobre uma dor no peito, marque. Vale também para os Exercícios, e ninguém da família vê.', style: NBText.corpo.copyWith(color: NBColors.tintaSuave)),
      for (final e in {...casosDeSaude, 'nenhum': 'Nenhum', 'pref': 'Prefiro não dizer'}.entries)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Opcao(e.value, marcada: marcadas.contains(e.key), onTap: () => tocar(e.key)),
        ),
      BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: marcadas.isEmpty ? null : () => Navigator.pop(c, marcadas.toList())),
      BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
    ];
  });
  if (r == null) return false;
  // A mesma resposta não desfaz a liberação do médico.
  if (antes != null && r.toSet().containsAll(antes) && r.length == antes.length) return true;
  await ref.read(cuidarProvider.notifier).guardarSecao('entrevista', {'saude': r, 'medico_jejum': false, 'medico_treino': false});
  return true;
}

/// Quando a resposta de saúde pede uma conversa com o médico antes.
class JejumFechado extends ConsumerWidget {
  const JejumFechado({super.key});

  Future<void> _liberou(BuildContext context, WidgetRef ref) async {
    ref = ref.firme;
    final sim = await abrirFolha<bool>(context, 'O médico já liberou?', (c, _) => [
          Text('Siga as horas e os cuidados que ele passou. Se passar mal, encerre e coma.', style: NBText.corpo),
          BotaoLargo('Sim, já conversei e ele liberou', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Ainda não', onTap: () => Navigator.pop(c)),
        ]);
    if (sim == true) await ref.read(cuidarProvider.notifier).guardarSecao('entrevista', {'medico_jejum': true});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(padding: const EdgeInsets.all(16), children: [
        const TopoJejum('Jejum'),
        const FalaCuidar.raposa('Pelo que você me contou, o jejum precisa de uma conversa com o médico antes. Sua alimentação continua aqui.', humor: UnicornMood.idle),
        const SizedBox(height: 16),
        LinkCuidar('Rever minha resposta', onTap: () => perguntarSaude(context, ref)),
        LinkCuidar('Meu médico já liberou', onTap: () => _liberou(context, ref)),
      ]);
}
