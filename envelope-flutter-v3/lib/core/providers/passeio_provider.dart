import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/exercicio/passeio.dart';
import '../cuidar/horarios.dart';
import 'cuidar_provider.dart';
import 'recados_provider.dart';
import 'ref_firme.dart';

/// Passeio em família: quem saiu conta o tempo para quem foi junto, e o celular
/// de cada pessoa anota no diário dela. Ninguém escreve no diário do outro.
class PasseioFamilia {
  static Future<void>? _indo;

  /// Guarda primeiro, manda depois: sem internet, vai na próxima vez.
  static Future<void> contar(WidgetRef ref, {required int minutos, required bool bike, required List<String> quem, required DateTime dia}) async {
    if (quem.isEmpty || minutos < 1) return;
    ref = ref.firme;
    final novo = {'id': 'p${DateTime.now().microsecondsSinceEpoch}', 'min': minutos, 'bike': bike, 'dia': chaveDia(dia), 'quem': quem};
    await ref.read(cuidarProvider.notifier).guardarSecao('exercicios', {'mandar': [..._fila(ref), novo]});
    await acertar(ref);
  }

  static List<Map> _fila(WidgetRef ref) => [for (final x in (ref.read(estadoCuidarProvider).secao('exercicios')['mandar'] as List?) ?? const []) x as Map];

  /// Manda o que ficou na fila e anota o que chegou. Um por vez.
  static Future<void> acertar(WidgetRef ref) => _indo ??= _acertar(ref.firme).whenComplete(() => _indo = null);

  static Future<void> _acertar(WidgetRef ref) async {
    try {
      final c = ref.read(cuidarProvider.notifier);
      if (ref.read(cuidarProvider).valueOrNull?.lido != true) return;
      for (final p in _fila(ref)) {
        await ref.mandarRecado('passeio', para: [for (final q in p['quem'] as List) '$q'], dados: {'id': p['id'], 'min': p['min'], 'bike': p['bike'], 'dia': p['dia']});
        await c.guardarSecao('exercicios', {'mandar': [for (final x in _fila(ref)) if (x['id'] != p['id']) x]});
      }
      for (final r in ref.read(recadosProvider).valueOrNull?.recados ?? const <Recado>[]) {
        final dia = r.tipo == 'passeio' ? DateTime.tryParse('${r.dados['dia']}') : null;
        if (dia == null) continue;
        final feitos = [for (final t in (ref.read(estadoCuidarProvider).dia(dia)['treinos'] as List?) ?? const []) (t as Map).cast<String, dynamic>()];
        final novo = passeioRecebido(feitos, r.dados, r.nome);
        if (novo != null) await c.guardarDia(dia, {'treinos': [...feitos, novo]});
        await ref.recadoVisto(r.id);
      }
    } catch (_) {/* sem internet: tenta de novo quando o app abrir */}
  }

  static Future<void> _mudar(WidgetRef ref, DateTime dia, String id, Map<String, dynamic>? campos) {
    final l = [for (final t in (ref.read(estadoCuidarProvider).dia(dia)['treinos'] as List?) ?? const []) (t as Map).cast<String, dynamic>()];
    return ref.read(cuidarProvider.notifier).guardarDia(dia, {
      'treinos': [for (final t in l) if (t['id'] != id) t else if (campos != null) {...t, ...campos}],
    });
  }

  static Future<void> certo(WidgetRef ref, DateTime dia, String id) => _mudar(ref, dia, id, {'visto': true});

  /// "Eu não fui": sai do dia. Devolve como desfazer.
  static void Function() naoFui(WidgetRef ref, DateTime dia, String id) {
    final antes = ref.read(estadoCuidarProvider).dia(dia)['treinos'], c = ref.read(cuidarProvider.notifier);
    _mudar(ref, dia, id, null);
    return () => c.guardarDia(dia, {'treinos': antes});
  }
}
