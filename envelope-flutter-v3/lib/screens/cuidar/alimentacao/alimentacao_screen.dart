import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cozinha_provider.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/cupom_provider.dart';
import '../../../core/providers/plano_alimentar_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/pecas.dart';
import 'cupom_prato.dart';
import 'despensa/ajudas.dart';
import 'despensa/casa_tem.dart';
import 'despensa/comer.dart';
import 'despensa/compras.dart';
import 'despensa/conferir_cupom.dart';
import 'despensa/cozinhar.dart';
import 'despensa/escrever_compras.dart';
import 'despensa/ingredientes.dart';
import 'despensa/mercado.dart';
import 'despensa/vigias.dart';
import 'despensa_comida.dart';
import 'entradas_comida.dart';
import 'exame_comparar.dart';
import 'exame_conferir.dart';
import 'exame_detalhe.dart';
import 'exames_comida.dart';
import 'exame_meta.dart';
import 'exames_metas.dart';
import 'exames_repetir.dart';
import 'hoje_comida.dart';
import 'ideia_comida.dart';
import 'meu_comida.dart';
import 'navegacao.dart';
import 'nutrientes_tela.dart';
import 'perguntas_comida.dart';
import 'plano/abrir_plano.dart';
import 'plano/navegar_plano.dart';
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
        TelaComida.lendo || TelaComida.cupomPrato || TelaComida.fotoCaiu => TelaComida.registrar,
        TelaComida.prato => corrigindo ? TelaComida.hoje : TelaComida.registrar,
        TelaComida.retrato || TelaComida.exames || TelaComida.nutrientes => TelaComida.meu,
        TelaComida.exameLendo || TelaComida.exameConferir || TelaComida.exameDetalhe || TelaComida.exameRepetir || TelaComida.exameComparar || TelaComida.exameMetas => TelaComida.exames,
        TelaComida.exameMeta => TelaComida.exameMetas,
        TelaComida.nutriente => TelaComida.nutrientes,
        TelaComida.receita || TelaComida.receitaEditar => TelaComida.receitas,
        _ => voltaDaDespensa[t] ?? voltaDoPlano[t] ?? TelaComida.hoje,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(minhaComidaProvider), p = ref.watch(pratoProvider), lido = ref.watch(exameLidoProvider);
    var t = ref.watch(telaComidaProvider);
    final primeira = m != null && !m.eu.feita;
    if (primeira) t = TelaComida.perguntas;
    if (t == TelaComida.prato && p == null) t = TelaComida.hoje;
    if (t == TelaComida.lendo && p?.lendo == null) t = TelaComida.registrar;
    if (t == TelaComida.cupomPrato && ref.watch(cupomPratoProvider) == null) t = TelaComida.registrar;
    if (t == TelaComida.exameConferir && lido == null) t = TelaComida.exames;
    final aberta = m?.caderno.where((r) => r.casa!.chave == ref.watch(receitaAbertaProvider)).firstOrNull;
    if (t == TelaComida.receita && aberta == null) t = TelaComida.receitas;
    final receita = ref.watch(cozinhaProvider.select((c) => c.aberta));
    if (receita == null && const {TelaComida.ingredientes, TelaComida.semIngrediente, TelaComida.cozinhar, TelaComida.comidaPronta}.contains(t)) t = TelaComida.comer;
    if (const {TelaComida.cupomLendo, TelaComida.cupomConferir, TelaComida.cupomCaiu}.contains(t)) {
      t = switch (ref.watch(cupomProvider.select((c) => c.estado))) {
        EstadoCupom.nada => t == TelaComida.cupomLendo ? t : TelaComida.compras,
        EstadoCupom.lendo => TelaComida.cupomLendo,
        EstadoCupom.pronto => TelaComida.cupomConferir,
        _ => TelaComida.cupomCaiu,
      };
    }
    final plano = ref.watch(meuPlanoProvider), pergunta = ref.watch(perguntaPlanoProvider);
    if (t == TelaComida.planoTroca && (plano?.podeMontar != true || plano!.rascunho || plano.dia.linha(ref.watch(linhaPlanoProvider) ?? '') == null)) t = TelaComida.plano;
    final antes = primeira ? null : t == TelaComida.planoPergunta ? pergunta.volta ?? TelaComida.planoInicio : voltaParaPlano(t, ref.watch(veioDoPlanoProvider)) ?? _antes(t, corrigindo: p?.indice != null);
    const semBarra = {TelaComida.perguntas, TelaComida.lendo, TelaComida.prato, TelaComida.cupomPrato, TelaComida.fotoCaiu, TelaComida.exameLendo, TelaComida.exameConferir, TelaComida.receitaEditar, TelaComida.escreverCompras, TelaComida.planoSei, TelaComida.planoPergunta};

    return PopScope(
      canPop: antes == null,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) ref.irComida(antes!);
      },
      child: Scaffold(
        backgroundColor: CorCuidar.neutro,
        body: SafeArea(
          bottom: false,
          child: VigiasDaCozinha(
            child: m == null
              ? _Abrindo(falhou: ref.watch(cuidarProvider).hasError)
              : SingleChildScrollView(
                  key: ValueKey((t, switch (t) {
                    TelaComida.perguntas => ref.watch(perguntaProvider).n,
                    TelaComida.cozinhar => ref.watch(cozinhaProvider).passo,
                    TelaComida.comer => ref.watch(trocaIdeiaProvider),
                    TelaComida.planoPergunta => pergunta.chave,
                    _ => 0,
                  })),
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
                        TelaComida.cupomPrato => CupomPrato(m, ref.watch(cupomPratoProvider)!),
                        TelaComida.fotoCaiu => const FotoCaiu(),
                        TelaComida.prato => PratoComida(m, p!),
                        TelaComida.perguntas => PerguntasComida(m),
                        TelaComida.retrato => RetratoComida(m),
                        TelaComida.exames => ExamesComida(m),
                        TelaComida.exameLendo => const LendoExame(),
                        TelaComida.exameConferir => ConferirExame(lido!),
                        TelaComida.exameDetalhe => DetalheExame(m),
                        TelaComida.exameRepetir => RepetirExames(m),
                        TelaComida.exameComparar => CompararExame(m),
                        TelaComida.exameMetas => MetasTela(m),
                        TelaComida.exameMeta => MetaDoExame(m),
                        TelaComida.nutrientes => NutrientesTela(m),
                        TelaComida.nutriente => UmNutriente(m),
                        TelaComida.familia => PratoDaFamilia(m),
                        TelaComida.receitas => ReceitasComida(m),
                        TelaComida.receita => ReceitaAberta(m, aberta!),
                        TelaComida.receitaEditar => EditarReceita(m, ref.watch(rascunhoReceitaProvider)),
                        TelaComida.comer => Comer(m),
                        TelaComida.tipoComida => EscolherTipo(m),
                        TelaComida.ingredientes => Ingredientes(m, receita!),
                        TelaComida.semIngrediente => SemIngrediente(m),
                        TelaComida.cozinhar => Cozinhar(m, receita!),
                        TelaComida.comidaPronta => ComidaPronta(m, receita!),
                        TelaComida.compras => const GuardarCompras(),
                        TelaComida.fotoCupom => const FotoCupom(),
                        TelaComida.cupomLendo => const LendoCupom(),
                        TelaComida.cupomConferir => ConferirCupom(m),
                        TelaComida.cupomCaiu => const CupomCaiu(),
                        TelaComida.escreverCompras => EscreverCompras(m),
                        TelaComida.casaTem => CasaTem(m),
                        TelaComida.mercado => ListaDoMercado(m),
                        TelaComida.comoAjudo => ComoAjudo(m),
                        _ => telaDoPlano(t, plano!, ref.watch(linhaPlanoProvider)),
                      },
                    ),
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
