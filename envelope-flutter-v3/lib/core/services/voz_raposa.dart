import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'midia_treino.dart';

/// A raposa lê em voz alta com a voz do próprio celular.
class VozRaposa {
  VozRaposa(this._midia, this._falando);
  final MidiaTreino _midia;
  final void Function(bool) _falando;
  int _vez = 0;

  /// false quando o celular não conseguiu falar.
  Future<bool> dizer(String texto) async {
    final vez = ++_vez;
    _falando(true);
    final ok = await _midia.dizer([texto.replaceAll('½', 'meio').replaceAll('−', 'menos')], ritmo: .92);
    if (vez == _vez) _falando(false);
    return ok;
  }

  void calar() {
    if (_vez++ == 0) return;
    _falando(false);
    _midia.calar();
  }
}

final raposaFalandoProvider = StateProvider<bool>((_) => false);
final vozRaposaProvider = Provider<VozRaposa>((ref) {
  final falando = ref.read(raposaFalandoProvider.notifier);
  // Depois do quadro: a fala pode mudar enquanto a tela está sendo trocada.
  return VozRaposa(ref.watch(midiaTreinoProvider), (v) => Future.microtask(() => falando.mounted ? falando.state = v : null));
});
