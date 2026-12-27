import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'espera_comprovante.dart';
import '../../core/plano/plano_mes.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/comprovante_service.dart';
import '../../core/services/gemini_decision_service.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';
import 'contas_acoes.dart';

double _falta(Map<String, dynamic> c) => ((c['valor'] as num?)?.toDouble() ?? 0) - CaixaDoMes.pagoDe(c);
final _emAndamento = <String>{};

/// Tocar numa conta pendente: pagar tudo, pagar uma parte ou ler o comprovante.
Future<void> abrirPagamentoConta(BuildContext context, WidgetRef ref, Map<String, dynamic> c) async {
  final fixo = c['origem'] == 'fixo';
  final opcao = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TopoSheet(titulo: c['nome'] as String? ?? 'Conta', subtitulo: 'Falta pagar ${brl(_falta(c))}'),
        ),
        ListTile(
          leading: const Icon(Icons.check_circle_outline_rounded, color: NBColors.verde),
          title: Text('Paguei o valor todo (${brl(_falta(c))})'),
          onTap: () => Navigator.pop(ctx, 'tudo'),
        ),
        if (fixo)
          ListTile(
            leading: const Icon(Icons.pie_chart_outline_rounded),
            title: const Text('Paguei uma parte'),
            onTap: () => Navigator.pop(ctx, 'parte'),
          ),
        ListTile(
          leading: const Icon(Icons.document_scanner_outlined, color: NBColors.reserva),
          title: const Text('Ler o comprovante'),
          subtitle: const Text('Foto ou print do Pix/boleto: confere o valor e guarda o arquivo'),
          onTap: () => Navigator.pop(ctx, 'comprovante'),
        ),
        const SizedBox(height: 12),
      ]),
    ),
  );
  if (!context.mounted || opcao == null) return;
  if (opcao == 'tudo') return _pagar(ref, c, _falta(c));
  if (opcao == 'parte') return pagarParteDialogo(context, c);
  await lerComprovante(context, ref, [c], fixa: c);
}

/// Paga [valor] da conta: tudo marca paga; menos que o que falta é pagamento parcial.
Future<void> _pagar(WidgetRef ref, Map<String, dynamic> c, double valor) async {
  if (c['origem'] != 'fixo') return ContasAcoes.pagarBoleto(ref, c, true);
  if (valor >= _falta(c) - 0.005) return ContasAcoes.pagarFixo(ref, c['id'] as String, true);
  await _registrarParte(c, valor);
}

Future<void> _registrarParte(Map<String, dynamic> c, double valor) async {
  final chave = 'parte-${c['id']}';
  if (!_emAndamento.add(chave)) return;
  try {
    await pagarParteDaConta(c['id'] as String, valor);
    avisar('Pagamento de ${brl(valor)} registrado.');
  } catch (e) {
    avisar(mensagemErro(e), erro: true);
  } finally {
    _emAndamento.remove(chave);
  }
}

/// Paga só uma parte da conta (ex.: fatura paga em etapas).
Future<void> pagarParteDialogo(BuildContext context, Map<String, dynamic> c) async {
  final falta = _falta(c);
  final ctrl = TextEditingController();
  final valor = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: NBColors.cartao,
      title: Text('Pagar parte · ${c['nome']}', style: const TextStyle(color: NBColors.tinta)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Falta pagar ${brl(falta)}', style: NBText.legenda),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Valor pago agora', prefixText: 'R\$ '),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(ctx, parseMoeda(ctrl.text)), child: const Text('Registrar pagamento')),
      ],
    ),
  );
  ctrl.dispose();
  if (valor == null || valor <= 0) return;
  if (valor > falta + 0.005) return avisar('O valor passa do que falta pagar (${brl(falta)}).', erro: true);
  await _registrarParte(c, valor);
}

/// Lê um comprovante e dá baixa na conta. Com [fixa], a conta já é sabida;
/// sem ela, o Gemini Decision 2 escolhe entre as [pendentes] e o usuário confirma.
Future<void> lerComprovante(BuildContext context, WidgetRef ref, List<Map<String, dynamic>> pendentes,
    {Map<String, dynamic>? fixa}) async {
  final arq = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1280);
  if (arq == null || !context.mounted) return;
  final bytes = await arq.readAsBytes();
  final mime = arq.mimeType ?? (arq.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
  final lido = await esperarLeitura(context, _lerEEscolher(bytes, mime, pendentes, fixa));
  if (!context.mounted) return;
  if (lido == null) {
    avisar(fixa != null ? 'O comprovante não foi lido. Informe o valor.' : 'O comprovante não foi lido. Toque na conta para registrar o pagamento.');
    if (fixa != null) await pagarParteDialogo(context, fixa);
    return;
  }
  final (dados, escolha) = lido;
  final conta = await _confirmar(context, dados, escolha, pendentes);
  if (conta == null || !context.mounted) return;
  final fam = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';
  final guardou = await ComprovanteService.guardar(bytes, mime, fam, conta);
  if (!guardou) avisar('Pagamento registrado, mas o arquivo do comprovante não foi guardado.');
  final valor = dados.valor > _falta(conta) ? _falta(conta) : dados.valor;
  await _pagar(ref, conta, valor);
}

Future<(DadosComprovante, ContaDoComprovante?)?> _lerEEscolher(
    Uint8List bytes, String mime, List<Map<String, dynamic>> pendentes, Map<String, dynamic>? fixa) async {
  final dados = await ComprovanteService.ler(bytes, mime);
  if (dados == null) return null;
  return (dados, fixa != null ? (conta: fixa, confianca: 1.0, porIa: false) : await ComprovanteService.escolherConta(dados, pendentes));
}

/// "Comprovante de R$ X para Fulano → Conta Y". Devolve a conta confirmada.
Future<Map<String, dynamic>?> _confirmar(BuildContext context, DadosComprovante d, ContaDoComprovante? e,
    List<Map<String, dynamic>> pendentes) async {
  Map<String, dynamic>? conta = e?.conta;
  final duvida = e == null || e.confianca < GeminiDecisionService.certezaParaAgir;
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        backgroundColor: NBColors.cartao,
        title: const Text('Comprovante lido', style: TextStyle(color: NBColors.tinta)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${brl(d.valor)}${d.favorecido.isEmpty ? '' : ' para ${d.favorecido}'}'
              '${d.data == null || d.data!.length < 10 ? '' : ' em ${d.data!.substring(8, 10)}/${d.data!.substring(5, 7)}'}',
              style: NBText.rotulo),
          const SizedBox(height: 12),
          Text(duvida ? 'Confira a conta:' : 'Conta paga:', style: NBText.legenda),
          DropdownButton<Map<String, dynamic>>(
            isExpanded: true,
            value: conta,
            hint: const Text('Escolha a conta'),
            items: [
              for (final c in pendentes)
                DropdownMenuItem(value: c, child: Text('${c['nome']} · falta ${brl(_falta(c))}', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => set(() => conta = v),
          ),
          if (conta != null && (d.valor - _falta(conta!)).abs() > 0.01)
            Text(d.valor < _falta(conta!) ? 'Valor menor: fica registrado como pagamento parcial.' : 'Valor maior que o que falta: baixa só o que falta.',
                style: NBText.legenda.copyWith(color: NBColors.ambarTexto)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: conta == null ? null : () => Navigator.pop(ctx, conta), child: const Text('Dar baixa')),
        ],
      ),
    ),
  );
}
