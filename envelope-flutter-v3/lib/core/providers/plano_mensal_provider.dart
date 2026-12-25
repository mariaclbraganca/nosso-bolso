import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/cartoes.dart';
import '../plano/categorias_plano.dart';
import '../plano/fatura_cartao.dart';
import '../plano/plano_mensal.dart';
import '../plano/sugestao_orcamento.dart';
import '../services/api_service.dart';
import '../services/sugestao_orcamento_ia.dart';
import 'cartoes_provider.dart';
import 'compras_provider.dart';
import 'contas_provider.dart';
import 'envelopes_provider.dart';
import 'fixos_provider.dart';
import 'mes_provider.dart';
import 'orcamento_mes_provider.dart';
import 'plano_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

String mesDeHoje() => gerarMesesDisponiveis()[1]; // [0] é o próximo mês

/// Mês aberto no Planejar. É só desta tela: olhar janeiro não muda o Início.
final mesPlanoProvider = StateProvider<String>((ref) => ref.read(mesAtualProvider));

final baseRascunhoProvider = StateProvider.family<BaseRascunho, String>((ref, mes) => BaseRascunho.astrix);

/// Valores que a pessoa acabou de digitar e ainda estão indo para o servidor
/// (null = voltou para a sugestão). Assim a tela responde na hora.
final orcadoLocalProvider = StateProvider.family<Map<String, double?>, String>((ref, mes) => const {});

String _familia(Ref ref) => ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';

/// Orçado gravado no mês. Diferente do orcamentoMesProvider, aqui a falha
/// aparece: sem saber o que foi definido, a tela não pode sugerir por cima.
final orcadoGravadoProvider = FutureProvider.autoDispose.family<Map<String, double>, String>((ref, mes) async =>
    orcadoGravado(await ref.watch(itensOrcamentoProvider(mes).future)));

/// Avisos de boleto, detalhes das contas e se o plano do mês já foi salvo.
final estadoPlanoProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, mes) async {
  final fam = _familia(ref);
  if (fam.isEmpty) return const {};
  final r = await ApiService.get('/api/v1/boletos/estado', fam, params: {'mes': mes});
  return (r.first as Map).cast<String, dynamic>();
});

/// Categorias de consumo do mês (sem reserva e sem o vale-alimentação).
final _categoriasProvider = Provider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, mes) {
  final admin = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['role'] == 'admin';
  return [
    for (final e in ref.watch(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[])
      if (e['deleted_at'] == null && valeNoMes(e, mes) && !ehEnvelopeVa(e) && (admin || e['visivel_apenas_admin'] != true)) e,
  ];
});

final resumosPlanoProvider = Provider.autoDispose.family<List<ResumoCategoria>, String>((ref, mes) => resumirCategorias(
      envelopes: [for (final e in ref.watch(_categoriasProvider(mes))) if (!ehReserva(e)) e],
      transacoes: ref.watch(transacoesStreamProvider).valueOrNull ?? const [],
      mes: mes,
    ));

/// Sugestão do Astrix quando já chegou. Quem pede é o cartão do rascunho.
final sugestaoCarregadaProvider = StateProvider.family<SugestaoOrcamento?, String>((ref, mes) => null);

List<FaturaPlano> _faturas(Ref ref, String mes, List<Map<String, dynamic>> contas, double parcelas) => [
      for (final c in ref.watch(cartoesProvider).valueOrNull ?? const <Cartao>[])
        () {
          final outros = [for (final o in ref.read(cartoesProvider).valueOrNull ?? const <Cartao>[]) if (o.id != c.id) _curto(o.nome)];
          final lancadas = contas.where(ehContaDeFatura).where((f) {
            final n = semAcento(f['nome']);
            return c.principal ? !outros.any(n.contains) : n.contains(_curto(c.nome));
          }).toList();
          final double aberta = ref.watch(faturaDoCartaoProvider((cartaoId: c.id, mesVenc: mes)));
          final lancada = lancadas.where((f) => f['pago'] == true).firstOrNull;
          return (
            nome: c.principal ? (lancadas.firstOrNull?['nome'] as String? ?? 'Fatura ${c.nome}') : 'Fatura ${c.nome.replaceFirst('Cartão ', '')}',
            dia: c.diaVencimento,
            total: (lancada?['valor'] as num?)?.toDouble() ?? aberta,
            parcelas: c.principal ? parcelas : 0.0,
            paga: lancada != null,
          );
        }(),
    ];

String _curto(String nome) => semAcento(nome).replaceFirst('cartao ', '');

