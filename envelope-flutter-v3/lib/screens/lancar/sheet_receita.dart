import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/falas.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';
import 'lancar_previa.dart';

/// Receita: quem recebeu e para onde vai (orçamento do mês ou reserva).
class SheetReceita extends ConsumerStatefulWidget {
  const SheetReceita({super.key});

  @override
  ConsumerState<SheetReceita> createState() => _SheetReceitaState();
}

class _SheetReceitaState extends ConsumerState<SheetReceita> {
  final _valor = TextEditingController();
  final _descricao = TextEditingController();
  String _destino = 'mes';
  bool _salvando = false;

  /// Receita prevista que caiu (ex.: aluguel). Null = outra receita, nova.
  Map<String, dynamic>? _prevista;
  bool _outra = false;

  void _escolherPrevista(Map<String, dynamic>? e) => setState(() {
        _prevista = e;
        _outra = e == null;
        _destino = 'mes';
        if (e != null) {
          _valor.text =
              ReaisInputFormatter.normalizar(((e['valor'] as num?) ?? 0).toStringAsFixed(2).replaceAll('.', ','));
          _descricao.text = e['nome'] as String? ?? '';
        } else {
          _valor.clear();
          _descricao.clear();
        }
      });

  @override
  void dispose() {
    _valor.dispose();
    _descricao.dispose();
    super.dispose();
  }

  double get _v => parseMoeda(_valor.text);

  Future<void> _salvar() async {
    if (_v <= 0) return avisar('Informe o valor recebido.', erro: true);
    final p = perfilOuErro(ref);
    final mes = ref.read(mesAtualProvider);
    final desc = _descricao.text.trim().isEmpty ? 'Receita' : _descricao.text.trim();
    final quem = (p['nome'] as String? ?? '').split(' ').first; // quem está logado
    setState(() => _salvando = true);
    try {
      // Receita prevista que caiu: marca a prevista (não cria outra, nunca conta duas vezes).
      if (_prevista != null) {
        await ApiService.patch('/plano/entradas/${_prevista!['id']}', {'recebido': true, 'valor_recebido': _v});
      } else {
        await ApiService.post('/plano/entradas', {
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
      if (_destino == 'mes') {
        await ApiService.post('/transacoes/receita', {
          'valor': _v,
          'usuario_id': p['id'],
          'familia_id': p['familia_id'],
          'descricao': '$desc · $quem',
        });
        ref.invalidate(transacoesStreamProvider);
      }
      ref.invalidate(entradasMesProvider(mes));
      HapticFeedback.mediumImpact();
      falar(ref, falaDaReceita(_v, _destino));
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
    final previstas = l?.eventuaisAReceber ?? const <Map<String, dynamic>>[];
    // Com receita prevista em aberto, pergunta primeiro se é ela (evita lançar o aluguel duas vezes).
    final perguntar = previstas.isNotEmpty && _prevista == null && !_outra;

    return CascaSheet(
      filhos: [
        const TopoSheet(titulo: 'Registrar receita'),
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
              onChanged: (_) => setState(() {})),
          if (_prevista == null) ...[
            const SizedBox(height: NBSpacing.m),
            TextField(
              controller: _descricao,
              decoration: const InputDecoration(labelText: 'DESCRIÇÃO', hintText: 'Ex.: Serviço de pintura, venda'),
            ),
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
        if (l != null && _v > 0) ...[
          const SizedBox(height: NBSpacing.l),
          _destino == 'mes'
              ? PreviaImpacto(
                  titulo: 'Efeito desta receita',
                  linhas: [
                    (
                      rotulo: 'Vai sair da reserva até o salário',
                      agora: l.saiDaReservaAteOSalario,
                      depois: l.saiDaReservaAteOSalario - (_v < l.caixa.faltaNoMes ? _v : l.caixa.faltaNoMes),
                    ),
                  ],
                  nota: 'Entra no caixa do mês: ajuda a pagar as contas e reduz o que sai da reserva.',
                )
              : PreviaImpacto(
                  titulo: 'Efeito desta receita',
                  linhas: [
                    (
                      rotulo: 'Guardado na reserva neste mês',
                      agora: l.guardadoNaReserva,
                      depois: l.guardadoNaReserva + _v
                    )
                  ],
                  nota: 'Não muda o limite do mês. Ajuda a repor o que saiu da reserva.',
                ),
        ],
      ],
      botao: BotaoPrincipal(
        rotulo: _prevista != null ? 'Confirmar recebimento' : 'Lançar receita',
        carregando: _salvando,
        onPressed: perguntar ? null : _salvar,
      ),
    );
  }
}
