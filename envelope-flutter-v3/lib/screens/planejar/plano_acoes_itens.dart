import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/providers/contas_provider.dart';
import '../../core/providers/plano_mensal_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/theme/nb_theme.dart' show brl;
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../sheets/comum.dart';
import 'plano_acoes.dart';

/// Contas, receitas e avisos de boleto do plano do mês.
extension PlanoAcoesItens on PlanoAcoes {
  // ── Contas ──────────────────────────────────────────────────

  void recarregarContas() {
    c.invalidate(estadoPlanoProvider(mes));
    c.invalidate(contasMesProvider(mes));
  }

  String _rota(Map<String, dynamic> conta) =>
      conta['origem'] == 'fixo' ? '/fixos/${conta['id']}' : '/api/v1/financeiro/contas-pagar/${idMongo(conta)}';

  Future<bool> editarConta(Map<String, dynamic> conta, Map<String, dynamic> dados) => tentar(() async {
        await ApiService.patch(_rota(conta), dados);
        recarregarContas();
      });

  Future<void> trocarConta(Map<String, dynamic> conta, double valor) async {
    final antes = (conta['valor'] as num).toDouble();
    if (!await editarConta(conta, {'valor': valor})) return;
    avisar('${conta['nome']}: de ${brl(antes)} para ${brl(valor)}. Salvo.', desfazer: () => editarConta(conta, {'valor': antes}));
  }

  Future<bool> criarConta(Map<String, dynamic> dados) => tentar(() async {
        await ApiService.post('/fixos/', {...dados, 'mes': mes, 'familia_id': familia});
        recarregarContas();
      });

  Future<void> tirarConta(Map<String, dynamic> conta) async {
    final fixo = conta['origem'] == 'fixo';
    final ok = await tentar(() async {
      await ApiService.delete(_rota(conta), params: {if (fixo) 'so_este_mes': 'true'});
      recarregarContas();
    });
    if (!ok) return;
    avisar('${conta['nome']} saiu de ${nomeMes(mes)}.', desfazer: () => tentar(() async {
          if (fixo) {
            await ApiService.post('${_rota(conta)}/restaurar', {});
          } else {
            await ApiService.post('/api/v1/financeiro/contas-pagar', {
              for (final k in const ['familia_id', 'nome', 'valor', 'vencimento', 'categoria', 'recorrente', 'observacao']) k: conta[k],
            });
          }
          recarregarContas();
        }));
  }

  // ── Receitas ────────────────────────────────────────────────

  void _recarregarReceitas() {
    c.invalidate(entradasMesProvider(mes));
    c.invalidate(entradasMesProvider(somarMeses(mes, -1)));
  }

  Future<bool> editarReceita(Map<String, dynamic> r, Map<String, dynamic> dados) => tentar(() async {
        await ApiService.patch('/plano/entradas/${r['id']}', dados);
        _recarregarReceitas();
      });

  /// Troca com aviso e "Desfazer" (devolve os campos como estavam).
  Future<void> mudarReceita(Map<String, dynamic> r, Map<String, dynamic> dados, String aviso) async {
    if (!await editarReceita(r, dados)) return;
    avisar(aviso, desfazer: () => editarReceita(r, {for (final k in dados.keys) k: r[k]}));
  }

  Future<bool> criarReceita(Map<String, dynamic> dados) => tentar(() async {
        await ApiService.post('/plano/entradas', {...dados, 'mes': mes, 'familia_id': familia});
        _recarregarReceitas();
      });

  Future<void> tirarReceita(Map<String, dynamic> r) async {
    final ok = await tentar(() async {
      await ApiService.delete('/plano/entradas/${r['id']}', params: {'so_este_mes': 'true'});
      _recarregarReceitas();
    });
    if (!ok) return;
    avisar('${r['nome']} saiu de ${nomeMes(mes)}.', desfazer: () => tentar(() async {
          await ApiService.post('/plano/entradas/${r['id']}/restaurar', {});
          _recarregarReceitas();
        }));
  }

  // ── Avisos de boleto ────────────────────────────────────────

  Future<void> descartarAviso(Map<String, dynamic> a) async {
    Future<bool> mandar(bool voltar) => tentar(() async {
          await ApiService.post('/api/v1/boletos/avisos/${a['id']}/descartar?voltar=$voltar', {});
          c.invalidate(estadoPlanoProvider(mes));
        });
    if (!await mandar(false)) return;
    avisar(
      a['tipo'] == 'pago' ? 'Descartado. Nenhuma conta recebeu baixa.' : 'Descartado. Não pague sem conferir com quem emitiu.',
      desfazer: () => mandar(true),
    );
  }

  /// Devolve o mês onde a conta ficou, ou null se não deu certo.
  Future<String?> resolverAviso(Map<String, dynamic> a, Map<String, dynamic> dados) async {
    String? onde;
    await tentar(() async {
      final r = await ApiService.post('/api/v1/boletos/avisos/${a['id']}/resolver', dados);
      onde = r['mes'] as String;
      recarregarContas();
      c.invalidate(contasMesProvider(onde!));
      c.invalidate(estadoPlanoProvider(onde!));
    });
    return onde;
  }
}
