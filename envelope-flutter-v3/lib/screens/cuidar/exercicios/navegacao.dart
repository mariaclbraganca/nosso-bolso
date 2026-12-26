import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../core/cuidar/exercicio/andamento.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';

enum TelaTreino { hoje, semana, trilhas, mim, entrada, pergunta, entendi, descobre, teste, mapa, comeco, treino, aulas, video, ultrax, evolucao, retrato }

final telaTreinoProvider = StateProvider<TelaTreino>((_) => TelaTreino.hoje);

/// O que a aba Hoje mostra: conforme o dia, perguntar de novo ou a proposta.
enum MomentoHoje { auto, perguntar, propor }

final momentoHojeProvider = StateProvider<MomentoHoje>((_) => MomentoHoje.auto);

/// Prática que a pessoa trocou ou encurtou; null = a sugestão do app.
final sugestaoProvider = StateProvider<Sugestao?>((_) => null);

final andamentoProvider = StateProvider<Andamento?>((_) => null);

/// Passo novo que a pessoa acabou de aceitar.
final passoNovoProvider = StateProvider<String?>((_) => null);

/// Pergunta aberta na entrevista; [so] = veio do "Mudar" em Sobre mim.
final perguntaTreinoProvider = StateProvider<({int n, bool so})>((_) => (n: 0, so: false));

/// Aula do Ultrax aberta e a tela para onde voltar.
final aulaUltraxProvider = StateProvider<({String mov, TelaTreino volta})?>((_) => null);

/// 0 = treino, 1 = corpo, 2 = como me sinto.
final abaEvolucaoProvider = StateProvider<int>((_) => 0);

final rascunhoRetratoProvider = StateProvider<Retrato?>((_) => null);

/// A descoberta do corpo em andamento.
class Descoberta {
  const Descoberta({this.n = 0, this.parou = false, this.niveis = const {}, this.vezes = 8, this.dores = const []});
  final int n, vezes;
  final bool parou;
  final Map<String, int> niveis;
  final List<String> dores;
  Descoberta com({int? n, bool? parou, Map<String, int>? niveis, int? vezes, List<String>? dores}) =>
      Descoberta(n: n ?? this.n, parou: parou ?? this.parou, niveis: niveis ?? this.niveis, vezes: vezes ?? this.vezes, dores: dores ?? this.dores);
}

final descobertaProvider = StateProvider<Descoberta>((_) => const Descoberta());

/// As mudanças que uma resposta causou, para falar delas na hora.
typedef Mudancas = List<Mudanca>;

extension IrTreino on WidgetRef {
  void irTreino(TelaTreino t) => read(telaTreinoProvider.notifier).state = t;

  /// Volta para Hoje, no estado do dia.
  void irHoje([MomentoHoje m = MomentoHoje.auto]) {
    read(momentoHojeProvider.notifier).state = m;
    irTreino(TelaTreino.hoje);
  }
}

class TituloTreino extends StatelessWidget {
  const TituloTreino(this.texto, {super.key, this.onVoltar, this.meio = false});
  final String texto;
  final VoidCallback? onVoltar;
  final bool meio;

  @override
  Widget build(BuildContext context) {
    final t = Semantics(
      header: true,
      child: Text(texto, textAlign: meio ? TextAlign.center : null, style: NBText.tituloTela.copyWith(fontSize: 24, height: 1.2)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: onVoltar == null
          ? t
          : Row(children: [BotaoRedondo('volta', dica: 'Voltar', onTap: onVoltar), const SizedBox(width: 10), Expanded(child: t)]),
    );
  }
}

/// Barra de baixo: Hoje, Semana, Trilhas e Sobre mim.
class BarraTreino extends ConsumerWidget {
  const BarraTreino({super.key});
  static const _itens = [
    (TelaTreino.hoje, 'Hoje', 'dia'),
    (TelaTreino.semana, 'Semana', 'folha'),
    (TelaTreino.trilhas, 'Trilhas', 'sobe'),
    (TelaTreino.mim, 'Sobre mim', 'eu'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(telaTreinoProvider);
    final ativa = switch (t) { TelaTreino.evolucao => TelaTreino.semana, TelaTreino.aulas => TelaTreino.trilhas, _ => t };
    return Material(
      color: NBColors.cartao,
      child: SafeArea(
        top: false,
        child: Row(children: [
          for (final (tela, nome, icone) in _itens)
            Expanded(
              child: Semantics(
                button: true,
                selected: ativa == tela,
                child: InkWell(
                  onTap: () => tela == TelaTreino.hoje ? ref.irHoje() : ref.irTreino(tela),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 70),
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: ativa == tela ? NBColors.verde : NBColors.linha, width: ativa == tela ? 3 : 1))),
                    child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icone(icone, cor: ativa == tela ? NBColors.verde : NBColors.tintaSuave),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(nome, style: NBText.rotulo.copyWith(fontSize: 13, color: ativa == tela ? NBColors.verde : NBColors.tintaSuave)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
