import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/plano/plano_mensal.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_mensal_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/theme/nb_theme.dart' show brl;
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../sheets/comum.dart';
import 'salvar_orcado.dart';

/// Mudanças do plano de um mês: cada uma é gravada na hora e pode ser desfeita.
class PlanoAcoes {
  PlanoAcoes(BuildContext context, this.mes) : c = ProviderScope.containerOf(context, listen: false);
  final ProviderContainer c;
  final String mes;

  /// Gravações em ordem: a segunda espera a primeira terminar.
  static Future<void> _fila = Future.value();

  Future<bool> tentar(Future<void> Function() f) {
    final r = _fila.then((_) async {
      try {
        await f();
        return true;
      } catch (e) {
        avisar(mensagemErro(e), erro: true);
        return false;
      }
    });
    _fila = r;
    return r;
  }

  String get familia => c.read(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';

  // ── Categorias ──────────────────────────────────────────────

  void _local(String id, double? valor, {bool tirar = false}) {
    final n = c.read(orcadoLocalProvider(mes).notifier);
    n.state = {for (final e in n.state.entries) if (e.key != id) e.key: e.value, if (!tirar) id: valor};
  }

  /// Orçado da categoria neste mês; null volta para a sugestão do rascunho.
  Future<bool> orcar(String id, double? valor) {
    _local(id, valor);
    return tentar(() async {
      try {
        if (valor == null) {
          await ApiService.delete('/orcamento/$mes/$id');
          recarregarOrcado(c, mes);
        } else {
          final falha = await salvarOrcadoDoMes(c, mes, {id: valor});
          if (falha != null) throw Exception(falha);
        }
        await c.read(orcadoGravadoProvider(mes).future);
      } finally {
        if (c.read(orcadoLocalProvider(mes))[id] == valor) _local(id, null, tirar: true);
      }
    });
  }

  Future<void> trocarCategoria(CategoriaPlano cat, double valor, {required bool rascunho}) async {
    if (!await orcar(cat.id, valor) || rascunho) return;
    avisar('${cat.nome}: de ${brl(cat.valor)} para ${brl(valor)}. Salvo.', desfazer: () => orcar(cat.id, cat.valor));
  }

  Future<void> tirarCategoria(CategoriaPlano cat) async {
    if (cat.estimativa > 0 && !await _estimar(cat.id, 0)) return;
    if (!await orcar(cat.id, 0)) return;
    avisar(
      cat.gasto > 0 ? '${cat.nome} já tem gasto: continua na lista, sem orçado.' : '${cat.nome} saiu de ${nomeMes(mes)}. O histórico fica.',
      desfazer: () async {
        if (cat.estimativa > 0) await _estimar(cat.id, cat.estimativa);
        await orcar(cat.id, cat.definido || cat.sugestao == null ? cat.valor : null);
      },
    );
  }

  Future<bool> _estimar(String id, double valor) =>
      tentar(() => ApiService.put('/orcamento/$mes/$id/estimativa', {'valor': valor}));

  /// Categoria que já existe entra neste mês (ou em todos).
  Future<bool> incluirExistente(CategoriaPlano cat, double valor, {required bool todosOsMeses}) async {
    if (!todosOsMeses) return orcar(cat.id, valor);
    final ok = await tentar(() async {
      await _segurarMesesAntes(cat.id, ((cat.env['valor_planejado'] as num?) ?? 0).toDouble());
      await ApiService.put('/envelopes/${cat.id}?familia_id=$familia', {'valor_planejado': valor});
    });
    return ok && await orcar(cat.id, valor);
  }

  Future<bool> criarCategoria(String nome, double valor, {required bool todosOsMeses, String emoji = '📦', String? noMes}) =>
      tentar(() async {
        final nova = await ApiService.post('/envelopes/', {
          'nome_envelope': nome,
          'valor_planejado': valor,
          'emoji': emoji,
          'natureza': 'consumo',
          'familia_id': familia,
          if (!todosOsMeses) 'temporaria_mes': noMes ?? mes,
        });
        if (todosOsMeses) await _segurarMesesAntes(nova['id'] as String, 0);
        c.invalidate(envelopesProvider);
      });

  bool jaTemTemporaria(String nome, String noMes) => (c.read(envelopesProvider).valueOrNull ?? const [])
      .any((e) => e['deleted_at'] == null && e['nome_envelope'] == nome && e['temporaria_mes'] == noMes);

  /// O valor de "todos os meses" vale daqui para a frente: o mês de hoje, se
  /// vem antes do planejado, continua com o que tinha.
  Future<void> _segurarMesesAntes(String id, double valorDeAntes) async {
    for (var m = mesDeHoje(); m.compareTo(mes) < 0; m = somarMeses(m, 1)) {
      final gravado = await c.read(orcadoGravadoProvider(m).future);
      if (gravado.containsKey(id)) continue;
      final falha = await salvarOrcadoDoMes(c, m, {id: valorDeAntes});
      if (falha != null) throw Exception(falha);
    }
  }

  /// Guarda o plano inteiro: o que é sugestão vira valor do mês. As categorias
  /// fora do plano ficam com zero, para não puxarem o valor de outros meses.
  Future<void> salvarPlano() async {
    await _fila;
    final plano = c.read(planoMensalProvider(mes)).valueOrNull;
    if (plano == null) return avisar('O plano ainda está carregando. Tente de novo.', erro: true);
    final ok = await tentar(() async {
      final falha = await salvarOrcadoDoMes(c, mes, {
        for (final cat in [...plano.categorias, ...plano.livres]) cat.id: cat.valor,
      });
      if (falha != null) throw Exception(falha);
      await ApiService.post('/api/v1/boletos/plano-salvo/$mes', {});
      c.invalidate(estadoPlanoProvider(mes));
    });
    if (ok) avisar('Plano de ${nomeMes(mes)} salvo. Você pode mudar quando quiser.');
  }
}
