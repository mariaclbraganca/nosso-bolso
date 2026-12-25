import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/plano/origem_orcamento.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../planejar/categoria_no_mes.dart';
import 'comum.dart';
import 'tornar_fixa.dart';
import 'excluir_categoria.dart';
import 'widgets/origem_do_valor.dart';
import 'widgets/seletor_emoji.dart';

Future<void> abrirEnvelope(BuildContext context, {Map<String, dynamic>? envelope, NaturezaEnvelope? natureza}) =>
    abrirSheet(context, SheetEnvelope(envelope: envelope, natureza: natureza));

/// Criar (envelope == null) ou editar/excluir um envelope.
class SheetEnvelope extends ConsumerStatefulWidget {
  const SheetEnvelope({super.key, this.envelope, this.natureza});
  final Map<String, dynamic>? envelope;

  /// Tipo já escolhido ao criar (ex.: "Incluir reserva" no Planejar).
  final NaturezaEnvelope? natureza;

  @override
  ConsumerState<SheetEnvelope> createState() => _SheetEnvelopeState();
}

class _SheetEnvelopeState extends ConsumerState<SheetEnvelope> {
  static final _fmt = NumberFormat.currency(locale: 'pt_BR', symbol: '', decimalDigits: 2);
  final _nome = TextEditingController();
  final _planejado = TextEditingController();
  final _objetivo = TextEditingController();
  String _emoji = '📦';
  late NaturezaEnvelope _natureza = widget.natureza ?? NaturezaEnvelope.consumo;
  bool _salvando = false;
  late FonteOrcamento? _fonte = _fontes().where((f) => f.id == null).firstOrNull;

  List<FonteOrcamento> _fontes() {
    final l = _editando ? null : limiteDeHoje(ref.read(limiteMesProvider).valueOrNull);
    return l == null ? const [] : fontesDoMes(l);
  }

  /// Categoria de consumo criada agora divide o mês (o vale tem conta própria).
  bool get _divideOMes =>
      !_editando && _natureza == NaturezaEnvelope.consumo && !ehEnvelopeVa({'nome_envelope': _nome.text});

  bool get _editando => widget.envelope != null;

  @override
  void initState() {
    super.initState();
    final e = widget.envelope;
    if (e != null) {
      _nome.text = e['nome_envelope'] as String? ?? '';
      _emoji = e['emoji'] as String? ?? '📦';
      _natureza = NaturezaEnvelope.from(e);
      final plan = (e['valor_planejado'] as num?)?.toDouble() ?? 0;
      final obj = (e['valor_objetivo'] as num?)?.toDouble() ?? 0;
      if (plan > 0) _planejado.text = _fmt.format(plan).trim();
      if (obj > 0) _objetivo.text = _fmt.format(obj).trim();
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _planejado.dispose();
    _objetivo.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final nome = _nome.text.trim();
    if (nome.isEmpty) return avisar('Dê um nome à categoria.', erro: true);
    final planejado = parseMoeda(_planejado.text);
    final objetivo = parseMoeda(_objetivo.text);
    if (_natureza == NaturezaEnvelope.objetivo && objetivo <= 0) {
      return avisar('Informe quanto quer juntar neste objetivo.', erro: true);
    }
    setState(() => _salvando = true);
    try {
      final p = perfilOuErro(ref);
      final dados = {
        'nome_envelope': nome,
        'emoji': _emoji,
        'valor_planejado': planejado,
        'natureza': _natureza.name,
        'is_reserva': _natureza == NaturezaEnvelope.reserva,
        'valor_objetivo': _natureza == NaturezaEnvelope.consumo ? null : (objetivo > 0 ? objetivo : null),
      };
      if (_editando) {
        await ApiService.put('/envelopes/${widget.envelope!['id']}?familia_id=${p['familia_id']}', dados);
      } else if (_divideOMes && planejado > 0) {
        final fonte = _fontes().where((f) => _fonte != null && f.id == _fonte!.id).firstOrNull;
        final efeito = EfeitoCategoriaNova(limiteDeHoje(ref.read(limiteMesProvider).valueOrNull), planejado, fonte);
        await incluirNoMesDeHoje(ProviderScope.containerOf(context, listen: false),
            nome: nome, emoji: _emoji, valor: planejado, todosOsMeses: true, efeito: efeito);
      } else {
        await ApiService.post('/envelopes/', {...dados, 'familia_id': p['familia_id']});
      }
      ref.invalidate(envelopesProvider);
      avisar(_editando ? 'Categoria "$nome" atualizada.' : 'Categoria "$nome" criada.');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final acumula = _natureza != NaturezaEnvelope.consumo;
    return CascaSheet(
      filhos: [
        TopoSheet(
          titulo: _editando ? 'Editar categoria' : 'Nova categoria',
          subtitulo: _editando ? null : 'Categoria nova divide o dinheiro do mês. Ela não aumenta o total sozinha.',
        ),
        const SizedBox(height: NBSpacing.l),
        TextField(
          controller: _nome,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Nome (ex.: Mercado)'),
        ),
        const SizedBox(height: NBSpacing.l),
        SeletorEmoji(valor: _emoji, onEscolher: (e) => setState(() => _emoji = e)),
        const SizedBox(height: NBSpacing.l),
        const Rotulo('Tipo'),
        Segmentado<NaturezaEnvelope>(
          opcoes: const {
            NaturezaEnvelope.consumo: 'Consumo',
            NaturezaEnvelope.reserva: 'Reserva',
            NaturezaEnvelope.objetivo: 'Objetivo',
          },
          valor: _natureza,
          onChanged: (n) => setState(() => _natureza = n),
        ),
        const SizedBox(height: NBSpacing.s),
        Text(
          switch (_natureza) {
            NaturezaEnvelope.consumo => 'Despesas do mês. O orçamento recomeça a cada mês.',
            NaturezaEnvelope.reserva => 'Segurança da família. O saldo acumula de um mês para o outro.',
            NaturezaEnvelope.objetivo => 'Algo para juntar (viagem, compra). Acumula até a meta.',
          },
          style: NBText.legenda,
        ),
        const SizedBox(height: NBSpacing.l),
        CampoValor(
          controller: _planejado,
          rotulo: acumula ? 'Quanto guardar por mês' : 'Planejado por mês',
          onChanged: (_) => setState(() {}),
        ),
        if (_divideOMes)
          OrigemDoValor(valor: parseMoeda(_planejado.text), fonte: _fonte, onFonte: (f) => setState(() => _fonte = f)),
        if (acumula) ...[
          const SizedBox(height: NBSpacing.l),
          CampoValor(
            controller: _objetivo,
            rotulo: _natureza == NaturezaEnvelope.objetivo ? 'Meta total' : 'Meta total (opcional)',
          ),
        ],
        if (_editando) ...[
          const SizedBox(height: NBSpacing.l),
          BotaoTornarFixa(envelope: widget.envelope!),
          TextButton.icon(
            onPressed: _salvando ? null : () => excluirCategoria(context, ref, widget.envelope!),
            icon: const Icon(Icons.archive_outlined, color: NBColors.estouro),
            label: const Text('Excluir categoria', style: TextStyle(color: NBColors.estouro)),
          ),
        ],
      ],
      botao: BotaoPrincipal(
        rotulo: _editando ? 'Salvar alterações' : 'Criar categoria',
        carregando: _salvando,
        onPressed: _salvar,
      ),
    );
  }
}
