import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/alimentos.dart' show refeicaoDaHora;
import '../cuidar/cardapio.dart';
import '../plano/contas_lista.dart' show juntarContas;
import '../plano/contas_proximas.dart' show mesDoDia;
import '../viver/ideias.dart';
import '../viver/seu_dia.dart';
import 'casa_provider.dart' show GuardadoNotifier;
import 'comida_provider.dart';
import 'contas_provider.dart';
import 'cuidar_provider.dart';
import 'fixos_provider.dart';
import 'relogio_provider.dart';
import 'treino_provider.dart';

export '../viver/ideias.dart';
export '../viver/seu_dia.dart';

/// As contas do mês, fixas e boletos, com a origem de cada uma.
final contasDoMesTodasProvider = Provider<List<Map<String, dynamic>>>((ref) {
  final mes = mesDoDia(agoraVivo(ref));
  return juntarContas(ref.watch(fixosDoMesProvider(mes)), ref.watch(contasMesProvider(mes)).valueOrNull ?? const []);
});

/// A pessoa ainda não respondeu "como está o seu dia?" quando [meu].modo é null.
typedef EstadoDia = ({MeuDia meu, List<Tarefa> tarefas});

/// null enquanto as respostas da pessoa não chegaram.
final seuDiaProvider = Provider<EstadoDia?>((ref) {
  final c = ref.watch(cuidarProvider);
  if (c.isLoading && !c.hasValue) return null;
  final agora = agoraVivo(ref), meu = MeuDia(ref.watch(estadoCuidarProvider).dia(agora)['seu_dia']), modo = meu.modo;
  if (modo == null) return (meu: meu, tarefas: const []);
  final dados = DadosDia(
    agora: agora,
    comida: _comida(ref.watch(minhaComidaProvider), modo),
    contas: ref.watch(contasDoMesTodasProvider),
    treino: _treino(ref.watch(meuTreinoProvider)),
    ideia: ideiaDoDia(agora, meu.ideia),
  );
  return (meu: meu, tarefas: tarefasDoDia(modo, dados, extras: meu.extras));
});

/// Em jejum ninguém é chamado para comer. Receita só depois da conversa com a
/// raposa, que é quando o app sabe o que a pessoa não pode comer.
ComidaDoDia? _comida(MinhaComida? m, ModoDia modo) {
  if (m == null || m.emJejum) return null;
  final h = m.agora.hour, qual = refeicaoDaHora(h);
  final tipo = switch (modo) { ModoDia.normal => tipoDaHora(h), ModoDia.corrido => 'rapido', ModoDia.dificil => 'semfogo' };
  final r = m.eu.feita && m.casa.lista.isNotEmpty ? escolher(m.momento, tipo).firstOrNull : null;
  return (qual: qual, receita: r?.nome, minutos: r?.minutos ?? 0, temTudo: r != null && m.momento.temTudo(r), feita: m.momento.feitas.contains(qual));
}

TreinoDoDia? _treino(MeuTreino? m) {
  if (m == null || !m.perfil.conversou || m.hojeNao) return null;
  final s = m.escolha.sugerir('bem'), ultimo = m.treinos.where((t) => t.treino).lastOrNull;
  final hoje = DateTime(m.agora.year, m.agora.month, m.agora.day);
  final dias = ultimo == null ? null : (hoje.difference(DateTime(ultimo.dia.year, ultimo.dia.month, ultimo.dia.day)).inHours / 24).round();
  return (titulo: s.titulo, minutos: s.minutos, curto: s.minutos < m.ad.curto ? s.minutos : m.ad.curto, diasDescanso: dias, feito: m.deHoje.isNotEmpty);
}

extension MudarDia on WidgetRef {
  Future<void> _dia(MeuDia d, Mapa muda) => read(cuidarProvider.notifier).guardarDia(DateTime.now(), {'seu_dia': d.com(muda)});
  MeuDia get _agora => MeuDia(read(estadoCuidarProvider).dia(DateTime.now())['seu_dia']);

  Future<void> escolherModo(ModoDia m) => _dia(_agora, {'modo': m.name});
  Future<void> mudarModo() => _dia(_agora, {'modo': ''});
  Future<void> marcarTarefa(String lista, String chave) {
    final d = _agora;
    return _dia(d, {lista: [...lista == 'feitos' ? d.feitos : d.adiados, chave]});
  }

  Future<void> desmarcarTarefa(String lista, String chave) {
    final d = _agora;
    return _dia(d, {lista: [for (final x in lista == 'feitos' ? d.feitos : d.adiados) if (x != chave) x]});
  }

  Future<void> outraIdeiaDoDia() => _dia(_agora, {'ideia': _agora.ideia + 1});

  /// Coloca algo escolhido pela pessoa no dia dela; repetir não duplica.
  Future<void> porNoDia(Extra e) {
    final d = _agora;
    return _dia(d, {'extras': [for (final x in d.extras) if (x.chave != e.chave) MeuDia.extra(x), MeuDia.extra(e)]});
  }
}

/// Um sonho e o próximo passo dele. [meta] liga ao objetivo que já existe em
/// Planejar: o valor vive só lá.
class Sonho {
  const Sonho({required this.chave, required this.nome, this.passo = '', this.feitos = const [], this.meta = ''});
  Sonho.de(Map j) : chave = '${j['chave']}', nome = '${j['nome'] ?? ''}', passo = '${j['passo'] ?? ''}', meta = '${j['meta'] ?? ''}', feitos = [for (final f in (j['feitos'] as List?) ?? const []) '$f'];
  final String chave, nome, passo, meta;
  final List<String> feitos;
  Mapa get json => {'nome': nome, 'passo': passo, 'feitos': feitos, 'meta': meta};
  Sonho com({String? passo, List<String>? feitos}) => Sonho(chave: chave, nome: nome, passo: passo ?? this.passo, feitos: feitos ?? this.feitos, meta: meta);
}

class SonhosNotifier extends GuardadoNotifier<List<Sonho>> {
  @override
  String get nome => 'sonhos';
  @override
  List<Sonho> get vazio => const [];
  @override
  List<Sonho> ler(Object json) => [for (final s in json as List) Sonho.de(s as Map)];
  @override
  Object escrever(List<Sonho> v) => [for (final s in v) {...s.json, 'chave': s.chave}];
  @override
  Future<Object> buscar() => api.sonhos();
  List<Sonho> get _l => state.valueOrNull ?? vazio;

  Future<void> guardar(Sonho s) => mudar([for (final x in _l) if (x.chave != s.chave) x else s, if (!_l.any((x) => x.chave == s.chave)) s], () => api.guardarSonho(s.chave, s.json));
  Future<void> apagar(Sonho s) => mudar([for (final x in _l) if (x.chave != s.chave) x], () => api.apagarSonho(s.chave));
}

final sonhosProvider = AsyncNotifierProvider<SonhosNotifier, List<Sonho>>(SonhosNotifier.new);
