import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/horarios.dart';
import '../plano/contas_proximas.dart' show ContaProxima, mesDoDia;
import '../plano/fatura_cartao.dart';
import '../plano/relatorio_semana.dart';
import '../plano/ritmo_gastos.dart';
import '../reuniao/reuniao.dart';
import '../services/alarme_reuniao.dart';
import 'casa_provider.dart' show GuardadoNotifier;
import 'envelopes_provider.dart';
import 'fixos_provider.dart';
import 'plano_mensal_provider.dart';
import 'plano_provider.dart';
import 'relogio_provider.dart';
import 'transacoes_provider.dart';

export '../plano/relatorio_semana.dart';
export '../reuniao/ideias_reuniao.dart';
export '../reuniao/quando_reuniao.dart';
export '../reuniao/reuniao.dart';

class ReuniaoNotifier extends GuardadoNotifier<Reuniao> {
  @override
  String get nome => 'reuniao';
  @override
  Reuniao get vazio => const Reuniao({});
  @override
  Reuniao ler(Object json) => Reuniao((json as Map).cast<String, dynamic>());
  @override
  Object escrever(Reuniao v) => v.m;
  @override
  Future<Object> buscar() => api.reuniao();
  Reuniao get _r => state.valueOrNull ?? vazio;

  Future<void> guardar(Combinado c) => mudar(_r.comCombinado(c), () => api.mudarReuniao('PUT', '/combinados/${c.chave}', c.envio));
  Future<void> tirar(Combinado c) => mudar(_r.semCombinado(c.chave), () => api.mudarReuniao('DELETE', '/combinados/${c.chave}'));
  Future<void> mostrarMinhaSemana(bool sim) =>
      mudar(_r.com({'eu': {...?(_r.m['eu'] as Map?), 'mostra': sim}}), () => api.mudarReuniao('PUT', '/mostrar', {'sim': sim}));
  Future<void> mudarHora(int hora) => mudar(_r.com({'hora': hora}), () => api.mudarReuniao('PATCH', '', {'hora': hora}));

  /// [em] null pula a semana.
  Future<void> remarcar(DateTime domingo, DateTime? em) {
    final quando = em == null ? '' : '${chaveDia(em)}T${em.hour.toString().padLeft(2, '0')}';
    return mudar(_r.com({'mudou': {'domingo': chaveDia(domingo), 'em': quando}}), () => api.mudarReuniao('PATCH', '', {'pular': chaveDia(domingo), 'em': quando}));
  }

  /// O retrato de hoje, para comparar nos próximos domingos.
  Future<void> guardarSemana(DateTime dia, RelatorioSemana d) async {
    await api.mudarReuniao('PUT', '/semanas/${chaveDia(dia)}', {'gasto': d.gastoDaSemana, 'fecha': d.fecha, 'combinado': d.combinado});
    await atualizar();
  }
}

final reuniaoProvider = AsyncNotifierProvider<ReuniaoNotifier, Reuniao>(ReuniaoNotifier.new);

/// O mesmo dinheiro que as outras telas mostram, arrumado para a conversa.
class DinheiroDaSemana {
  const DinheiroDaSemana(this.d, {required this.assinaturas, required this.parceladas, required this.nomes, required this.contas, this.saldo});
  final RelatorioSemana d;
  final List<({String nome, double valor})> assinaturas;
  final double parceladas;

  /// {id da compra: como ela foi escrita}
  final Map<String, String> nomes;
  final List<ContaProxima> contas;
  final double? saldo;
  double get totalAssinaturas => assinaturas.fold(0, (s, a) => s + a.valor);
  double get totalContas => contas.fold(0, (s, c) => s + c.falta);
  String nomeDe(CompraLida c) => nomes[c.id] ?? 'Compra sem nome';
}

final relogioReuniaoProvider = Provider<DateTime>((ref) {
  final d = ref.watch(relogioProvider);
  return DateTime(d.year, d.month, d.day, d.hour); // só refaz as contas quando a hora vira
});

/// null enquanto o plano do mês não chegou.
final dinheiroDaSemanaProvider = Provider.autoDispose<DinheiroDaSemana?>((ref) {
  final agora = ref.watch(relogioReuniaoProvider), mes = mesDoDia(agora);
  final plano = ref.watch(planoMensalProvider(mes)).valueOrNull;
  if (plano == null) return null;
  final t = ref.watch(transacoesStreamProvider).valueOrNull ?? const <Map<String, dynamic>>[];
  final itens = itensDaFatura(ref.watch(compromissosCartaoProvider).valueOrNull ?? const [], mes);
  return DinheiroDaSemana(
    RelatorioSemana(plano: plano, compras: lerCompras(t), hoje: agora),
    assinaturas: [for (final i in itens) if (i.parcela == null) (nome: i.descricao, valor: i.valor)]..sort((a, b) => b.valor.compareTo(a.valor)),
    parceladas: itens.where((i) => i.parcela != null).fold(0, (s, i) => s + i.valor),
    nomes: {for (final x in t) if ('${x['descricao'] ?? ''}'.trim().isNotEmpty) '${x['id']}': '${x['descricao']}'.trim()},
    contas: ref.watch(contasProximasProvider),
    saldo: ref.watch(saldoGeralProvider).valueOrNull,
  );
});

/// Em que passo a conversa parou, o que marcaram nos gastos e o descanso
/// escolhido. Sair da tela não perde nada.
typedef Conversa = ({int passo, Map<String, bool> evitar, String lazer});
final conversaProvider = StateProvider<Conversa>((_) => (passo: 0, evitar: const {}, lazer: ''));

/// Mantém o alarme e os lembretes deste celular iguais ao que a família marcou.
final vigiaReuniaoProvider = Provider<void>((ref) {
  final r = ref.watch(reuniaoProvider).valueOrNull;
  if (r == null || !r.lida) return;
  AlarmeReuniao.combinar(r.hora, r.mudou);
  AlarmeReuniao.lembrar([
    for (final c in r.combinados)
      if (c.como == null && (c.quem.isEmpty || c.quem == r.meuId)) (dia: c.dia, texto: c.texto),
  ]);
});
