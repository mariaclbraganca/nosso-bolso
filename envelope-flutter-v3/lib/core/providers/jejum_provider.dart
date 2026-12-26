import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants.dart';
import '../cuidar/horarios.dart';
import '../cuidar/jejum_dias.dart';
import '../cuidar/jejum_regras.dart';
import '../cuidar/jejum_textos.dart';
import '../services/cuidar_api_service.dart';
import 'cuidar_provider.dart';
import 'usuarios_provider.dart';

/// Jejuns da pessoa logada, ao vivo.
final jejumLinhasProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final eu = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?));
  if (eu == null) return const Stream.empty();
  return supabase.from('jejum_registros').stream(primaryKey: ['id']).eq('usuario_id', eu);
});

/// Os jejuns como a tela mostra. A mudança aparece na hora; se o servidor
/// recusar, volta ao que estava e o erro sobe para a tela avisar.
class JejunsNotifier extends Notifier<List<RegistroJejum>?> {
  @override
  List<RegistroJejum>? build() {
    final l = ref.watch(jejumLinhasProvider).valueOrNull;
    return l == null ? null : RegistroJejum.lista(l);
  }

  CuidarApi get _api => ref.read(cuidarApiProvider);
  List<RegistroJejum> get _lista => state ?? const [];

  Future<T> _gravar<T>(List<RegistroJejum> depois, Future<T> Function() envio) async {
    state = depois..sort((a, b) => a.inicio.compareTo(b.inicio));
    try {
      return await envio();
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  List<RegistroJejum> _trocando(String id, RegistroJejum? novo) =>
      [for (final r in _lista) if (r.id != id) r, if (novo != null) novo];

  Future<void> comecar(DateTime inicio, int meta) async {
    const id = 'enviando';
    final linha = await _gravar([..._lista, RegistroJejum(id: id, inicio: inicio, meta: meta.toDouble())],
        () => _api.comecarJejum(inicio, meta));
    final novo = RegistroJejum.ler(linha);
    if (novo != null && _lista.any((r) => r.id == id)) state = _trocando(id, novo);
  }

  Future<void> mudarInicio(RegistroJejum r, DateTime inicio) => _gravar(
      _trocando(r.id, RegistroJejum(id: r.id, inicio: inicio, meta: r.meta)), () => _api.mudarInicio(r.id, inicio));

  Future<void> mudarMeta(RegistroJejum r, num meta) => _gravar(
      _trocando(r.id, RegistroJejum(id: r.id, inicio: r.inicio, meta: meta.toDouble())), () => _api.mudarMeta(r.id, meta));

  Future<void> encerrar(RegistroJejum r, DateTime ini, DateTime fim, {String? como}) {
    final chegou = r.meta == null || fim.difference(ini).inMinutes >= r.meta! * 60;
    return _gravar(_trocando(r.id, RegistroJejum(id: r.id, inicio: ini, fim: fim, meta: r.meta)),
        () => _api.encerrarJejum(r.id, ini, fim, chegou: chegou, como: como));
  }

  /// Corrige [antigo] ou acrescenta um dia esquecido.
  Future<void> guardarDia(DateTime ini, DateTime fim, num meta, {RegistroJejum? antigo}) => _gravar(
      _trocando(antigo?.id ?? '', RegistroJejum(id: antigo?.id ?? 'enviando', inicio: ini, fim: fim, meta: antigo?.meta ?? meta.toDouble())),
      () => _api.guardarJejum(ini, fim, antigo?.meta ?? meta, id: antigo?.id));

  Future<void> descartar(RegistroJejum r) => _gravar(_trocando(r.id, null), () => _api.descartarJejum(r.id));
}

final jejunsProvider = NotifierProvider<JejunsNotifier, List<RegistroJejum>?>(JejunsNotifier.new);

/// O jejum em andamento, se houver.
final jejumAtivoProvider = Provider<RegistroJejum?>((ref) {
  for (final r in ref.watch(jejunsProvider) ?? const <RegistroJejum>[]) {
    if (r.ativo) return r;
  }
  return null;
});

/// Escolhas da pessoa e o histórico, prontos para a tela.
class MeuJejum {
  MeuJejum(this.cuidar, this.registros);
  final EstadoCuidar cuidar;
  final List<RegistroJejum> registros;

  late final Mapa _s = cuidar.secao('jejum');
  int _n(String k, int padrao) => (_s[k] as num?)?.round() ?? padrao;

  late final RegistroJejum? ativo = registros.where((r) => r.ativo).firstOrNull;
  late final RegistroJejum? ultimo =
      registros.where((r) => !r.ativo).fold<RegistroJejum?>(null, (a, b) => a == null || b.fim!.isAfter(a.fim!) ? b : a);

  /// Quem já jejuava continua com as horas que usava.
  late final int plano = _n('plano', ultimo?.meta?.round() ?? planoInicial).clamp(jejumMinimo, jejumMaximo);
  int get semana => _n('semana', 2).clamp(0, semanasJejum.length - 1);
  int get copo => _n('copo', 250);
  int get metaAgua => _n('meta_agua', 2000);
  bool get mostrarPeso => _s['peso'] == true;
  bool aviso(String k) => ((_s['avisos'] as Map?)?[k] ?? k != 'agua') == true;
  DateTime? get proximo => DateTime.tryParse('${_s['proximo']}')?.toLocal();

  /// Resposta única de saúde, dividida com Exercícios e Alimentação.
  List<dynamic>? get saude => cuidar.secao('entrevista')['saude'] as List?;
  bool get perguntouSaude => saude != null;
  bool get fechado => jejumFechado(saude ?? const [], medicoLiberou: cuidar.secao('entrevista')['medico_jejum'] == true);

  MomentoJejum em(DateTime agora) => MomentoJejum.em(
      agora: agora, plano: plano, inicioAtivo: ativo?.inicio, metaAtiva: ativo?.meta, fimUltimo: ultimo?.fim, proximo: proximo);

  bool descansoHoje(DateTime hoje) => !semanasJejum[semana].dias.contains(diaDaSemana(hoje));
  int agua(DateTime d) => (cuidar.dia(d)['agua_ml'] as num?)?.round() ?? 0;
  List<Mapa> refeicoes(DateTime d) =>
      [for (final r in (cuidar.dia(d)['refeicoes'] as List?) ?? const []) (r as Map).cast<String, dynamic>()];
  List<DiaJejum> dias(DateTime hoje) => diasDoJejum(registros, cuidar.dias, hoje);
  int get cuidados => diasCuidados(registros, cuidar.dias);
}

/// null enquanto os jejuns ou as respostas ainda não chegaram.
final meuJejumProvider = Provider<MeuJejum?>((ref) {
  final r = ref.watch(jejunsProvider), c = ref.watch(cuidarProvider);
  return r == null || !c.hasValue ? null : MeuJejum(c.requireValue, r);
});

/// Alguém da família em jejum agora? Só sim ou não, nunca quem nem quanto.
final familiaEmJejumProvider = FutureProvider.autoDispose<bool>((ref) async {
  final p = ref.watch(perfilUsuarioLogadoProvider).valueOrNull;
  if (p == null) return false;
  final l = await supabase.from('jejum_registros').select('id').eq('familia_id', p['familia_id'] as String)
      .eq('status', 'em_andamento').neq('usuario_id', p['id'] as String).limit(1);
  return l.isNotEmpty;
});
