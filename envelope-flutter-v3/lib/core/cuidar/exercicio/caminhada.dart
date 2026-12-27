/// A caminhada e a volta de bicicleta: o tempo conta pelo relógio, então nada se perde se o celular
/// fechar o app. O caminho só é marcado se a pessoa ligar, e fica no celular dela.
library;

import 'passeio.dart' show pedidoDoModo;

class Caminhada {
  const Caminhada({required this.de, required this.minutos, this.quem = const [], this.emCasa = false, this.bike = false, this.modo = 'passeio', this.lugar = '', this.marca = false, this.parado = 0, this.pausadaEm});
  static Caminhada? ler(Object? m) {
    final de = m is Map ? DateTime.tryParse('${m['de']}') : null;
    if (de == null) return null;
    return Caminhada(de: de, minutos: ((m as Map)['min'] as num?)?.toInt() ?? 10, 
        quem: [for (final x in (m['quem'] as List?) ?? const []) '$x'], modo: '${m['modo'] ?? 'passeio'}', lugar: '${m['lugar'] ?? ''}', marca: m['marca'] == true,
        emCasa: m['casa'] == true, bike: m['bike'] == true, parado: (m['parado'] as num?)?.toInt() ?? 0, pausadaEm: DateTime.tryParse('${m['pausa']}'));
  }
  final DateTime de;
  final int minutos;
  /// Quem da casa foi junto, além da própria pessoa.
  final List<String> quem;
  final bool emCasa, bike;
  final String modo, lugar;

  /// Está marcando o caminho neste celular.
  final bool marca;

  /// Segundos de pausas que já terminaram.
  final int parado;
  final DateTime? pausadaEm;

  Map<String, dynamic> get json => {'de': de.toIso8601String(), 'min': minutos, 'quem': quem, 'modo': modo, 'lugar': lugar, 'marca': marca, 'casa': emCasa, 'bike': bike, 'parado': parado, 'pausa': pausadaEm?.toIso8601String()};

  int get total => minutos * 60;
  bool get pausada => pausadaEm != null;
  int andou(DateTime agora) => ((pausadaEm ?? agora).difference(de).inSeconds - parado).clamp(0, total);
  int falta(DateTime agora) => total - andou(agora);
  bool acabou(DateTime agora) => falta(agora) == 0;

  /// Em casa não tem caminho de volta: só o aviso do fim.
  DateTime? horaDeVoltar(DateTime agora) => emCasa || pausada || andou(agora) >= total ~/ 2 ? null : agora.add(Duration(seconds: total ~/ 2 - andou(agora)));
  DateTime? horaDoFim(DateTime agora) => pausada || acabou(agora) ? null : agora.add(Duration(seconds: falta(agora)));

  Caminhada pausar(DateTime agora) => pausada ? this : _com(parado, agora);
  Caminhada continuar(DateTime agora) => pausada ? _com(parado + agora.difference(pausadaEm!).inSeconds, null) : this;
  Caminhada _com(int p, DateTime? em) => Caminhada(de: de, minutos: minutos, quem: quem, emCasa: emCasa, bike: bike, modo: modo, lugar: lugar, marca: marca, parado: p, pausadaEm: em);
}

const passosEmCasa = [
  (1, 'Marche no lugar por 1 minuto.'),
  (2, 'Ande de um cômodo para outro por 2 minutos.'),
  (1, 'Sente e levante da cadeira, devagar, por 1 minuto.'),
  (1, 'Marche bem devagar por 1 minuto.'),
];

const falaChegou = 'Chegou! Muito bem.', falaVolta = 'Hora de voltar. Faça o mesmo caminho.';

/// O que o Ultrax diz neste momento.
String falaDaCaminhada(Caminhada c, DateTime agora) {
  final s = c.andou(agora);
  if (s >= c.total) return falaChegou;
  if (c.emCasa) {
    var ate = 0;
    for (final (min, texto) in passosEmCasa) {
      ate += min * 60;
      if (s < ate) return texto;
    }
  }
  final pedido = pedidoDoModo(c.modo, s);
  if (s >= c.total / 2 && (pedido.isEmpty || s < c.total / 2 + 60)) return falaVolta;
  if (pedido.isNotEmpty) return pedido;
  if (c.bike) return s < 60 ? 'Comece devagar, para esquentar as pernas.' : 'Pedale em um ritmo em que dê para conversar.';
  return s < 60 ? 'Comece devagar, para esquentar o corpo.' : 'Ande em um ritmo em que dê para conversar.';
}

/// Tempos para escolher, com o que combina com a última vez.
List<int> temposDeCaminhada(int proximo, {bool bike = false}) => {if (bike) ...[10, 20, 30, 45, 60] else ...[5, 10, 20, 30, 45], proximo}.toList()..sort();

/// Leve pede um pouco mais; pesado pede menos. Nunca passa de 45 minutos andando, nem de 60 pedalando.
int proximoTempo(int minutos, String como, {bool bike = false}) => switch (como) { 'leve' => minutos + 5, 'pesado' => minutos - 5, _ => minutos }.clamp(5, bike ? 60 : 45);

String relogioDe(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
