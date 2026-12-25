import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/falas_futuro.dart';
import '../../../core/futuro/futuro_base.dart';
import '../../../core/providers/plano_provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/aviso_fala.dart';
import '../../sheets/comum.dart';
import 'parcelas_tab.dart' show situacaoDoCompromisso;

/// Corrige ou tira uma parcela (ou assinatura) dos próximos meses.
class SheetParcela extends ConsumerStatefulWidget {
  const SheetParcela({super.key, required this.compromisso, required this.mesInicial});
  final Map<String, dynamic> compromisso;
  final String mesInicial;

  @override
  ConsumerState<SheetParcela> createState() => _SheetParcelaState();
}

class _SheetParcelaState extends ConsumerState<SheetParcela> {
  Map<String, dynamic> get c => widget.compromisso;
  late final _nome = TextEditingController(text: c['descricao'] as String?);
  late final _valor = TextEditingController(text: ((c['valor'] as num?) ?? 0).toStringAsFixed(2).replaceAll('.', ','));
  late final _total = TextEditingController(text: '${c['total_parcelas'] ?? ''}');
  bool _salvando = false;

  @override
  void dispose() {
    for (final x in [_nome, _valor, _total]) {
      x.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> get _original => {
        'descricao': c['descricao'],
        'valor': c['valor'],
        if (!ehAssinatura(c)) 'total_parcelas': c['total_parcelas'],
      };

  /// Grava, fecha a folha e avisa com Desfazer. A leitura fica no container do
  /// app: o Desfazer pode ser tocado com a tela já fechada.
  Future<void> _gravar(Future<void> Function() acao, Future<void> Function() volta, Map<String, dynamic>? depois) async {
    final app = ProviderScope.containerOf(context, listen: false);
    setState(() => _salvando = true);
    try {
      await acao();
      app.invalidate(compromissosCartaoProvider);
      if (mounted) Navigator.pop(context);
      avisarComo(reacaoDaParcela(c, depois, widget.mesInicial), desfazer: () async {
        try {
          await volta();
          app.invalidate(compromissosCartaoProvider);
        } catch (e) {
          avisar('Não consegui desfazer: ${mensagemErro(e)}', erro: true);
        }
      });
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _salvar() {
    final nome = _nome.text.trim(), valor = parseMoeda(_valor.text), total = int.tryParse(_total.text);
    final atual = (c['parcela_atual'] as num?)?.toInt() ?? 1, parcelada = !ehAssinatura(c);
    if (nome.isEmpty || valor <= 0) return avisar('Informe a descrição e o valor.', erro: true);
    if (parcelada && (total == null || total < atual)) return avisar('O total de parcelas precisa ser pelo menos $atual.', erro: true);
    final novo = {'descricao': nome, 'valor': valor, if (parcelada) 'total_parcelas': total};
    final rota = '/plano/cartao/${c['id']}';
    _gravar(() => ApiService.patch(rota, novo), () => ApiService.patch(rota, _original), {...c, ...novo});
  }

  void _excluir() => _gravar(
        () => ApiService.delete('/plano/cartao/${c['id']}'),
        () => ApiService.post('/plano/cartao/${c['id']}/restaurar', const {}),
        null,
      );

  @override
  Widget build(BuildContext context) {
    final parcelada = !ehAssinatura(c);
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: parcelada ? 'Editar parcela' : 'Editar assinatura', subtitulo: situacaoDoCompromisso(c, widget.mesInicial)),
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _valor, rotulo: 'Valor por mês'),
        const SizedBox(height: NBSpacing.l),
        TextField(controller: _nome, maxLength: 80, decoration: const InputDecoration(labelText: 'Descrição', counterText: '')),
        if (parcelada) ...[
          const SizedBox(height: NBSpacing.l),
          TextField(
            controller: _total,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Total de parcelas'),
          ),
        ],
        const SizedBox(height: NBSpacing.s),
        TextButton(
          onPressed: _salvando ? null : _excluir,
          child: const Text('Excluir dos próximos meses', style: TextStyle(color: NBColors.estouro)),
        ),
      ],
      botao: BotaoPrincipal(rotulo: 'Salvar', carregando: _salvando, onPressed: _salvar),
    );
  }
}
