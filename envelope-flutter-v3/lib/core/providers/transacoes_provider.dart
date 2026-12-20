import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'usuarios_provider.dart';
import '../constants.dart';
import './envelopes_provider.dart';
import './mes_provider.dart';
import '../services/api_service.dart';

/// Provedor de transações em Tempo Real com isolamento por família
final transacoesStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final perfil = ref.watch(perfilUsuarioLogadoProvider).asData?.value;
  if (perfil == null || perfil['familia_id'] == null) return const Stream.empty();

  return supabase
      .from('transacoes')
      .stream(primaryKey: ['id'])
      .eq('familia_id', perfil['familia_id'])
      .order('data', ascending: false)
      .map(semRepetidas);
});

/// Uma linha por id. Ao reabrir o stream logo após um lançamento, o aviso de
/// INSERT do Realtime pode chegar depois da leitura inicial que já trouxe a
/// linha — sem isto a compra aparece (e conta) duas vezes.
List<Map<String, dynamic>> semRepetidas(List<Map<String, dynamic>> rows) {
  final vistos = <Object?>{};
  return [for (final r in rows) if (vistos.add(r['id'])) r];
}

/// Transações filtradas pelo mês selecionado + detalhes resolvidos
/// Admin vê todas; membro vê apenas as com visivel_apenas_admin = false
final transacoesComDetalhesProvider = Provider<List<Map<String, dynamic>>>((ref) {
  final transacoes = ref.watch(transacoesStreamProvider).valueOrNull ?? [];
  final envelopes = ref.watch(envelopesProvider).valueOrNull ?? [];
  final usuarios = ref.watch(listaUsuariosProvider).valueOrNull ?? [];
  final mesSelecionado = ref.watch(mesAtualProvider); // 'yyyy-MM'
  final perfil = ref.watch(perfilUsuarioLogadoProvider).asData?.value;
  final isAdmin = perfil?['role'] == 'admin';

  return transacoes.where((t) {
    if (t['deleted_at'] != null) return false;
    if (!isAdmin && t['visivel_apenas_admin'] == true) return false;
    // Filtrar pelo mês selecionado
    final data = t['data']?.toString() ?? t['created_at']?.toString() ?? '';
    if (data.length >= 7) {
      return data.substring(0, 7) == mesSelecionado;
    }
    return false;
  }).map((t) {
    final env = envelopes.firstWhere((e) => e['id'] == t['envelope_id'], orElse: () => {});
    final usr = usuarios.firstWhere((u) => u['id'] == t['usuario_id'], orElse: () => {});

    return {
      ...t,
      'usuarios': {'nome': usr['nome'] ?? '?'},
      'envelopes': {
        'nome_envelope': env['nome_envelope'] ?? 'Sem envelope',
        'emoji': env['emoji'] ?? '💰'
      },
    };
  }).toList();
});

/// Gastos do mês por envelope_id (somente despesas reais confirmadas no período)
final gastosPorEnvelopeNoMesProvider = Provider<Map<String, double>>((ref) {
  final transacoes = ref.watch(transacoesComDetalhesProvider);
  final mapa = <String, double>{};
  for (final t in transacoes) {
    if (t['tipo'] == 'despesa' && t['envelope_id'] != null) {
      final envId = t['envelope_id'] as String;
      final valor = (t['valor'] as num?)?.toDouble() ?? 0.0;
      mapa[envId] = (mapa[envId] ?? 0.0) + valor;
    }
  }
  return mapa;
});

/// Record para estatísticas rápidas
class MesStats {
  final double totalReceita;
  final double totalDespesa;
  final double totalAbastecido;
  final double saldo;
  MesStats({this.totalReceita = 0, this.totalDespesa = 0, this.totalAbastecido = 0, this.saldo = 0});
}

/// Provider para estatísticas de um mês específico (SPEC-09)
final statsPorMesProvider = Provider.family<MesStats, String>((ref, mes) {
  final transacoes = ref.watch(transacoesStreamProvider).valueOrNull ?? [];

  double rec = 0;
  double desp = 0;
  double abast = 0;
  double contas = 0; // contas fixas pagas no mês (a fatura do cartão não entra: o gasto dela já está nos envelopes)

  for (var t in transacoes) {
    if (t['deleted_at'] != null) continue;
    final data = t['data']?.toString() ?? t['created_at']?.toString() ?? '';
    if (data.startsWith(mes)) {
      final val = (t['valor'] as num?)?.toDouble() ?? 0.0;
      if (t['tipo'] == 'receita') rec += val;
      if (t['tipo'] == 'despesa') desp += val;
      if (t['tipo'] == 'abastecimento') abast += val;
      if (t['tipo'] == 'despesa_fixa' && !(t['descricao']?.toString().trim().toLowerCase().startsWith('fatura') ?? false)) {
        contas += val;
      }
    }
  }

  // Mesmo resultado do fechamento: receitas − gastos nos envelopes − contas pagas.
  return MesStats(totalReceita: rec, totalDespesa: desp + contas, totalAbastecido: abast, saldo: rec - desp - contas);
});

/// Provedor para Paginação Infinita via API FastAPI (SPEC-12)
class PagedTransacoesNotifier extends AsyncNotifier<List<Map<String, dynamic>>> {
  int _currentPage = 1;
  static const int _limit = 20;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  @override
  FutureOr<List<Map<String, dynamic>>> build() async {
    _currentPage = 1;
    return _fetchPage(1);
  }

  Future<List<Map<String, dynamic>>> _fetchPage(int page) async {
    final perfil = ref.read(perfilUsuarioLogadoProvider).asData?.value;
    if (perfil == null || perfil['familia_id'] == null) return [];

    final result = await ApiService.get(
      '/transacoes/extrato', 
      perfil['familia_id'], 
      params: {
        'page': page.toString(),
        'limit': _limit.toString(),
      }
    );
    
    final List<Map<String, dynamic>> items = List<Map<String, dynamic>>.from(result);
    if (items.length < _limit) _hasMore = false;
    return items;
  }

  Future<void> fetchNextPage() async {
    if (state.isLoading || !_hasMore) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      _currentPage++;
      final nextItems = await _fetchPage(_currentPage);
      return [...state.value ?? [], ...nextItems];
    });
  }
}

final pagedTransacoesProvider = AsyncNotifierProvider<PagedTransacoesNotifier, List<Map<String, dynamic>>>(
  () => PagedTransacoesNotifier(),
);

/// Total de gastos fixos pagos para um determinado mês (yyyy-MM)
final fixosPagosPorMesProvider = FutureProvider.autoDispose.family<double, String>((ref, mes) async {
  final perfil = ref.watch(perfilUsuarioLogadoProvider).asData?.value;
  if (perfil == null || perfil['familia_id'] == null) return 0;
  try {
    final fixos = await ApiService.get('/fixos', perfil['familia_id'], params: {'mes': mes});
    return fixos
        .where((f) => f['pago'] == true)
        .fold<double>(0, (sum, f) => sum + (f['valor'] as num).toDouble());
  } catch (_) {
    return 0;
  }
});
