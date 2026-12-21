import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/falas.dart';
import '../../core/plano/plano_mes.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';
import 'categoria_temporaria.dart';
import 'lancar_campos.dart';
import 'lancar_previa.dart';
import '../../core/plano/cartoes.dart';
import '../../core/providers/cartoes_provider.dart';

/// Compra: lançamento manual ou confirmação de uma captura do Nubank
/// ([captura] = documento pendente). Pergunta se foi parcelada.
class SheetCompra extends ConsumerStatefulWidget {
  const SheetCompra({super.key, this.captura, this.envelopeInicial});
  final Map<String, dynamic>? captura;
  final String? envelopeInicial;

  @override
  ConsumerState<SheetCompra> createState() => _SheetCompraState();
}

class _SheetCompraState extends ConsumerState<SheetCompra> {
  late final _valor = TextEditingController(
      text: widget.captura == null
          ? ''
          : brl((widget.captura!['valor_total'] as num).toDouble()).replaceAll(RegExp(r'[^\d,.]'), ''));
  late final _descricao = TextEditingController(text: widget.captura?['supermercado'] as String?);
  late String _forma = widget.captura?['tipo_notificacao'] == 'pix_enviado' ? 'pix' : 'credito';
  String? _envelopeId;
  int _parcelas = 1;
  String? _cartaoId; // null = cartão principal
  bool _salvando = false;
  String? _dica; // de onde veio o envelope pré-selecionado
  bool _temporaria = false; // a descrição vira uma categoria só deste mês

  static const _formas = {'credito': 'Crédito', 'pix': 'Pix/Débito', 'va': 'Vale-alimentação'};

  @override
  void initState() {
    super.initState();
    _envelopeId = widget.captura?['envelope_id'] as String? ?? widget.envelopeInicial;
    if (widget.captura != null && _envelopeId == null) _sugerir();
  }

  @override
  void dispose() {
    _valor.dispose();
    _descricao.dispose();
    super.dispose();
  }

  double get _total => parseMoeda(_valor.text);
  int get _n => _forma == 'credito' ? _parcelas : 1;
  double get _valorMes => primeiraParcela(_total, _n);

  /// Captura sem envelope: histórico da família ou Gemini Decision 2 pré-seleciona.
  Future<void> _sugerir() async {
    final s = await sugerirParaCaptura(ref, _descricao.text, _total);
    if (s == null || !mounted || _envelopeId != null) return;
    setState(() {
      _envelopeId = s.id;
      _dica = s.porIa ? 'Sugerido pela IA (${(s.confianca * 100).round()}%)' : 'Como nas compras anteriores';
    });
  }

  Map<String, dynamic>? _envelopeVa(List<Map<String, dynamic>> envs) => envs.where(ehEnvelopeVa).firstOrNull;

