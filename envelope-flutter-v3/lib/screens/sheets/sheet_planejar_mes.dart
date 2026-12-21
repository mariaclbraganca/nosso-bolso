import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/plano/plano_mes.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../planos/widgets/limite_resumo_card.dart';
import 'comum.dart';
import 'sheet_envelope.dart';
import 'widgets/analise_orcamento_card.dart';
import 'widgets/orcamento_linhas.dart';
import 'widgets/planejado_real.dart';
import 'widgets/sugestao_orcamento_do_mes.dart';
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;

/// Orçamento mensal: quanto vai para cada envelope, comparado ao limite de
/// compras do mês. Usado como aba (Orçamento) e como folha (botão da Início).
class OrcamentoMensal extends ConsumerStatefulWidget {
  const OrcamentoMensal({super.key, this.emFolha = false});
  final bool emFolha;

  @override
  ConsumerState<OrcamentoMensal> createState() => _OrcamentoMensalState();
}

class _OrcamentoMensalState extends ConsumerState<OrcamentoMensal> {
  static final _fmt = NumberFormat.currency(locale: 'pt_BR', symbol: '', decimalDigits: 2);
  final Map<String, TextEditingController> _ctrls = {};
  final Map<String, double> _original = {};
  final Map<String, double> _antes = {}; // sugestões aplicadas: chave → orçado de antes
  final Set<String> _ativados = {}; // envelopes zerados que a pessoa trouxe para a lista
  bool _salvando = false;

  /// Envelopes sem valor planejado: escolher um para dar valor, ou criar um novo.
  Future<void> _adicionar(List<Map<String, dynamic>> inativos) async {
    final escolha = await escolherEnvelopeInativo(context, inativos);
    if (escolha == null || !mounted) return;
    if (escolha == '_novo') {
      await abrirSheet(context, const SheetEnvelope());
    } else {
      setState(() => _ativados.add(escolha));
    }
  }

