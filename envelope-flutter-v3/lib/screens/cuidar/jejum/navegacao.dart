import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../shell/abas_modulos.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';

enum TelaJejum { hoje, jejum, aprender, meu, corpo, planos, agua, resumo }

final telaJejumProvider = StateProvider<TelaJejum>((_) => TelaJejum.jejum);

/// Jejum que está sendo encerrado, com os horários que a pessoa pode corrigir.
typedef Encerramento = ({DateTime inicio, DateTime fim, String como});
final encerramentoProvider = StateProvider<Encerramento?>((_) => null);

/// A frase da raposa depois de guardar um jejum.
final falaJejumProvider = StateProvider<String?>((_) => null);

/// Mostrar o que falta em vez do que passou.
final mostrarFaltaProvider = StateProvider<bool>((_) => false);

extension IrJejum on WidgetRef {
  void irJejum(TelaJejum t) => read(telaJejumProvider.notifier).state = t;
}

/// Topo das telas de dentro: voltar, título e um botão opcional.
class TopoJejum extends ConsumerWidget {
  const TopoJejum(this.titulo, {super.key, this.para, this.fim});
  final String titulo;

  /// Tela para onde o Voltar leva; null sai do Jejum.
  final TelaJejum? para;
  final Widget? fim;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          BotaoRedondo('volta', dica: 'Voltar', onTap: () => para == null ? ref.read(abaAlimentacaoProvider.notifier).state = 0 : ref.irJejum(para!)),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 24))),
          if (fim != null) fim!,
        ]),
      );
}

/// Barra de baixo do Jejum.
class BarraJejum extends ConsumerWidget {
  const BarraJejum({super.key});
  static const _itens = [
    (TelaJejum.hoje, 'Hoje', 'dia'),
    (TelaJejum.jejum, 'Jejum', 'prato'),
    (TelaJejum.aprender, 'Aprender', 'livro'),
    (TelaJejum.meu, 'Meu', 'eu'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(telaJejumProvider);
    final ativa = t.index <= TelaJejum.meu.index ? t : TelaJejum.jejum;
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
                  onTap: () => ref.irJejum(tela),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: ativa == tela ? NBColors.verde : NBColors.linha, width: ativa == tela ? 3 : 1))),
                    child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icone(icone, cor: ativa == tela ? NBColors.verde : NBColors.tintaSuave),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(nome, style: NBText.rotulo.copyWith(color: ativa == tela ? NBColors.verde : NBColors.tintaSuave)),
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

/// "Hoje", "Ontem" ou "Qui, 24".
String nomeDoDia(DateTime d, DateTime hoje) {
  final dias = DateTime.utc(hoje.year, hoje.month, hoje.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  return switch (dias) { 0 => 'Hoje', 1 => 'Ontem', _ => '${semanaCurta[diaDaSemana(d)]}, ${d.day}' };
}

/// Fala do momento, na ordem do que importa mais.
String falaEmJejum(MeuJejum j, bool chegou) =>
    chegou ? 'Você chegou onde queria. Hora de comer com calma.' : 'Jejum em andamento. Água à vontade, e o treino de hoje fica leve.';
