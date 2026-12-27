import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../cuidar/cardapio.dart';
import '../services/avisos_comida_service.dart';
import 'usuarios_provider.dart';

/// O que está no meio do caminho na cozinha e no mercado. Fica no celular:
/// sair do app não perde o passo, o que já foi separado nem o que foi escrito.
class Cozinha {
  const Cozinha({this.receita = '', this.passo = 0, this.pessoas = 1, this.separados = const [], this.sem = const [], this.tempoAte, this.tempoPasso = -1, this.quantidades = const {}, this.escritos = const []});
  final String receita;
  final int passo, pessoas, tempoPasso;
  final List<String> separados, sem, escritos;
  final DateTime? tempoAte;
  final Map<String, int> quantidades;

  Receita? get aberta => receitasBase.where((r) => r.nome == receita).firstOrNull;

  /// Receita que a pessoa começou e não terminou.
  Receita? get noMeio => passo > 0 && passo < (aberta?.passos.length ?? 0) ? aberta : null;
  List<String> get usados => [for (final k in aberta?.guia?.ing.keys ?? const <String>[]) if (!sem.contains(k)) k];
  bool get tudoSeparado => usados.isNotEmpty && usados.every(separados.contains);

  Cozinha copia({String? receita, int? passo, int? pessoas, List<String>? separados, List<String>? sem, Map<String, int>? quantidades, List<String>? escritos}) => Cozinha(
      receita: receita ?? this.receita, passo: passo ?? this.passo, pessoas: pessoas ?? this.pessoas, separados: separados ?? this.separados, sem: sem ?? this.sem,
      tempoAte: tempoAte, tempoPasso: tempoPasso, quantidades: quantidades ?? this.quantidades, escritos: escritos ?? this.escritos);
  Cozinha comTempo(DateTime? ate, int noPasso) => Cozinha(
      receita: receita, passo: passo, pessoas: pessoas, separados: separados, sem: sem, tempoAte: ate, tempoPasso: noPasso, quantidades: quantidades, escritos: escritos);

  Map<String, dynamic> get json => {
        'receita': receita, 'passo': passo, 'pessoas': pessoas, 'separados': separados, 'sem': sem, 'tempo': tempoAte?.toIso8601String(), 'tempo_passo': tempoPasso,
        'quantidades': quantidades, 'escritos': escritos,
      };
  static List<String> _l(Object? v) => [for (final x in (v as List?) ?? const []) '$x'];
  static Cozinha deJson(Map j) => Cozinha(
      receita: '${j['receita'] ?? ''}', passo: (j['passo'] as num?)?.toInt() ?? 0, pessoas: ((j['pessoas'] as num?)?.toInt() ?? 1).clamp(1, 8), separados: _l(j['separados']), sem: _l(j['sem']),
      tempoAte: DateTime.tryParse('${j['tempo']}'), tempoPasso: (j['tempo_passo'] as num?)?.toInt() ?? -1,
      quantidades: {for (final e in ((j['quantidades'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toInt()}, escritos: _l(j['escritos']));
}

class CozinhaNotifier extends Notifier<Cozinha> {
  String _chave = '';

  @override
  Cozinha build() {
    final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
    _chave = 'cuidar_cozinha_v1_$dono';
    if (dono.isNotEmpty) _ler(_chave);
    return const Cozinha();
  }

  Future<void> _ler(String chave) async {
    try {
      final t = (await SharedPreferences.getInstance()).getString(chave);
      if (t != null && chave == _chave && state.json.toString() == const Cozinha().json.toString()) state = Cozinha.deJson(jsonDecode(t) as Map);
    } catch (_) {/* cópia estragada: começa do zero */}
  }

  void mudar(Cozinha c) {
    state = c;
    final chave = _chave, texto = jsonEncode(c.json);
    SharedPreferences.getInstance().then((p) => p.setString(chave, texto)).ignore();
  }

  /// Abre a receita; se for outra, começa do primeiro passo.
  void abrir(String nome) {
    if (nome == state.receita) return;
    pararTempo();
    mudar(state.copia(receita: nome, passo: 0, separados: const [], sem: const []));
  }

  void separar(String k) => mudar(state.copia(separados: state.separados.contains(k) ? [for (final x in state.separados) if (x != k) x] : [...state.separados, k]));

  void marcarTempo(int minutos, {required bool som}) {
    final ate = DateTime.now().add(Duration(minutes: minutos)), passo = state.passo;
    mudar(state.comTempo(ate, passo));
    AvisosComidaService.tempo(ate, 'Acabou o tempo do passo ${passo + 1}. Olhe a comida.', som: som);
  }

  /// O tempo chegou ao fim: o aviso do celular continua tocando.
  void tempoAcabou() => mudar(state.comTempo(null, -1));

  void pararTempo() {
    if (state.tempoAte == null) return;
    mudar(state.comTempo(null, -1));
    AvisosComidaService.tempo(null, '', som: false);
  }

  void terminar() {
    pararTempo();
    mudar(state.copia(receita: '', passo: 0, separados: const [], sem: const []));
  }
}

final cozinhaProvider = NotifierProvider<CozinhaNotifier, Cozinha>(CozinhaNotifier.new);
