import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/falas.dart';
import '../../core/plano/receita_recebida.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';
import 'escolha_forma.dart';
import 'receita_pecas.dart';

/// Receita que caiu: o único lugar que marca no plano e soma no saldo.
/// O "Já caiu" do Planejar abre esta folha com a [prevista] escolhida.
class SheetReceita extends ConsumerStatefulWidget {
  const SheetReceita({super.key, this.prevista, this.mes});
  final Map<String, dynamic>? prevista;

  /// Mês da receita no plano; null = o mês aberto no app.
  final String? mes;

  @override
  ConsumerState<SheetReceita> createState() => _SheetReceitaState();
}

class _SheetReceitaState extends ConsumerState<SheetReceita> {
  final _valor = TextEditingController();
  final _descricao = TextEditingController();
  String _destino = 'mes', _forma = 'pix';
  bool _salvando = false;

  /// Receita prevista que caiu (ex.: aluguel). Null = outra receita, nova.
  Map<String, dynamic>? _prevista;
  bool _outra = false;
  DateTime _data = DateTime.now();

  /// Já há receita com este valor no Extrato. null = ainda não disse se é a mesma.
  bool? _mesma;

  String get _mes => widget.mes ?? ref.read(mesAtualProvider);

  @override
  void initState() {
    super.initState();
    if (widget.prevista != null) _preencher(widget.prevista);
  }

  void _escolherPrevista(Map<String, dynamic>? e) => setState(() => _preencher(e));

  void _preencher(Map<String, dynamic>? e) {
    _prevista = e;
    _outra = e == null;
    _mesma = null;
    _destino = e?['destino'] == 'reserva' ? 'reserva' : 'mes';
    _valor.text = e == null ? '' : ReaisInputFormatter.normalizar(((e['valor'] as num?) ?? 0).toStringAsFixed(2).replaceAll('.', ','));
    _descricao.text = e?['nome'] as String? ?? '';
  }

  @override
  void dispose() {
    _valor.dispose();
    _descricao.dispose();
    super.dispose();
  }

  double get _v => parseMoeda(_valor.text);

  Map<String, dynamic>? _parecida(List<Map<String, dynamic>>? todas) =>
      _destino == 'mes' ? receitaParecida(todas ?? const [], _v, _data) : null;

  Future<void> _salvar() async {
    if (_v <= 0) return avisar('Informe o valor recebido.', erro: true);
    final p = perfilOuErro(ref);
    final mes = _mes, enviar = ref.read(enviarReceitaProvider);
    final desc = _descricao.text.trim().isEmpty ? 'Receita' : _descricao.text.trim();
    final quem = (p['nome'] as String? ?? '').split(' ').first; // quem está logado
    setState(() => _salvando = true);
    try {
      // Receita prevista que caiu: marca a prevista (não cria outra, nunca conta duas vezes).
      if (_prevista != null) {
        await enviar('PATCH', '/plano/entradas/${_prevista!['id']}', {'recebido': true, 'valor_recebido': _v});
      } else {
        await enviar('POST', '/plano/entradas', {
          'familia_id': p['familia_id'],
          'mes': mes,
          'nome': desc,
          'valor': _v,
          'tipo': 'eventual',
          'recorrente': false,
          'recebido': true,
          'quem': quem,
          'destino': _destino,
        });
      }
      // No orçamento do mês o dinheiro entra na conta; na reserva, fica fora.
      // Se o Pix já entrou sozinho, só marca no plano: não soma de novo.
      if (_destino == 'mes' && _mesma != true) {
        await enviar('POST', '/transacoes/receita', {
          'valor': _v,
          'usuario_id': p['id'],
          'familia_id': p['familia_id'],
          'descricao': '$desc · $quem',
          'data': diaIso(_data),
          if (_forma == 'dinheiro') 'forma_pagamento': _forma,
        });
        ref.invalidate(transacoesStreamProvider);
      }
      ref.invalidate(entradasMesProvider(mes));
      HapticFeedback.mediumImpact();
      falar(ref, falaDaReceita(_v, _destino, dinheiro: _forma == 'dinheiro'));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ref.watch(limiteMesProvider).valueOrNull;
    final previstas = widget.prevista != null ? const <Map<String, dynamic>>[] : receitasQueFaltam(l?.receitas ?? const []);
    // Com receita prevista em aberto, pergunta primeiro se é ela (evita lançar o aluguel duas vezes).
    final perguntar = previstas.isNotEmpty && _prevista == null && !_outra;
    final parecida = perguntar || _v <= 0 ? null : _parecida(ref.watch(transacoesStreamProvider).valueOrNull);

    return CascaSheet(
      filhos: [
        TopoSheet(titulo: widget.prevista == null ? 'Registrar receita' : '${widget.prevista!['nome'] ?? 'Receita'} caiu'),
        const SizedBox(height: NBSpacing.l),
        if (previstas.isNotEmpty) ...[
          Text('É UMA DAS RECEITAS PREVISTAS?', style: NBText.eyebrow),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in previstas)
              ChoiceChip(
                label: Text('${e['nome'] ?? 'Receita'} · ${brl((e['valor'] as num?) ?? 0)}'),
                selected: _prevista?['id'] == e['id'],
                onSelected: (_) => _escolherPrevista(e),
              ),
            ChoiceChip(
                label: const Text('Outra receita'), selected: _outra, onSelected: (_) => _escolherPrevista(null)),
          ]),
          const SizedBox(height: NBSpacing.l),
        ],
        if (!perguntar) ...[
          CampoValor(
              controller: _valor,
              rotulo: 'VALOR RECEBIDO',
              autofocus: _prevista == null,
              onChanged: (_) => setState(() => _mesma = null)),
          QuandoCaiu(_data, onMudar: (d) => setState(() => (_data = d, _mesma = null))),
          if (_prevista == null) ...[
            const SizedBox(height: NBSpacing.m),
            TextField(
              controller: _descricao,
              decoration: const InputDecoration(labelText: 'DESCRIÇÃO', hintText: 'Ex.: Serviço de pintura, venda'),
            ),
          ],
          if (_destino == 'mes') ComoRecebeu(_forma, onChanged: (f) => setState(() => _forma = f)),
          if (_prevista == null) ...[
            const SizedBox(height: NBSpacing.l),
            Text('DESTINO DO DINHEIRO', style: NBText.eyebrow),
            const SizedBox(height: 6),
            Segmentado<String>(
              opcoes: const {'mes': 'Orçamento do mês', 'reserva': 'Guardar na reserva'},
              valor: _destino,
              onChanged: (d) => setState(() => _destino = d),
            ),
          ],
        ],
        if (parecida != null)
          JaEstaNoExtrato(parecida, dinheiro: _forma == 'dinheiro', mesma: _mesma, onEscolher: (m) => setState(() => _mesma = m))
        else if (l != null && _v > 0)
          EfeitoReceita(l, dinheiro: _forma == 'dinheiro', valor: _v, destino: _destino, prevista: _prevista, outroMes: (widget.mes ?? l.mes) != l.mes),
      ],
      botao: BotaoPrincipal(
        rotulo: _prevista != null ? 'Confirmar recebimento' : 'Lançar receita',
        carregando: _salvando,
        onPressed: perguntar || (parecida != null && _mesma == null) ? null : _salvar,
      ),
    );
  }
}
