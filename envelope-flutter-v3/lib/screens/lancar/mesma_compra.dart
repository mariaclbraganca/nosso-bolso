import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/compra_parecida.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';

/// Liga o aviso ou o cupom ao lançamento que já existe (trocado nos testes).
final ligarCompraProvider = Provider<Future<bool> Function(String compraId, String transacaoId)>((ref) => (compra, transacao) async =>
    (await ApiService.post('/api/v1/compras/$compra/ja-lancada', {'transacao_id': transacao}))['valor_corrigido'] == true);

enum RespostaCompra { lancar, jaLancada, conferir }

/// Antes de gravar: se já existe uma compra parecida, pergunta. Se não, segue
/// direto, sem nenhum toque a mais. O app nunca apaga nem descarta sozinho.
Future<RespostaCompra> conferirRepetida(BuildContext context, WidgetRef ref,
    {required double valor, required DateTime dia, required String descricao, Map<String, dynamic>? captura}) async {
  if (captura != null) valor = (captura['valor_total'] as num).toDouble(); // o servidor usa o do aviso
  final eu = ref.read(perfilUsuarioLogadoProvider).valueOrNull;
  final t = compraParecida(ref.read(transacoesStreamProvider).valueOrNull ?? const [],
      valor: valor, dia: dia, descricao: descricao, admin: eu?['role'] == 'admin', aviso: captura != null);
  if (t == null) return RespostaCompra.lancar;
  final pessoa = (ref.read(listaUsuariosProvider).valueOrNull ?? const <Map<String, dynamic>>[]).where((u) => u['id'] == t['usuario_id']).firstOrNull;
  final categoria = (ref.read(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[]).where((e) => e['id'] == t['envelope_id']).firstOrNull;
  final quem = t['usuario_id'] == eu?['id'] ? 'Você' : '${pessoa?['nome'] ?? 'Alguém da casa'}'.split(' ').first;
  final corrige = captura != null && t['origem_ref'] == null && (valor - (t['valor'] as num)).abs() >= 0.005 && (valor - (t['valor'] as num)).abs() < 1;
  final r = await showDialog<RespostaCompra>(
    context: context,
    builder: (_) => MesmaCompra(
      quem: quem,
      compra: t,
      categoria: categoria?['nome_envelope'] as String?,
      valorCerto: corrige ? valor : null,
    ),
  );
  if (r != RespostaCompra.jaLancada) return r ?? RespostaCompra.conferir;
  if (captura == null) {
    avisar('Certo. Não lancei de novo.');
    return RespostaCompra.jaLancada;
  }
  final corrigiu = await ref.read(ligarCompraProvider)(captura['compra_id'] as String, t['id'] as String);
  avisar(corrigiu ? 'Certo. Não lancei de novo e corrigi para ${brl(valor)}.' : 'Certo. Não lancei de novo.');
  return RespostaCompra.jaLancada;
}

class MesmaCompra extends StatelessWidget {
  const MesmaCompra({super.key, required this.quem, required this.compra, this.categoria, this.valorCerto});
  final String quem;
  final Map<String, dynamic> compra;
  final String? categoria;

  /// Valor do cartão ou do papel, quando o lançado está sem os centavos.
  final double? valorCerto;

  @override
  Widget build(BuildContext context) {
    final d = '${compra['data']}', nome = '${compra['descricao'] ?? ''}'.trim();
    void sair(RespostaCompra r) => Navigator.pop(context, r);
    return Dialog(
      backgroundColor: NBColors.cartao,
      insetPadding: const EdgeInsets.all(NBSpacing.margemTela),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(NBSpacing.l),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('É a mesma compra?', style: NBText.secao),
          const SizedBox(height: NBSpacing.s),
          Text('$quem já lançou:', style: NBText.corpo),
          const SizedBox(height: NBSpacing.s),
          Text('${brl(compra['valor'] as num)} em ${d.substring(8, 10)}/${d.substring(5, 7)}', style: NBText.valorCartao),
          Text([if (nome.isNotEmpty) nome, if (categoria != null) categoria!].join(' · '), style: NBText.corpo),
          if (valorCerto != null) ...[
            const SizedBox(height: NBSpacing.s),
            Text('Se for a mesma, corrijo para ${brl(valorCerto!)}.', style: NBText.corpo),
          ],
          const SizedBox(height: NBSpacing.l),
          BotaoPrincipal(rotulo: 'É a mesma', onPressed: () => sair(RespostaCompra.jaLancada)),
          const SizedBox(height: NBSpacing.s),
          BotaoSecundario(rotulo: 'É outra, pode lançar', onPressed: () => sair(RespostaCompra.lancar)),
          TextButton(onPressed: () => sair(RespostaCompra.conferir), child: const Text('Voltar e conferir')),
        ]),
      ),
    );
  }
}