/// O plano do mês inteiro, pronto para a tela.
final planoMensalProvider = Provider.autoDispose.family<AsyncValue<PlanoMensal>, String>((ref, mes) {
  final anterior = somarMeses(mes, -1);
  final fontes = <AsyncValue<Object?>>[
    ref.watch(envelopesProvider),
    ref.watch(transacoesStreamProvider),
    ref.watch(fixosStreamProvider),
    ref.watch(entradasMesProvider(mes)),
    ref.watch(entradasMesProvider(anterior)),
    ref.watch(compromissosCartaoProvider),
    ref.watch(orcadoGravadoProvider(mes)),
    ref.watch(estadoPlanoProvider(mes)),
  ];
  for (final f in fontes) {
    if (f.hasError && !f.hasValue) return AsyncValue.error(f.error!, f.stackTrace ?? StackTrace.empty);
  }
  if (fontes.any((f) => !f.hasValue)) return const AsyncValue.loading();

  final estado = ref.watch(estadoPlanoProvider(mes)).requireValue;
  final definidos = {...ref.watch(orcadoGravadoProvider(mes)).requireValue};
  ref.watch(orcadoLocalProvider(mes)).forEach((id, v) => v == null ? definidos.remove(id) : definidos[id] = v);
  final rascunho = mes.compareTo(mesDeHoje()) > 0 && estado['salvo'] != true;
  final todas = aplicarOrcadoDoMes(
      ref.watch(_categoriasProvider(mes)), const {}, ref.watch(estimativasMesProvider(mes)).valueOrNull ?? const {});
  final resumos = ref.watch(resumosPlanoProvider(mes));
  final base = ref.watch(baseRascunhoProvider(mes));

  Map<String, double> orcadoAnterior() {
    final gravado = ref.watch(orcadoGravadoProvider(anterior)).valueOrNull ?? const <String, double>{};
    return {for (final e in todas) e['id'] as String: gravado[e['id']] ?? ((e['valor_planejado'] as num?) ?? 0).toDouble()};
  }

  final compras = comprasDoMes(
    [for (final t in ref.watch(transacoesStreamProvider).requireValue) if (t['deleted_at'] == null && '${t['data']}'.startsWith(mes)) t],
    ref.watch(comprasPendentesProvider).valueOrNull ?? const [],
    {for (final e in ref.watch(envelopesProvider).requireValue) if (ehEnvelopeVa(e)) e['id'] as String},
    mes: mes,
  ).where((c) => c.forma != 'va');
  final gastos = <String, double>{};
  for (final c in compras) {
    if (c.envelopeId != null) gastos[c.envelopeId!] = (gastos[c.envelopeId!] ?? 0) + c.valor;
  }
  List<CategoriaPlano> montar(bool reserva, bool rasc) => categoriasDoPlano(
        envelopes: [for (final e in todas) if (ehReserva(e) == reserva) e],
        definidos: definidos,
        anteriores: rasc && base == BaseRascunho.anterior ? orcadoAnterior() : const {},
        gastos: reserva ? const {} : gastos,
        resumos: resumos,
        // Enquanto a IA pensa (ou se ela falhar), vale a média dos 3 meses.
        sugestoes: ref.watch(sugestaoCarregadaProvider(mes))?.itens ?? sugestaoSemIa([for (final r in resumos) if (r.media > 0) r]),
        rascunho: rasc,
        base: base,
      );

  final receitas = receitasDoPlano(ref.watch(entradasMesProvider(mes)).requireValue, ref.watch(entradasMesProvider(anterior)).requireValue);
  final fixos = ref.watch(fixosDoMesProvider(mes));
  final boletos = ref.watch(contasMesProvider(mes)).valueOrNull ?? const <Map<String, dynamic>>[];
  final parcelas = comprometidoNaFatura(ref.watch(compromissosCartaoProvider).requireValue, mes);
  return AsyncValue.data(PlanoMensal(
    mes: mes,
    rascunho: rascunho,
    categorias: montar(false, rascunho),
    receitas: receitas.certas,
    incertas: receitas.incertas,
    contas: contasDoPlano(fixos, boletos, (estado['contas'] as Map?)?.cast<String, dynamic>() ?? const {}),
    faturas: _faturas(ref, mes, [...fixos, ...boletos], parcelas),
    parcelas: parcelas,
    reservas: [for (final r in montar(true, false)) if (r.valor > 0) r],
    pendentes: ((estado['pendentes'] as List?) ?? const []).cast<Map<String, dynamic>>(),
    semCategoria: compras.where((c) => c.envelopeId == null).fold(0.0, (s, c) => s + c.valor),
  ));
});
