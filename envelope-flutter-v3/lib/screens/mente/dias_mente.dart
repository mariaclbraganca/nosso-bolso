import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'mente_screen.dart';
import 'sente.dart';
import 'sono.dart';

String _nomeDoDia(DateTime d) {
  final t = DateFormat('EEEE', 'pt_BR').format(d);
  return '${t[0].toUpperCase()}${t.substring(1)}';
}

String _dormiu(bool? d) => d == null ? '' : d ? 'Dormi bem' : 'Dormi pouco';

/// O que a pessoa marcou na semana. Sem nota, sem dia certo ou errado.
class DiasMenteTela extends ConsumerWidget {
  const DiasMenteTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(menteProvider), semana = m.semana, hoje = m.dia(m.hoje), pista = pistaDoSono(semana);
    final nada = semana.every((d) => d.vazio);
    return TelaSimples('Como foram meus dias', filhos: [
      nada
          ? const FalaRabbit('Não tem nada guardado. Quando você disser como está, aparece aqui.')
          : const FalaRabbit('Isto é o que você marcou nesta semana. Não tem nota.', mais: 'A lista mostra só o que você marcou. Não tem nota nem dia certo ou errado. Pode servir para lembrar das coisas em uma consulta.'),
      if (hoje.dormiu == null)
        CartaoCuidar(titulo: 'Como você dormiu esta noite?', filhos: [
          Fichas(const {'bem': 'Dormi bem', 'pouco': 'Dormi pouco'}, marcadas: const [], onTap: (k) => ref.dizerComoDormi(k == 'bem')),
        ]),
      if (nada)
        BotaoLargo('Dizer como estou agora', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const SenteTela()))
      else ...[
        CartaoCuidar(filhos: [
          for (final (i, d) in semana.indexed) Linha(_nomeDoDia(d.data), traco: i > 0, texto: [d.sente?.nome ?? 'Sem resposta', if (d.dormiu != null) _dormiu(d.dormiu)].join(' · ')),
        ]),
        if (pista != null)
          CartaoCuidar(titulo: 'O que apareceu junto', cor: CorCuidar.aguaClara, filhos: [
            Text(pista, style: NBText.corpo),
            const Nota('Pode ser coincidência. É só uma pista, não um diagnóstico.'),
            BotaoLargo('Me preparar para dormir melhor', onTap: () => abrirTela(context, const SonoTela())),
          ]),
        BotaoLargo('Mostrar em uma consulta', onTap: () => abrirTela(context, MostrarGrande('Minha semana', [
              for (final d in semana)
                if (!d.vazio) ('${_nomeDoDia(d.data)}, dia ${d.data.day}', [if (d.sente != null) d.sente!.nome, if (d.dormiu != null) _dormiu(d.dormiu)].join('. ')),
              if (pista != null) ('O que apareceu junto', pista),
            ]))),
        LinkCuidar('Apagar esta semana', onTap: () {
          final desfazer = ref.apagarSemana();
          avisar('Semana apagada.', desfazer: desfazer);
        }),
      ],
      if (m.soGuardados.isNotEmpty) _Guardadas(m),
    ]);
  }
}

/// As preocupações que ficaram só guardadas.
class _Guardadas extends ConsumerWidget {
  const _Guardadas(this.m);
  final MinhaMente m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoCuidar(titulo: 'O que você deixou guardado comigo', filhos: [
        for (final (i, l) in m.soGuardados.indexed)
          Linha(l.texto,
              traco: i > 0,
              fim: TextButton(
                  onPressed: () {
                    final antes = m.lembretes;
                    ref.trocarLembretes([for (final x in antes) if (x.id != l.id) x]);
                    avisar('Apagado.', desfazer: () => ref.trocarLembretes(antes));
                  },
                  child: const Text('Apagar'))),
      ]);
}

/// Letra grande para a pessoa virar o celular e mostrar. Nada é enviado.
class MostrarGrande extends StatelessWidget {
  const MostrarGrande(this.titulo, this.partes, {super.key});
  final String titulo;
  final List<(String, String)> partes;

  @override
  Widget build(BuildContext context) => TelaSimples(titulo, fundo: NBColors.cartao, filhos: [
        for (final (t, x) in partes)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: apoio.copyWith(fontSize: 17)), Text(x, style: grande.copyWith(fontSize: 23))]),
          ),
        const Nota('Só aparece nesta tela. O aplicativo nunca envia sozinho.'),
        BotaoLargo('Fechar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(context)),
      ]);
}

/// Depois de muitos dias difíceis. Aparece uma vez, sem insistir.
const falaDiasSeguidos = 'Nos últimos dias, quase sempre você marcou que não estava bem. Fiquei pensando em você.';
