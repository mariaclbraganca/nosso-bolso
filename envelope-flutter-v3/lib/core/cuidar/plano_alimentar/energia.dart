/// Quanto o corpo gasta por dia. Duas equações, sempre em faixa: EER de 2023
/// (conferida na página do governo do Canadá) e Mifflin-St Jeor. Só adultos.
library;

import 'dart:math';
import 'respostas.dart';

const _eer = {
  'h': [(753.07, 10.83, 6.5, 14.1), (581.47, 10.83, 8.3, 14.94), (1004.82, 10.83, 6.52, 15.91), (-517.88, 10.83, 15.61, 19.11)],
  'm': [(584.9, 7.01, 5.72, 11.71), (575.77, 7.01, 6.6, 12.14), (710.25, 7.01, 6.54, 12.34), (511.83, 7.01, 9.07, 12.56)],
};
const _fator = [1.2, 1.375, 1.55, 1.725];
const _nomes = ['pouco movimento', 'algum movimento', 'bastante movimento', 'muito movimento'];

class Energia {
  Energia(this.p);
  final RespostasPlano p;

  List<String> get _sexos => const ['h', 'm'].contains(p.um('sexo')) ? [p.um('sexo')!] : const ['h', 'm'];

  int get nivel {
    final t = int.tryParse(p.um('treino') ?? '') ?? 0, d = switch (p.um('dia')) { 'pe' => 1, 'carga' => 2, _ => 0 };
    return min(3, d + (t >= 6 ? 2 : t >= 4 ? 1 : 0));
  }

  String get movimento => _nomes[nivel];

  double _repouso(String s) => 10.0 * p.peso + 6.25 * p.altura - 5 * p.idade + (s == 'h' ? 5 : -161);
  double _gasto(String s) {
    final (a, i, h, k) = _eer[s]![nivel];
    return a - i * p.idade + h * p.altura + k * p.peso;
  }

  static (int, int) _faixa(Iterable<double> l) => ((l.reduce(min) / 50).round() * 50, (l.reduce(max) / 50).round() * 50);
  late final (int, int) eer = _faixa(_sexos.map(_gasto));
  late final (int, int) mifflin = _faixa(_sexos.map((s) => _repouso(s) * _fator[nivel]));

  /// Só diminui se a pessoa pediu, o peso permite e nenhum remédio impede.
  bool get diminui => p.um('obj') == 'peso' && p.imc >= 25 && !p.usa('litio') && !p.usa('glp') && !p.semNumeros;

  /// Meio da faixa das duas contas, nunca abaixo do gasto em repouso.
  double get alvo {
    final meio = (min(eer.$1, mifflin.$1) + max(eer.$2, mifflin.$2)) / 2;
    return max(_repouso(_sexos.last), diminui ? meio - 300 : meio);
  }

  bool get treina => p.um('obj') == 'forca' || (int.tryParse(p.um('treino') ?? '') ?? 0) >= 4;
  double get proteina => p.peso * (treina ? 1.2 : .9);
  double get tetoProteina => p.peso * (treina ? 1.6 : 1.3);
}
