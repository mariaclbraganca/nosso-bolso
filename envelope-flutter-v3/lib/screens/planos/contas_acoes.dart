import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/contas_lista.dart';
import '../../core/providers/contas_provider.dart';
import '../../core/providers/mes_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/financeiro_ext_service.dart';
import '../../core/services/notification_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../sheets/comum.dart';
import 'widgets/form_conta_sheet.dart';
import 'widgets/form_fixo_sheet.dart';
import 'sheet_pagamento_conta.dart';
import '../../ui/components/acima_do_teclado.dart';

/// Ações da aba Contas: pagar (tudo ou parte), fatura do cartão, excluir, nova conta.
class ContasAcoes {
  ContasAcoes._();

  static void recarregarBoletos(WidgetRef ref) {
    final mes = ref.read(mesAtualProvider);
    ref.invalidate(contasMesProvider(mes));
    ref.invalidate(resumoContasProvider(mes));
  }

  static Future<void> pagarBoleto(WidgetRef ref, Map<String, dynamic> conta, bool pago) async {
    final id = idMongo(conta);
    try {
      await FinanceiroExtService.marcarPaga(id, pago: pago);
      if (pago && conta['recorrente'] == true) await lancarProximo(conta);
      if (pago) NotificationService.cancelarAlertaConta((id.hashCode).abs() % 100000);
      recarregarBoletos(ref);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    }
  }

  static Future<void> lancarProximo(Map<String, dynamic> conta) async {
    final venc = DateTime.tryParse(conta['vencimento'] as String? ?? '');
    final familiaId = conta['familia_id'] as String?;
    if (venc == null || familiaId == null) return;
    final proxMes = DateTime(venc.year, venc.month + 1);
    final mes = '${proxMes.year}-${proxMes.month.toString().padLeft(2, '0')}';
    try {
      final existentes = await FinanceiroExtService.getContas(familiaId, mes: mes);
      final novo = proximoBoletoRecorrente(conta, existentes);
      if (novo == null) return;
      await FinanceiroExtService.criarConta(novo);
      avisar('Próximo ${conta['nome']} já lançado para ${novo['vencimento'].toString().substring(8)}/${novo['vencimento'].toString().substring(5, 7)}.');
    } catch (e) {
      avisar('Pago, mas não consegui lançar o próximo: ${mensagemErro(e)}', erro: true);
    }
  }

  /// Pagar um fixo gera a despesa no backend, que recusa se o saldo geral não cobre.
  static Future<void> pagarFixo(WidgetRef ref, String id, bool pago) async {
    if (!_emAndamento.add('fixo-$id')) return;
    try {
      await ApiService.patch('/fixos/$id', {'pago': pago});
      if (pago) NotificationService.cancelarAlertasFixo(id);
    } catch (e) {
      final msg = mensagemErro(e);
      if (msg.toLowerCase().contains('saldo')) {
        ref.geronimo('Sem saldo geral para pagar. Lance o resgate da reserva (ou a receita) antes.');
      } else {
        avisar(msg, erro: true);
      }
    } finally {
      _emAndamento.remove('fixo-$id');
    }
  }

  /// Cria a conta "Fatura <cartão>" do mês com o valor calculado e abre o pagamento.
  static Future<void> pagarFatura(BuildContext context, WidgetRef ref, String mes, Cartao cartao, double valor) async {
    final chave = 'fatura-${cartao.id}-$mes';
    if (!_emAndamento.add(chave)) return;
    try {
      final fam = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String?;
      final criada = await ApiService.post('/fixos/', {
        'nome': 'Fatura ${cartao.nome}',
        'valor': double.parse(valor.toStringAsFixed(2)),
        'mes': mes,
        'familia_id': fam,
        'dia_vencimento': cartao.diaVencimento,
        'recorrente': false,
      });
      if (context.mounted) await pagarParteDialogo(context, criada);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    } finally {
      _emAndamento.remove(chave);
    }
  }

  /// Pagamentos em andamento: o segundo toque enquanto o primeiro não terminou é ignorado.
  static final _emAndamento = <String>{};

  static Future<bool> confirmarExclusao(BuildContext context, String nome) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: NBColors.cartao,
          title: const Text('Excluir conta', style: TextStyle(color: NBColors.tinta)),
          content: Text('Deseja excluir "$nome"?', style: NBText.corpo),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Excluir', style: TextStyle(color: NBColors.estouro)),
            ),
          ],
        ),
      ) ??
      false;

  static Future<void> excluir(BuildContext context, WidgetRef ref, Map<String, dynamic> c) async {
    if (!await confirmarExclusao(context, c['nome'] as String? ?? '')) return;
    try {
      if (c['origem'] == 'fixo') {
        await ApiService.delete('/fixos/${c['id']}');
      } else {
        await FinanceiroExtService.deletarConta(idMongo(c));
        recarregarBoletos(ref);
      }
      avisar('Conta excluída.');
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
    }
  }

  static Future<void> abrir(BuildContext context, WidgetRef ref, Widget sheet) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NBColors.cartao,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => AcimaDoTeclado(child: sheet),
    );
    recarregarBoletos(ref);
  }

  /// Um botão só: conta mensal (só o dia) ou boleto (data e código de barras).
  static Future<void> novaConta(BuildContext context, WidgetRef ref) async {
    final tipo = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(padding: EdgeInsets.all(16), child: TopoSheet(titulo: 'Nova conta')),
            ListTile(
              leading: const Icon(Icons.event_repeat_rounded),
              title: const Text('Conta recorrente'),
              subtitle: const Text('Aluguel, Unimed, faculdade… só o dia do vencimento'),
              onTap: () => Navigator.pop(ctx, 'fixo'),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_rounded),
              title: const Text('Boleto avulso'),
              subtitle: const Text('Com data, categoria e código de barras ou PIX para copiar'),
              onTap: () => Navigator.pop(ctx, 'boleto'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (tipo == null || !context.mounted) return;
    await abrir(context, ref, tipo == 'fixo' ? const FormFixoSheet() : const FormContaSheet());
  }
}
