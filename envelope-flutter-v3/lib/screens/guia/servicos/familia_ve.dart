import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/exercicios/folhas_treino.dart' show ligar;
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;

const estadosDaCasa = {
  'trabalho': ('Estou trabalhando', 'Chamem só se for importante', 'Trabalhando agora'),
  'descanso': ('Estou descansando', 'Ninguém precisa de resposta agora', 'Descansando agora'),
  'ajuda': ('Preciso de ajuda', 'A família recebe um recado', 'Precisa de ajuda. Ligue ou vá até lá'),
};

/// A pessoa escolhe o que a casa vê agora. Some sozinho em 12 horas.
class FamiliaVe extends ConsumerWidget {
  const FamiliaVe({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = ref.watch(recadosProvider), eu = casa.valueOrNull?.eu ?? '';
    Future<void> escolhe(String k) async {
      final novo = eu == k ? '' : k;
      final certo = await tentar(() async {
        await ref.mudarEstado(novo);
        if (novo == 'ajuda') await ref.mandarRecado('ajuda');
      });
      if (certo) avisar(novo.isEmpty ? 'Não aparece mais nada.' : novo == 'ajuda' ? 'Recado enviado. Se for urgente, ligue também.' : 'A família já vê.');
    }

    return TelaSimples('O que a família vê', filhos: [
      const GuiaFala(UnicornType.sweet, 'Você escolhe o que mostrar. Pode mudar quando quiser.', humor: UnicornMood.love, mais: 'Aparece só o que você tocar aqui. Humor e saúde continuam só seus. Depois de 12 horas, some sozinho.'),
      if (casa.isLoading && !casa.hasValue) const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
      for (final s in estadosDaCasa.entries) Resposta(s.value.$1, texto: s.value.$2, marcada: eu == s.key, onTap: () => escolhe(s.key)),
      if (eu == 'ajuda') BotaoLargo('Ligar 192, SAMU', tipo: TipoBotao.principal, onTap: () => ligar('192')),
      CartaoCuidar(titulo: 'No celular da família', filhos: [Text(eu.isEmpty ? 'Nada aparece agora.' : estadosDaCasa[eu]!.$3, style: NBText.corpo)]),
      const Nota('O recado chega na hora para quem está com o aplicativo aberto. Para os outros, aparece quando abrirem. Se for urgente, ligue.'),
    ]);
  }
}
