import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'dinheiro_lazer.dart';
import 'sonhos_tela.dart';

/// Lazer e sonhos: a Sweet mostra ideias, o dinheiro separado e os sonhos.
class CurtirTela extends StatelessWidget {
  const CurtirTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Lazer e sonhos', filhos: [
        const GuiaFala(UnicornType.sweet, 'A vida não é só conta e tarefa. O que você quer ver?',
            humor: UnicornMood.love,
            mais: 'Descansar e se divertir também cuidam da saúde. O primeiro botão dá ideias de graça. O segundo mostra o dinheiro separado para lazer. O terceiro guarda os sonhos da casa.'),
        BotaoGrande('Ter uma ideia para agora', 'Coisas de graça, do tamanho do seu tempo', icone: 'sol', onTap: () => abrirTela(context, const FiltroIdeia())),
        BotaoGrande('Ver o dinheiro para lazer', 'O que já foi separado para curtir', icone: 'cofre', onTap: () => abrirTela(context, const DinheiroLazer())),
        BotaoGrande('Ver os sonhos da família', 'Pequenos e grandes', icone: 'estrela', onTap: () => abrirTela(context, const SonhosTela())),
      ]);
}

typedef _Filtro = ({int minutos, bool comAlguem, bool fora, int vez});
final _filtroProvider = StateProvider.autoDispose<_Filtro>((_) => (minutos: 15, comAlguem: false, fora: false, vez: 0));

class FiltroIdeia extends ConsumerWidget {
  const FiltroIdeia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(_filtroProvider);
    void muda(_Filtro n) => ref.read(_filtroProvider.notifier).state = n;
    return TelaSimples('Ter uma ideia para agora', filhos: [
      Text('Quanto tempo você tem?', style: forte),
      Fichas(const {'15': '15 minutos', '60': '1 hora', '180': 'A tarde toda'},
          marcadas: ['${f.minutos}'], onTap: (k) => muda((minutos: int.parse(k), comAlguem: f.comAlguem, fora: f.fora, vez: 0))),
      const SizedBox(height: 16),
      Text('Com quem?', style: forte),
      Fichas(const {'so': 'Só eu', 'com': 'Com alguém'}, marcadas: [f.comAlguem ? 'com' : 'so'], onTap: (k) => muda((minutos: f.minutos, comAlguem: k == 'com', fora: f.fora, vez: 0))),
      const SizedBox(height: 16),
      Text('Onde?', style: forte),
      Fichas(const {'casa': 'Em casa', 'fora': 'Fora de casa'}, marcadas: [f.fora ? 'fora' : 'casa'], onTap: (k) => muda((minutos: f.minutos, comAlguem: f.comAlguem, fora: k == 'fora', vez: 0))),
      const SizedBox(height: 12),
      BotaoLargo('Mostrar uma ideia', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const _IdeiaAgora())),
    ]);
  }
}

class _IdeiaAgora extends ConsumerWidget {
  const _IdeiaAgora();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(_filtroProvider), l = ideiasPara(minutos: f.minutos, comAlguem: f.comAlguem, fora: f.fora), i = l[f.vez % l.length];
    return TelaSimples('Uma ideia para agora', filhos: [
      const GuiaFala(UnicornType.sweet, 'Que tal esta? Não custa nada.', humor: UnicornMood.love),
      CartaoCuidar(filhos: [
        Text(i.nome, style: NBText.tituloTela.copyWith(fontSize: 25, height: 1.2)),
        const SizedBox(height: 4),
        Text(i.duracao, style: NBText.corpo),
        BotaoLargo('Quero fazer isto', tipo: TipoBotao.principal, onTap: () {
          ref.porNoDia((chave: 'ideia:${ideias.indexOf(i)}', de: 'Lazer', titulo: i.nome));
          avisar('Coloquei no seu dia. Aproveite, sem pressa.');
          Navigator.of(context).popUntil((r) => r.isFirst);
        }),
        if (l.length > 1)
          BotaoLargo('Mostrar outra ideia', onTap: () => ref.read(_filtroProvider.notifier).state = (minutos: f.minutos, comAlguem: f.comAlguem, fora: f.fora, vez: f.vez + 1)),
      ]),
      LinkCuidar('Mudar tempo, companhia ou lugar', onTap: () => Navigator.pop(context)),
    ]);
  }
}
