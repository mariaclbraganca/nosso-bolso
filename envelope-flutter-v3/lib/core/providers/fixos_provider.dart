import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'usuarios_provider.dart';
import '../constants.dart';
import '../plano/contas_proximas.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import 'mes_provider.dart';
import 'envelopes_provider.dart';

/// Stream bruto — todos os fixos da família (necessário pois .stream() aceita só 1 .eq()).
final fixosStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final perfil = ref.watch(perfilUsuarioLogadoProvider).valueOrNull;
  if (perfil == null || perfil['familia_id'] == null) return const Stream.empty();

  return supabase
      .from('gastos_fixos')
      .stream(primaryKey: ['id'])
      .eq('familia_id', perfil['familia_id'])
      .order('nome');
});

/// As contas recorrentes do mês nascem no backend: `GET /fixos/?mes=` copia as
/// recorrentes do mês anterior que ainda não existem. O stream só lê a tabela,
/// então pedimos uma vez por mês aberto (do mês corrente em diante, para não
/// criar contas em meses passados). O stream recebe as novas pelo Realtime.
final _replicarFixosProvider = FutureProvider.family<void, String>((ref, mes) async {
  final fam = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String?;
  final agora = DateTime.now();
  final mesCorrente = '${agora.year}-${agora.month.toString().padLeft(2, '0')}';
  if (fam == null || mes.compareTo(mesCorrente) < 0) return;
  try {
    await ApiService.get('/fixos/', fam, params: {'mes': mes});
  } catch (_) {/* sem rede: tenta de novo na próxima abertura */}
});

/// Fixos filtrados pelo mês selecionado — use este na tela e nos cálculos.
final fixosMesAtualProvider = Provider<List<Map<String, dynamic>>>((ref) {
  final todos = ref.watch(fixosStreamProvider).valueOrNull ?? [];
  final mes   = ref.watch(mesAtualProvider);
  ref.watch(_replicarFixosProvider(mes));
  final fixosMes = todos.where((f) => f['mes'] == mes && f['deleted_at'] == null).toList();

  // Agenda notificações sempre que a lista muda (idempotente por ID)
  NotificationService.agendarAlertasFixos(fixosMes, mes);

  return fixosMes;
});

/// Contas mensais de um mês qualquer (o Planejar olha o mês seguinte sem
/// trocar o mês do app).
final fixosDoMesProvider = Provider.family<List<Map<String, dynamic>>, String>((ref, mes) {
  ref.watch(_replicarFixosProvider(mes));
  return [
    for (final f in ref.watch(fixosStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[])
      if (f['mes'] == mes && f['deleted_at'] == null) f,
  ];
});

/// Contas em aberto que vencem nos próximos 7 dias a partir de hoje. No fim do
/// mês olha também o mês seguinte, e agenda os avisos dele.
final contasProximasProvider = Provider<List<ContaProxima>>((ref) {
  final hoje = DateTime.now(), fim = DateTime(hoje.year, hoje.month, hoje.day + diasDeAviso);
  final contas = [...ref.watch(fixosDoMesProvider(mesDoDia(hoje)))];
  if (fim.month != hoje.month) {
    final seguinte = ref.watch(fixosDoMesProvider(mesDoDia(fim)));
    NotificationService.agendarAlertasFixos(seguinte, mesDoDia(fim));
    contas.addAll(seguinte);
  }
  return contasProximas(contas, hoje);
});

/// Total reservado = soma dos fixos PENDENTES do mês atual (pago=false)
final totalReservadoProvider = Provider<double>((ref) {
  final fixos = ref.watch(fixosMesAtualProvider);
  double total = 0;
  for (var f in fixos) {
    if (f['pago'] != true) {
      total += (f['valor'] as num).toDouble();
    }
  }
  return total;
});

/// Saldo livre para distribuir em envelopes = saldo_geral atual − fixos pendentes.
/// `saldo_geral` (fonte de verdade) já desconta fixos PAGOS; aqui subtraímos os
/// fixos ainda NÃO pagos como reserva ("quanto posso distribuir sem furar as contas").
final saldoLivreProvider = Provider<double>((ref) {
  final saldoGeral = ref.watch(saldoGeralProvider).valueOrNull ?? 0;
  final reservado  = ref.watch(totalReservadoProvider); // fixos pendentes do mês
  return saldoGeral - reservado;
});
