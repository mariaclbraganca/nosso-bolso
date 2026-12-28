import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/plano_alimentar/em_casa.dart';
import '../cuidar/plano_alimentar/energia.dart';
import '../cuidar/plano_alimentar/montar.dart';
import '../cuidar/plano_alimentar/remedios.dart';
import '../cuidar/plano_alimentar/respostas.dart';
import '../cuidar/plano_alimentar/textos.dart';
import 'comida_provider.dart';
import 'cuidar_provider.dart';

/// A entrevista e o plano da própria pessoa, na seção `plano` do perfil.
class MeuPlano {
  MeuPlano(this.m) {
    p = RespostasPlano((_s['r'] as Map?)?.cast<String, dynamic>() ?? const {}, m.eu,
        // A pausa que vem da anamnese já está nos freios dela.
        exameEmPausa: m.exames.pausa.isNotEmpty && m.eu.freio.isEmpty, trocasFeitas: trocas);
  }
  final MinhaComida m;
  late final RespostasPlano p;
  late final Map<String, dynamic> _s = m.cuidar.secao('plano');

  Map<String, String> get trocas => {for (final e in ((_s['trocas'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};

  /// Esta comida do plano está na despensa agora.
  late final Map<String, bool?> _casa = m.casa.situacao;
  bool tem(String k) => emCasa(k, _casa) == EmCasa.tem;

  /// Chegou ao fim das perguntas pelo menos uma vez.
  bool get pronto => _s['fim'] == true;
  bool get comecou => p.r.isNotEmpty;
  String? get parou => _s['q'] as String?;

  /// Falta saúde ou corpo: não dá para montar com segurança.
  bool get podeMontar => p.temCorpo && (p.freios.isNotEmpty || p.faltaSaude.isEmpty);
  bool get rascunho => p.freios.isNotEmpty;
  late final PlanoDoDia dia = PlanoDoDia(p);
  late final Energia energia = Energia(p);
  late final List<Recado> cuidados = cuidadosPlano(p, alvosExame: m.exames.alvos);
}

final meuPlanoProvider = Provider<MeuPlano?>((ref) {
  final m = ref.watch(minhaComidaProvider);
  return m == null ? null : MeuPlano(m);
});

/// Guarda as escolhas no aparelho e no servidor, só para a pessoa.
class GuardaPlano {
  GuardaPlano(this._ref);
  final Ref _ref;
  Map<String, dynamic> get secao => _ref.read(cuidarProvider).valueOrNull?.secao('plano') ?? const {};
  Map<String, dynamic> get respostas => (secao['r'] as Map?)?.cast<String, dynamic>() ?? const {};

  Future<void> guardar(Map<String, dynamic> campos) => _ref.read(cuidarProvider.notifier).guardarSecao('plano', campos);

  /// Resposta nula é pergunta pulada.
  Future<void> responder(String k, Object? v) => guardar({'r': {...respostas, k: v}..removeWhere((_, x) => x == null)});
  Future<void> remedios(List<RemedioDaPessoa> l) => responder('quais', l.isEmpty ? null : [for (final x in l) x.json]);

  /// Ver ou esconder, nas trocas, o que tem glúten.
  Future<void> verGluten(bool sim) => responder('mesmo', sim ? ['gluten'] : null);

  Future<void> trocar(String id, String? comida) => guardar({'trocas': {...?(secao['trocas'] as Map?)?.cast<String, dynamic>(), id: comida}..removeWhere((_, x) => x == null)});
}

final guardaPlanoProvider = Provider<GuardaPlano>(GuardaPlano.new);

/// A linha do plano que a pessoa está trocando.
final linhaPlanoProvider = StateProvider<String?>((_) => null);
