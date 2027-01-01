import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/guia_provider.dart' show PassoGuia, guiaProvider, horaDita;
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'afazeres_tela.dart';
import 'anotar_tela.dart';
import 'convites_afazeres.dart';
import 'de_antes_tela.dart';
import 'pecas_afazeres.dart';

(String, String) falaDaLista(Afazeres a, DateTime hoje) => (
      a.doDia(hoje).isNotEmpty ? 'Comece pelo primeiro. O resto espera.' : a.feitosEm(hoje).isNotEmpty ? 'Por hoje é só. O resto do dia é seu.' : 'Hoje está livre.',
      'Toque no círculo para dar baixa. Toque no nome para adiar, mudar ou apagar. O que você faz desce para “Feito hoje” e fica guardado no calendário.',
    );

/// Tudo à vista: o de hoje primeiro, depois os próximos dias.
class ListaAba extends ConsumerWidget {
  const ListaAba(this.a, this.hoje, {super.key, required this.fala});
  final Afazeres a;
  final DateTime hoje;
  final String fala;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noGuia = [if (ref.watch(afazeresNoGuiaProvider)) for (final p in ref.watch(guiaProvider)?.passos ?? const <PassoGuia>[]) if (p.afazer.isNotEmpty) '${p.titulo}, ${horaDita(p.inicio)}'];
    final l = a.doDia(hoje), primeiro = [for (final x in l) if (x.importante) x], depois = [for (final x in l) if (!x.importante) x], amanha = somaDias(hoje, 1);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const AnotarRapido(),
      FalaPequena(UnicornType.happy, fala),
      if (noGuia.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('No seu guia: ${noGuia.join('; ')}.', style: apoio)),
      GrupoAfazeres('De antes', a.deAntes(hoje), fim: BotaoLargo('Decidir uma por vez', onTap: () => abrirColorida(context, const DeAntesTela()))),
      GrupoAfazeres('Primeiro isto', primeiro),
      GrupoAfazeres(primeiro.isEmpty ? 'Para hoje' : 'Depois, se der', depois),
      GrupoAfazeres('Feito hoje', a.feitosEm(hoje)),
      const ConvitesAfazeres(),
      FaixaSequencia(a, hoje),
      GrupoAfazeres('Amanhã', a.doDia(amanha)),
      for (final d in a.diasAdiante(hoje)) GrupoAfazeres(nomeDoDia(d, hoje), a.doDia(d)),
      GrupoAfazeres('Sem data', a.doDia(null)),
    ]);
  }
}

/// Um campo e um botão: entra no dia de hoje.
class AnotarRapido extends ConsumerStatefulWidget {
  const AnotarRapido({super.key});

  @override
  ConsumerState<AnotarRapido> createState() => _AnotarRapidoState();
}

class _AnotarRapidoState extends ConsumerState<AnotarRapido> {
  final _texto = TextEditingController(), _foco = FocusNode();

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _anotar() {
    final l = umPorLinha(_texto.text);
    if (l.isEmpty) return;
    _texto.clear();
    ref.anotarAfazeres([l.join(' ')], dia: ref.read(hojeProvider));
    _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    const pergunta = 'O que precisa ser feito hoje?';
    final campo = Semantics(
      label: pergunta,
      child: TextField(controller: _texto, focusNode: _foco, maxLength: 80, textCapitalization: TextCapitalization.sentences, textInputAction: TextInputAction.done, onEditingComplete: _anotar, style: NBText.corpo.copyWith(fontSize: 17), decoration: const InputDecoration(hintText: 'Escreva aqui', counterText: '')),
    );
    final botao = ListenableBuilder(
      listenable: _texto,
      builder: (c, _) => FilledButton(
        onPressed: _texto.text.trim().isEmpty ? null : _anotar,
        style: FilledButton.styleFrom(backgroundColor: Paleta.de(context).forte, disabledBackgroundColor: Paleta.de(context).parado, padding: const EdgeInsets.symmetric(horizontal: 18), shape: const StadiumBorder()),
        child: const Text('Anotar'),
      ),
    );
    return CartaoCuidar(filhos: [
      Text(pergunta, style: grande),
      const SizedBox(height: 8),
      if (letraGrande(context)) ...[campo, const SizedBox(height: 8), botao] else Row(children: [Expanded(child: campo), const SizedBox(width: 8), botao]),
      BotaoLargo('Inserir vários, ou chamar alguém', onTap: () {
        final t = _texto.text;
        _texto.clear();
        abrirColorida(context, AnotarAfazeres(inicial: t));
      }),
    ]);
  }
}

/// A sequência e a semana, em uma linha; o toque abre o calendário.
class FaixaSequencia extends ConsumerWidget {
  const FaixaSequencia(this.a, this.hoje, {super.key});
  final Afazeres a;
  final DateTime hoje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Paleta.de(context), domingo = somaDias(hoje, -diaDaSemana(hoje)), feitos = a.dias.toSet(), n = a.sequencia;
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: Material(
        color: c.funda,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => ref.read(abaCalendarioProvider.notifier).state = true,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Column(children: [
                Text('$n', style: NBText.saldo.copyWith(fontSize: 30, color: Colors.white)),
                Text(n == 1 ? 'dia' : 'dias', style: apoio.copyWith(color: Colors.white)),
              ]),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(feitos.contains(hoje) ? 'Hoje já entrou na sequência' : 'Hoje ainda pode entrar', style: forte.copyWith(color: Colors.white)),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: Row(children: [
                      for (final (i, letra) in 'DSTQQSS'.split('').indexed)
                        Expanded(child: _Bolinha(letra, on: feitos.contains(somaDias(domingo, i)), hoje: somaDias(domingo, i) == hoje)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Bolinha extends StatelessWidget {
  const _Bolinha(this.letra, {required this.on, required this.hoje});
  final String letra;
  final bool on, hoje;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1,
        child: Container(
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? Colors.white : Colors.white12, border: hoje ? Border.all(color: NBColors.ambar, width: 2.5) : null),
          child: FittedBox(child: Padding(padding: const EdgeInsets.all(4), child: on ? Icone('ok', tamanho: 16, cor: Paleta.de(context).funda) : Text(letra, style: apoio.copyWith(color: Colors.white)))),
        ),
      );
}
