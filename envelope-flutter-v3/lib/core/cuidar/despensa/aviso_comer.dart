import '../cardapio.dart';
import '../horarios.dart';

/// Os três próximos avisos na hora escolhida. O primeiro já leva a comida; os
/// outros convidam a abrir, porque até lá a despensa muda.
List<({DateTime hora, String texto})> avisosDeComer(DateTime agora, String hora, Receita? r, {required bool temTudo}) {
  final h = int.parse(hora.split(':')[0]), min = int.parse(hora.split(':')[1]);
  final proximos = [for (var i = 0; i < 4; i++) somaDias(soDia(agora), i).add(Duration(hours: h, minutes: min))].where((d) => d.isAfter(agora)).take(3);
  return [
    for (final (i, d) in proximos.indexed)
      (hora: d, texto: i == 0 && r != null ? '${r.nome}: ${r.minutos} minutos.${temTudo ? ' Tem tudo em casa.' : ''}' : 'Toque aqui e eu mostro uma comida com o que tem em casa.'),
  ];
}
