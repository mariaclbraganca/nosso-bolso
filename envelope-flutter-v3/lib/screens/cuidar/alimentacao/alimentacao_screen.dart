import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/pecas.dart';
import 'despensa_comida.dart';
import 'entradas_comida.dart';
import 'exame_conferir.dart';
import 'exame_detalhe.dart';
import 'exames_comida.dart';
import 'hoje_comida.dart';
import 'ideia_comida.dart';
import 'meu_comida.dart';
import 'navegacao.dart';
import 'perguntas_comida.dart';
import 'prato_comida.dart';
import 'receita_nova.dart';
import 'receitas_comida.dart';
import 'registrar_comida.dart';
import 'retrato_comida.dart';
import 'semana_comida.dart';

/// O módulo Alimentação inteiro: quatro abas, a câmera no meio e as telas de dentro.
class AlimentacaoScreen extends ConsumerWidget {
  const AlimentacaoScreen({super.key});

  /// Para onde o botão de voltar do celular leva.
  static TelaComida? _antes(TelaComida t, {required bool corrigindo}) => switch (t) {
        TelaComida.hoje => null,
        TelaComida.lendo => TelaComida.registrar,
        TelaComida.prato => corrigindo ? TelaComida.hoje : TelaComida.registrar,
        TelaComida.retrato || TelaComida.exames => TelaComida.meu,
        TelaComida.exameLendo || TelaComida.exameConferir || TelaComida.exameDetalhe => TelaComida.exames,
        TelaComida.receita || TelaComida.receitaEditar => TelaComida.receitas,
        _ => TelaComida.hoje,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(minhaComidaProvider), p = ref.watch(pratoProvider), lido = ref.watch(exameLidoProvider);
    var t = ref.watch(telaComidaProvider);
    final primeira = m != null && !m.eu.feita;
    if (primeira) t = TelaComida.perguntas;
    if (t == TelaComida.prato && p == null) t = TelaComida.hoje;
    if (t == TelaComida.lendo && p?.lendo == null) t = TelaComida.registrar;
    if (t == TelaComida.exameConferir && lido == null) t = TelaComida.exames;
    final aberta = m?.caderno.where((r) => r.casa!.chave == ref.watch(receitaAbertaProvider)).firstOrNull;
    if (t == TelaComida.receita && aberta == null) t = TelaComida.receitas;
    final antes = primeira ? null : _antes(t, corrigindo: p?.indice != null);
    const semBarra = {TelaComida.perguntas, TelaComida.lendo, TelaComida.prato, TelaComida.exameLendo, TelaComida.exameConferir, TelaComida.receitaEditar};

    return PopScope(
      canPop: antes == null,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) ref.irComida(antes!);
      },
      child: Scaffold(
        backgroundColor: CorCuidar.neutro,
        body: SafeArea(
          bottom: false,
          child: m == null
              ? _Abrindo(falhou: ref.watch(cuidarProvider).hasError)
              : SingleChildScrollView(
                  key: ValueKey((t, t == TelaComida.perguntas ? ref.watch(perguntaProvider).n : 0)),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: switch (t) {
                        TelaComida.hoje => HojeComida(m),
                        TelaComida.despensa => DespensaComida(m),
                        TelaComida.registrar => RegistrarComida(m),
                        TelaComida.semana => SemanaComida(m),
                        TelaComida.meu => AbaMeuComida(m),
                        TelaComida.lendo => const LendoPrato(),
                        TelaComida.prato => PratoComida(m, p!),
                        TelaComida.perguntas => PerguntasComida(m),
                        TelaComida.retrato => RetratoComida(m),
                        TelaComida.exames => ExamesComida(m),
                        TelaComida.exameLendo => const LendoExame(),
                        TelaComida.exameConferir => ConferirExame(lido!),
                        TelaComida.exameDetalhe => DetalheExame(m),
                        TelaComida.familia => PratoDaFamilia(m),
                        TelaComida.receitas => ReceitasComida(m),
                        TelaComida.receita => ReceitaAberta(m, aberta!),
                        TelaComida.receitaEditar => EditarReceita(m, ref.watch(rascunhoReceitaProvider)),
                      },
                    ),
                  ),
                ),
        ),
        bottomNavigationBar: m == null || semBarra.contains(t) ? null : BarraComida(onRegistrar: () => anotar(ref, m)),
      ),
    );
  }
}

class _Abrindo extends ConsumerWidget {
  const _Abrindo({required this.falhou});
  final bool falhou;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
        child: !falhou
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Não consegui abrir sua alimentação agora. Confira a internet.', textAlign: TextAlign.center, style: NBText.corpo),
                  BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () => ref.invalidate(cuidarProvider)),
                  BotaoLargo('Voltar', onTap: () => Navigator.of(context).maybePop()),
                ]),
              ),
      );
}