  Future<void> _salvar() async {
    final envs = ref.read(envelopesViseisProvider);
    final temp = _temporaria && _forma != 'va';
    var envId = _forma == 'va' ? (_envelopeVa(envs)?['id'] as String?) : _envelopeId;
    if (_total <= 0) return avisar('Informe o valor da compra.', erro: true);
    if (temp && _descricao.text.trim().isEmpty) return avisar('Escreva a descrição: ela vira o nome da categoria.', erro: true);
    if (envId == null && !temp) {
      return avisar(_forma == 'va' ? 'Crie a categoria "Vale Alimentação" para lançar compras no VA.' : 'Escolha a categoria da compra.', erro: true);
    }
    final p = perfilOuErro(ref);
    final desc = _descricao.text.trim();
    final fala = falaDaCompra(
      l: ref.read(limiteMesProvider).valueOrNull,
      envelope: envs.where((e) => e['id'] == envId).firstOrNull,
      valor: _valorMes,
      forma: _forma,
    );
    // Só grava cartao_id de cartão cadastrado (o "Nubank" padrão não existe na tabela).
    final cartaoEscolhido = _forma == 'credito' && _cartaoId != null && _cartaoId != Cartao.padrao.id ? _cartaoId : null;
    setState(() => _salvando = true);
    try {
      if (temp) envId = await categoriaTemporaria(ref, desc);
      if (widget.captura != null) {
        await ApiService.post('/api/v1/compras/confirmar', {
          'compra_id': widget.captura!['compra_id'],
          'envelope_id': envId,
          'familia_id': p['familia_id'],
          'usuario_id': p['id'],
          'parcelas': _n,
        });
        ref.invalidate(comprasPendentesProvider);
      } else {
        final criada = await ApiService.post('/transacoes/', {
          'valor': _valorMes,
          'tipo': 'despesa',
          'envelope_id': envId,
          'usuario_id': p['id'],
          'familia_id': p['familia_id'],
          'descricao': _n > 1 ? '${desc.isEmpty ? 'Compra parcelada' : desc} · 1/$_n' : (desc.isEmpty ? null : desc),
          'forma_pagamento': _forma,
          if (cartaoEscolhido != null) 'cartao_id': cartaoEscolhido,
          // Parcelada: o servidor grava as parcelas 2..n junto (tudo ou nada).
          if (_n > 1) ...{'parcelas': _n, 'valor_parcela': valorParcela(_total, _n), 'mes_fatura_parcela2': mesSegundaParcela(ref, _cartaoId)},
          if (_n > 1) 'descricao_parcelada': desc.isEmpty ? 'Compra parcelada' : desc,
        });
        await gravarCartaoSeFaltou(criada, cartaoEscolhido, p['familia_id']);
      }
      if (_n > 1) ref.invalidate(compromissosCartaoProvider);
      ref.invalidate(transacoesStreamProvider);
      HapticFeedback.mediumImpact();
      avisar(_n > 1 ? 'Compra em ${_n}x lançada: ${brl(_valorMes)} neste mês.' : 'Compra de ${brl(_valorMes)} lançada.');
      falar(ref, fala);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final envs = ref.watch(envelopesViseisProvider).where((e) => !ehReserva(e) && !ehEnvelopeVa(e)).toList();
    final cartoes = ref.watch(cartoesProvider).valueOrNull ?? const [Cartao.padrao];
    final cartao = cartoes.firstWhere((c) => c.id == _cartaoId, orElse: () => cartoes.first);
    final mesFatura = mesDaFaturaAberta(cartao, DateTime.now());
    final previa = previaDaCompra(
      l: ref.watch(limiteMesProvider).valueOrNull,
      captura: widget.captura,
      total: _total,
      parcelas: _n,
      forma: _forma,
      envelopeId: _envelopeId,
      fatura: (nome: '${cartao.nome} ${cartao.vencimento(mesFatura).substring(8)}/${mesFatura.substring(5)}', mes: mesFatura,
          valor: ref.watch(faturaDoCartaoProvider((cartaoId: cartao.id, mesVenc: mesFatura)))),
    );
    final captura = widget.captura != null;
    return CascaSheet(
      filhos: [
        TopoSheet(
          titulo: captura ? 'Confirmar compra' : 'Registrar compra',
          subtitulo: captura ? 'Capturada do Nubank. Escolha a categoria e se foi parcelada.' : null,
        ),
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _valor, rotulo: 'VALOR TOTAL DA COMPRA', autofocus: !captura, onChanged: (_) => setState(() {})),
        const SizedBox(height: NBSpacing.m),
        CampoDescricaoCompra(
          controller: _descricao,
          readOnly: captura,
          temporaria: _temporaria,
          mostrarChave: _forma != 'va',
          onTemporaria: (v) => setState(() => _temporaria = v),
        ),
        const SizedBox(height: NBSpacing.l),
        Text('FORMA DE PAGAMENTO', style: NBText.eyebrow),
        const SizedBox(height: 6),
        Segmentado<String>(opcoes: _formas, valor: _forma, onChanged: (f) => setState(() => _forma = f)),
        if (_forma == 'credito')
          OpcoesCredito(
            cartoes: captura ? const [] : cartoes,
            cartaoId: cartao.id,
            parcelas: _parcelas,
            onCartao: (c) => setState(() => _cartaoId = c),
            onParcelas: (n) => setState(() => _parcelas = n),
          ),
        if (_forma != 'va' && !_temporaria)
          EscolhaEnvelope(
            envelopes: envs,
            envelopeId: _envelopeId,
            dica: _dica,
            onEscolher: (id) => setState(() {
              _envelopeId = id;
              _dica = null;
            }),
          ),
        if (previa != null) ...[const SizedBox(height: NBSpacing.l), previa],
      ],
      botao: BotaoPrincipal(rotulo: captura ? 'Confirmar compra' : 'Lançar compra', carregando: _salvando, onPressed: _salvar),
    );
  }
}
