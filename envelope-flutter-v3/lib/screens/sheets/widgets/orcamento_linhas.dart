import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/envelopes_provider.dart';
import '../../../core/providers/mes_provider.dart';
import '../../../core/providers/orcamento_mes_provider.dart';
import '../../../core/services/api_service.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../comum.dart';
import '../../../core/plano/plano_mes.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import 'planejado_real.dart';

/// Envelopes sem valor planejado: escolher um para dar valor ('_novo' = criar).
Future<String?> escolherEnvelopeInativo(BuildContext context, List<Map<String, dynamic>> inativos) =>
    showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          const TopoSheet(titulo: 'Adicionar categoria', subtitulo: 'Categorias sem valor planejado neste mês.'),
          const SizedBox(height: 8),
          for (final e in inativos)
            ListTile(
              leading: Text(e['emoji'] as String? ?? '📦', style: const TextStyle(fontSize: 22)),
              title: Text(e['nome_envelope'] as String? ?? ''),
              onTap: () => Navigator.pop(ctx, e['id'] as String),
            ),
          ListTile(
            leading: const Icon(Icons.add_rounded, color: NBColors.verde),
            title: const Text('Criar categoria nova', style: TextStyle(color: NBColors.verde)),
            onTap: () => Navigator.pop(ctx, '_novo'),
          ),
        ]),
      ),
    );

/// Um envelope no orçamento: nome, média de 3 meses e o campo do orçado.
class LinhaOrcamentoEnvelope extends StatelessWidget {
  const LinhaOrcamentoEnvelope({super.key, required this.env, required this.ctrl, required this.media, required this.onChanged});
  final Map<String, dynamic> env;
  final TextEditingController ctrl;
  final double media;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.s),
        child: Row(children: [
          Text(env['emoji'] as String? ?? '📦', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: NBSpacing.s),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(env['nome_envelope'] as String? ?? '', style: NBText.corpo, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (media > 0) ...[
                Text('Média 3 meses: ${brl(media)}', style: NBText.legenda.copyWith(fontSize: 12)),
                ChipMedia(planejado: parseMoeda(ctrl.text), media: media),
              ],
            ]),
          ),
          SizedBox(
            width: 140,
            child: TextField(
              controller: ctrl,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [ReaisInputFormatter()],
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(prefixText: 'R\$ ', hintText: '0,00', isDense: true),
            ),
          ),
        ]),
      );
}

/// Vale-alimentação no orçamento: orçamento próprio, fora do salário.
class CartaoVaOrcamento extends StatelessWidget {
  const CartaoVaOrcamento({super.key, required this.limite});
  final LimiteMes limite;

  @override
  Widget build(BuildContext context) => CartaoNB(
        child: Row(children: [
          const Text('💳', style: TextStyle(fontSize: 22)),
          const SizedBox(width: NBSpacing.s),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Vale-alimentação', style: NBText.rotulo),
              Text('Orçamento próprio, fora do salário: ${brl(limite.vaMensal)} + sobra do mês anterior', style: NBText.legenda),
            ]),
          ),
          Text(brl(limite.limiteVa), style: NBText.valorCartao.copyWith(fontSize: 18)),
        ]),
      );
}

/// Copia o orçado do mês anterior para o mês atual (o backend não sobrescreve
/// o que já foi ajustado). True se deu certo.
Future<bool> montarOrcamentoDoAnterior(WidgetRef ref) async {
  final mes = ref.read(mesAtualProvider);
  try {
    final r = await ApiService.post('/orcamento/$mes/montar', {});
    ref.invalidate(orcamentoMesProvider(mes));
    avisar(r['criados'] == 0
        ? 'O orçado de ${nomeMes(mes)} já estava montado.'
        : 'Orçado de ${nomeMes(mes)} montado a partir de ${nomeMes(somarMeses(mes, -1))}.');
    return true;
  } catch (e) {
    avisar(mensagemErro(e), erro: true);
    return false;
  }
}

/// Grava o orçado do mês (só deste mês). Devolve a mensagem de erro ou null.
Future<String?> salvarOrcamentoDoMes(WidgetRef ref, String mes, Map<String, double> itens) async {
  String? falha;
  try {
    await ApiService.put('/orcamento/$mes', {
      'itens': [for (final e in itens.entries) {'envelope_id': e.key, 'valor_planejado': e.value}],
    });
  } catch (e) {
    debugPrint('[Orçamento] $mes ${itens.length} categorias: $e');
    falha = mensagemErro(e);
  }
  ref.invalidate(orcamentoMesProvider(mes));
  ref.invalidate(envelopesProvider);
  return falha;
}
