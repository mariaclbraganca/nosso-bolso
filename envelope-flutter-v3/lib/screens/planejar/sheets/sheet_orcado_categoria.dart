import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/envelopes_provider.dart';
import '../../../core/providers/mes_provider.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../salvar_orcado.dart';
import '../widgets/linha_plano.dart' show textoDoValor;

/// Orçado de uma categoria no mês (botão "Orçamento" do detalhe dela).
class SheetOrcadoCategoria extends ConsumerStatefulWidget {
  const SheetOrcadoCategoria({super.key, required this.envelopeId});
  final String envelopeId;

  @override
  ConsumerState<SheetOrcadoCategoria> createState() => _SheetOrcadoCategoriaState();
}

class _SheetOrcadoCategoriaState extends ConsumerState<SheetOrcadoCategoria> {
  late final _env = ref.read(envelopesViseisProvider).where((e) => e['id'] == widget.envelopeId).firstOrNull ?? const {};
  late final _antes = ((_env['valor_planejado'] as num?) ?? 0).toDouble();
  late final _valor = TextEditingController(text: textoDoValor(_antes));
  bool _salvando = false;

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final c = ProviderScope.containerOf(context, listen: false), mes = ref.read(mesAtualProvider), v = parseMoeda(_valor.text);
    setState(() => _salvando = true);
    final falha = await salvarOrcadoDoMes(c, mes, {widget.envelopeId: v});
    if (!mounted) return;
    setState(() => _salvando = false);
    if (falha != null) return avisar(falha, erro: true);
    Navigator.pop(context, true);
    avisar('${_env['nome_envelope']}: de ${brl(_antes)} para ${brl(v)}. Salvo.',
        desfazer: () => salvarOrcadoDoMes(c, mes, {widget.envelopeId: _antes}));
  }

  @override
  Widget build(BuildContext context) => CascaSheet(
        filhos: [
          TopoSheet(titulo: 'Orçado de ${_env['nome_envelope'] ?? 'categoria'}', subtitulo: 'Vale só para ${nomeMes(ref.watch(mesAtualProvider))}.'),
          const SizedBox(height: NBSpacing.l),
          CampoValor(controller: _valor, rotulo: 'ORÇADO NO MÊS'),
        ],
        botao: BotaoPrincipal(rotulo: 'Salvar', carregando: _salvando, onPressed: _salvar),
      );
}
