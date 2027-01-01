import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'afazeres_tela.dart';
import 'opcoes_tela.dart';
import 'pecas_afazeres.dart';

/// O que passou do dia, um por vez, sem cobrança.
class DeAntesTela extends ConsumerWidget {
  const DeAntesTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(hojeProvider), a = ref.watch(afazeresProvider).valueOrNull, l = a?.deAntes(hoje) ?? const <Afazer>[];
    const titulo = 'O que ficou de antes';
    if (a == null || l.isEmpty) {
      return TelaSimples(titulo, filhos: [
        const GuiaFala(UnicornType.happy, 'Pronto, está tudo decidido. Agora é só o dia de hoje.', mais: 'Você pode começar pelo primeiro de hoje.'),
        BotaoLargo('Ver a minha lista', tipo: TipoBotao.principal, onTap: () {
          Navigator.pop(context);
          abrirAfazeres(context);
        }),
      ]);
    }
    final x = l.first, com = a.comQuem(x);
    return TelaSimples(titulo, filhos: [
      if (l.length > 1) Text('Este e mais ${l.length - 1}', style: apoio),
      const GuiaFala(UnicornType.happy, 'Tudo bem não ter dado. O que fazemos com este?', mais: 'Nenhuma resposta é errada. Mostro um por vez, e você decide se ele volta para hoje, muda de dia ou sai da lista.'),
      CartaoCuidar(filhos: [Text(x.texto, style: grande), if (com.isNotEmpty) Text(com, style: apoio)]),
      Resposta('Fazer hoje', onTap: () => ref.levarPara(x, hoje)),
      Resposta('Fica para outro dia', onTap: () async {
        final r = await abrirColorida<EscolhaDia>(context, AdiarTela(x));
        if (r != null && context.mounted) ref.levarPara(x, r.dia);
      }),
      Resposta('Já tinha feito', onTap: () => ref.darBaixa(x, em: x.dia)),
      if (x.de == a.eu) Resposta('Deixei pra lá', onTap: () => ref.deixarPraLa(x)) else Resposta('Não vou poder participar', onTap: () => ref.responderConvite(x, false)),
      LinkCuidar('Decidir depois', onTap: () => Navigator.pop(context)),
    ]);
  }
}