  /// Copia o orçado do mês anterior para este mês (sem sobrescrever o que já foi ajustado).
  Future<void> _montarDoAnterior() async {
    if (!await montarOrcamentoDoAnterior(ref)) return;
    for (final c in _ctrls.values) { c.dispose(); }
    _ctrls.clear();
    _original.clear();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) { c.dispose(); }
    super.dispose();
  }

  TextEditingController _ctrl(Map<String, dynamic> env) {
    final id = env['id'] as String;
    return _ctrls.putIfAbsent(id, () {
      final v = (env['valor_planejado'] as num?)?.toDouble() ?? 0;
      _original[id] = v;
      return TextEditingController(text: v > 0 ? _fmt.format(v).trim() : '');
    });
  }

  List<MapEntry<String, TextEditingController>> get _mudados =>
      _ctrls.entries.where((e) => (parseMoeda(e.value.text) - (_original[e.key] ?? 0)).abs() > 0.004).toList();

  Future<void> _salvar() async {
    final mudados = _mudados;
    if (mudados.isEmpty) {
      if (widget.emFolha) Navigator.pop(context);
      return;
    }
    setState(() => _salvando = true);
    final mes = ref.read(mesAtualProvider);
    final itens = {for (final m in mudados) m.key: parseMoeda(m.value.text)};
    final falha = await salvarOrcamentoDoMes(ref, mes, itens);
    if (falha == null) _original.addAll(itens);
    final falhas = [if (falha != null) falha];
    if (!mounted) return;
    setState(() => _salvando = false);
    if (falhas.isEmpty) {
      avisar('Orçado de ${nomeMes(mes)} salvo (${mudados.length} ${mudados.length == 1 ? 'categoria' : 'categorias'}).');
      if (widget.emFolha) Navigator.pop(context, true);
    } else {
      avisar('Não salvou — ${falhas.join(' · ')}', erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reserva e vale-alimentação ficam fora: o VA tem limite próprio.
    final todos = ref.watch(envelopesViseisProvider).where((e) => !ehReserva(e) && !ehEnvelopeVa(e)).toList();
    for (final env in todos) {
      _ctrl(env); // cria os campos antes de somar, senão o 1º frame mostra total zero
    }
    bool ativo(Map<String, dynamic> e) => (_original[e['id']] ?? 0) > 0 || _ativados.contains(e['id']);
    final envelopes = todos.where(ativo).toList()
      ..sort((a, b) => (_original[b['id']] ?? 0).compareTo(_original[a['id']] ?? 0));
    final reservas = ref.watch(envelopesViseisProvider).where((e) => ehReserva(e) && !ehEnvelopeVa(e)).toList();
    final inativos = todos.where((e) => !ativo(e)).toList();
    final total = envelopes.fold(0.0, (s, e) => s + parseMoeda(_ctrl(e).text));
    final limite = ref.watch(limiteMesProvider).valueOrNull;
    final medias = mediaUltimosMeses(
      ref.watch(transacoesStreamProvider).valueOrNull ?? const [],
      ref.watch(mesAtualProvider),
    );

    final filhos = <Widget>[
      OutlinedButton.icon(
        onPressed: _montarDoAnterior,
        icon: const Icon(Icons.content_copy_rounded, size: 18),
        label: Text('Montar ${nomeMes(ref.watch(mesAtualProvider))} a partir de ${nomeMes(somarMeses(ref.watch(mesAtualProvider), -1))}'),
      ),
      const SizedBox(height: NBSpacing.m),
      if (limite != null) TopoOrcamento(limite: limite, totalOrcado: total),
      if (limite != null && medias.isNotEmpty) ...[
        const SizedBox(height: NBSpacing.m),
        PlanejadoXRealCard(
          planejado: total,
          mediaReal: envelopes.fold(0.0, (s, e) => s + (medias[e['id']] ?? 0)),
          faltaNoMesSeguinte: limite.comprometido + total - limite.salario - limite.eventuaisNoCiclo,
          proximoMes: nomeMes(somarMeses(limite.mes, 1)),
          onAjustar: () => setState(() {
            for (final e in envelopes) {
              final m = medias[e['id']] ?? 0;
              if (m > 0) _ctrl(e).text = _fmt.format((m / 10).round() * 10.0).trim();
            }
          }),
        ),
      ],
      if (limite != null) ...[
        const SizedBox(height: NBSpacing.m),
        PainelAnaliseOrcamento(
          limite: limite, total: total, envelopes: envelopes, reservas: reservas,
          medias: medias, ctrls: _ctrls, antes: _antes, onMudou: () => setState(() {}),
        ),
        const SizedBox(height: NBSpacing.m),
        SugestaoOrcamentoDoMes(categorias: todos, disponivel: limite.limite, atual: (id) => parseMoeda(_ctrls[id]?.text ?? ''),
            onAplicar: (id, v) => setState(() => (_ativados.add(id), _ctrls[id]?.text = v > 0 ? _fmt.format(v).trim() : ''))),
      ],
      const SizedBox(height: NBSpacing.l),
      Row(children: [
        Expanded(child: Text('CATEGORIAS ATIVAS', style: NBText.eyebrow)),
        Text(brl(total), style: NBText.secao),
      ]),
      const SizedBox(height: NBSpacing.s),
      for (final env in envelopes)
        LinhaOrcamentoEnvelope(env: env, ctrl: _ctrl(env), media: medias[env['id']] ?? 0, onChanged: () => setState(() {})),
      if (inativos.isNotEmpty || todos.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: NBSpacing.m),
          child: OutlinedButton.icon(
            onPressed: () => _adicionar(inativos),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Adicionar outra categoria'),
          ),
        ),
      if (limite != null && limite.limiteVa > 0) CartaoVaOrcamento(limite: limite),
      const SizedBox(height: NBSpacing.m),
      ReservasMensaisCard(reservas: reservas),
    ];
    final botao = BotaoPrincipal(rotulo: 'Salvar orçamento', carregando: _salvando, onPressed: _salvar);
    if (widget.emFolha) {
      return CascaSheet(filhos: [const TopoSheet(titulo: 'Orçamento mensal'), const SizedBox(height: NBSpacing.l), ...filhos], botao: botao);
    }
    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 4, NBSpacing.margemTela, NBSpacing.xl),
          children: filhos,
        ),
      ),
      // Salvar só aparece quando algum envelope mudou.
      if (_mudados.isNotEmpty || _salvando)
        Container(
          padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, NBSpacing.m, NBSpacing.margemTela, NBSpacing.m),
          decoration: const BoxDecoration(color: NBColors.cartao, border: Border(top: BorderSide(color: NBColors.linha))),
          child: botao,
        ),
    ]);
  }
}

/// Folha do botão "Orçamento" da Início.
class SheetPlanejarMes extends StatelessWidget {
  const SheetPlanejarMes({super.key});

  @override
  Widget build(BuildContext context) => const OrcamentoMensal(emFolha: true);
}
