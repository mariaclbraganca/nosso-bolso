import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/custos.dart';
import '../../../core/futuro/falas_futuro.dart' show fala;
import '../../../core/futuro/falas_simulacao.dart';
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../core/futuro/sugestoes_custo.dart';
import '../../../core/providers/futuro_provider.dart';
import '../../../core/providers/metas_provider.dart';
import '../../../core/providers/simulacoes_provider.dart';
import '../../../core/providers/unicorn_team.dart';
import '../../../core/services/financeiro_ext_service.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/aviso_fala.dart';
import '../../sheets/comum.dart';
import 'sheet_custo.dart';
import 'sheet_simulacao.dart';

/// Tudo que muda uma simulação passa por aqui: grava, o time reage e dá para
/// desfazer.
class AcoesSimulacao {
  AcoesSimulacao(this.context, this.ref, this.sim, this.s);
  final BuildContext context;
  final WidgetRef ref;
  final Simulador sim;
  final Simulacao s;

  Future<void> mudar(Simulacao nova, {String texto = 'Simulação atualizada.'}) async {
    final guardadas = ref.read(simulacoesProvider.notifier), antes = s;
    await guardadas.salvar(nova);
    final r = reacaoDaSimulacao(sim, antes, nova);
    if (r?.festa ?? false) festejar();
    avisarComo(r?.fala ?? fala(UnicornType.astrix, UnicornMood.wave, texto), desfazer: () => guardadas.salvar(antes));
  }

  Future<void> editar() async {
    final nova = await abrirSheet<Simulacao>(context, SheetSimulacao(sim: sim, simulacao: s));
    if (nova != null) await mudar(nova);
  }

  Future<void> incluirCusto(CustoSimulado? sugestao) async {
    final taxas = ref.read(taxasCreditoProvider).valueOrNull ?? taxasPadrao;
    final novo = sugestao == null
        ? CustoSimulado(id: novoId(), emoji: '🏷️', nome: '')
        : daSugestao(sugestao, taxas);
    final r = await abrirSheet<RespostaCusto>(context, SheetCusto(sim: sim, simulacao: s, custo: novo, novo: true));
    if (r?.custo case final c?) await mudar(s.comCusto(c), texto: '${c.nome} entrou na conta.');
  }

  Future<void> editarCusto(CustoSimulado c) async {
    final r = await abrirSheet<RespostaCusto>(context, SheetCusto(sim: sim, simulacao: s, custo: c, novo: false));
    if (r == null) return;
    if (r.custo case final novo?) return mudar(s.comCusto(novo), texto: 'Custo atualizado.');
    await mudar(s.copyWith(custos: [for (final x in s.custos) if (x.id != c.id) x]), texto: 'Custo tirado.');
  }

  Future<void> passo({int pessoas = 0, int dias = 0}) {
    final nova = s.copyWith(pessoas: (s.pessoas + pessoas).clamp(1, 99), dias: (s.dias + dias).clamp(1, 366));
    return mudar(nova, texto: 'O total agora é ${brl(sim.conta(nova).total)}.');
  }

  Future<void> ligar(String chave, bool ligada) =>
      mudar(s.copyWith(acoes: [for (final a in s.acoes) if (a != chave) a, if (ligada) chave]), texto: 'Ação alterada.');

  Future<void> excluir() async {
    final guardadas = ref.read(simulacoesProvider.notifier), antes = s;
    Navigator.pop(context);
    final posicao = await guardadas.excluir(s.id);
    avisarComo(fala(UnicornType.astrix, UnicornMood.wave, 'Simulação excluída.'),
        desfazer: () => guardadas.salvar(antes, posicao: posicao));
  }

  /// Quanto é preciso ter na mão (à vista e entradas).
  double get valorDaMeta => sim.conta(s).naHora;
  bool get cabeMeta => valorDaMeta - s.jaTem > 0.5;

  Future<void> virarMeta() async {
    final app = ProviderScope.containerOf(context, listen: false);
    final guardadas = ref.read(simulacoesProvider.notifier), antes = s;
    try {
      final r = await FinanceiroExtService.criarMeta({
        'familia_id': perfilOuErro(ref)['familia_id'],
        'nome': s.nome,
        'valor_meta': (valorDaMeta * 100).round() / 100,
        'valor_atual': s.jaTem,
        'emoji': atalhoDe(s.tipo).emoji,
        'prazo': '${sim.base.mes(sim.quando(s))}-01',
      });
      final id = idMongo((r['meta'] as Map?)?.cast<String, dynamic>() ?? r);
      await guardadas.salvar(s.copyWith(metaId: id));
      app.invalidate(metasProvider);
      avisarComo(
        fala(UnicornType.sweet, UnicornMood.celebrate, 'Virou meta! ${s.nome}: juntar ${brl(valorDaMeta - s.jaTem)}. Está em Patrimônio.'),
        desfazer: () async {
          try {
            await FinanceiroExtService.deletarMeta(id);
            await guardadas.salvar(antes.copyWith(semMeta: true));
            app.invalidate(metasProvider);
          } catch (e) {
            avisar('Não consegui desfazer: ${mensagemErro(e)}', erro: true);
          }
        },
      );
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    }
  }
}

/// "3x de R$ 100,00" ou "R$ 20,00 de entrada + 3x de…".
String textoParcelas(Simulacao s, CustoSimulado c) {
  final e = emprestimo(s, c);
  if (e.parcela <= 0) return '';
  return '${e.entrada > 0 ? '${brl(e.entrada)} de entrada + ' : ''}${c.parcelas}x de ${brl(e.parcela)}'
      '${c.pagamento == Pagamento.financiado ? ' (a primeira)' : ''}';
}
