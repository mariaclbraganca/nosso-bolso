import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'anotar_tela.dart';
import 'pecas_afazeres.dart';

/// Tudo o que dá para fazer com um afazer.
class OpcoesAfazer extends ConsumerWidget {
  const OpcoesAfazer(this.chave, {super.key});
  final String chave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(afazeresProvider).valueOrNull, x = a?.acha(chave), hoje = ref.watch(hojeProvider);
    if (a == null || x == null) return const TelaSimples('Afazer', filhos: [Nota('Este afazer saiu da lista.')]);
    final dono = x.de == a.eu, junto = x.quem.length > 1, com = a.comQuem(x);
    // Fecha antes: a comemoração, quando há, abre por cima da lista.
    void faz(VoidCallback acao) {
      Navigator.pop(context);
      acao();
    }

    return TelaSimples(x.texto, filhos: [
      Text([x.feito ? 'Feito: ${minuscula(nomeDoDia(x.em, hoje))}' : x.aberto ? nomeDoDia(x.dia, hoje) : 'Você deixou pra lá', if (com.isNotEmpty) com].join('. '), style: NBText.corpo),
      if (x.aberto) ...[
        BotaoLargo('Já fiz', tipo: TipoBotao.principal, onTap: () => faz(() => ref.darBaixa(x))),
        if (junto) const Nota('Fica feito para todos que participam.', meio: true),
        const SizedBox(height: 16),
        Resposta('Fica para outro dia', texto: 'Você escolhe quando, ou deixa sem data', onTap: () async {
          final r = await abrirColorida<EscolhaDia>(context, AdiarTela(x));
          if (r != null && context.mounted) faz(() => ref.levarPara(x, r.dia));
        }),
        if (dono)
          Resposta('Deixei pra lá', texto: junto ? 'Ninguém precisa mais fazer isto' : 'Não preciso mais fazer isto', onTap: () => faz(() => ref.deixarPraLa(x)))
        else
          Resposta('Não vou poder participar', texto: '${a.nome(x.de)} fica sabendo', onTap: () => faz(() => ref.responderConvite(x, false))),
      ] else ...[
        BotaoLargo(x.feito ? 'Ainda não fiz' : 'Trazer de volta para hoje', tipo: TipoBotao.principal, onTap: () => faz(() => ref.levarPara(x, hoje))),
        const SizedBox(height: 16),
      ],
      if (dono) ...[
        if (x.aberto) Resposta('Mudar', texto: 'O texto, o dia ou quem participa', onTap: () => abrirColorida(context, AnotarAfazeres(editar: x))),
        Resposta('Apagar', texto: 'Some da lista. Dá para desfazer na hora', onTap: () => faz(() => ref.apagarAfazer(x))),
      ],
    ]);
  }
}

typedef EscolhaDia = ({DateTime? dia});

class AdiarTela extends ConsumerWidget {
  const AdiarTela(this.x, {super.key});
  final Afazer x;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = ref.watch(hojeProvider);
    void fica(DateTime? d) => Navigator.pop<EscolhaDia>(context, (dia: d));
    return TelaSimples('Para quando?', filhos: [
      Text(x.texto, style: grande),
      const SizedBox(height: 12),
      Resposta('Amanhã', onTap: () => fica(somaDias(hoje, 1))),
      Resposta('Sem data', texto: 'Fica guardado, sem cobrar', onTap: () => fica(null)),
      const SizedBox(height: 8),
      Text('Ou escolha o dia', style: grande),
      const SizedBox(height: 8),
      EscolherDia(hoje: hoje, marcado: x.dia, onDia: fica),
    ]);
  }
}

class PraLaTela extends ConsumerWidget {
  const PraLaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(afazeresProvider).valueOrNull?.praLa ?? const <Afazer>[];
    return TelaSimples('O que deixei pra lá', filhos: [
      if (l.isEmpty) CartaoCuidar(filhos: [Text('Nada por aqui.', style: NBText.corpo)]) else GrupoAfazeres(null, l),
      const Nota('Decidir não fazer também é decidir. Toque em um deles se quiser trazer de volta.'),
    ]);
  }
}
