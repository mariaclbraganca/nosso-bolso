import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'cuidar_provider.dart';

/// Como cada pessoa quer o app: letra, botão de ouvir, personagens e uma
/// pergunta por vez. Vale no app inteiro e só para quem escolheu.
class Ajudas {
  const Ajudas(this._m);
  final Mapa _m;
  static const letras = ['Normal', 'Grande', 'Muito grande'];
  static const _escalas = [1.0, 1.15, 1.3];

  int get letra => ((_m['letra'] as num?)?.toInt() ?? 0).clamp(0, 2);
  double get escala => _escalas[letra];
  bool get voz => _m['voz'] != false;
  bool get boneco => _m['boneco'] != false;

  /// Uma pergunta por vez, em vez de tudo em uma tela só. Começa ligado.
  bool passoAPasso(String tela) => _m['passos_$tela'] != false;
}

final ajudasProvider = Provider<Ajudas>((ref) => Ajudas(ref.watch(estadoCuidarProvider.select((e) => e.perfil['ajudas'] as Map?))?.cast<String, dynamic>() ?? const {}));

extension MudarAjudas on WidgetRef {
  Future<void> mudarAjuda(String chave, Object valor) => read(cuidarProvider.notifier).guardarSecao('ajudas', {chave: valor});
}
