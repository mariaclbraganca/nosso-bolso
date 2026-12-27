/// Os jeitos de passear, os passeios em família e o resumo do mês.
library;

import '../horarios.dart';
import 'semana_treino.dart';

const modosDePasseio = {
  'passeio': ('Só passear', 'No seu ritmo, sem cobrança'),
  'ritmo': ('Rápido e devagar', '2 minutos mais rápido, 3 mais devagar'),
  'olhar': ('Reparar no caminho', 'O Ultrax pede para achar uma coisa por vez'),
  'lugar': ('Ir a um lugar', 'Eu guardo o nome, não o endereço'),
};

const maisRapido = 'Agora 2 minutos mais rápido.', maisDevagar = 'Agora 3 minutos mais devagar.';
const reparar = ['Ache três tons de verde.', 'Escute: qual som está mais longe?', 'Procure um passarinho.', 'Sinta o vento no rosto.', 'Repare em uma casa bonita.'];

/// O que o modo pede neste segundo; vazio nos modos sem pedido.
String pedidoDoModo(String modo, int s) => switch (modo) {
      'ritmo' when s >= 120 => (s - 120) % 300 < 120 ? maisRapido : maisDevagar,
      'olhar' when s >= 60 => reparar[(s - 60) ~/ 300 % reparar.length],
      _ => '',
    };

/// Os segundos em que o pedido muda, para o celular avisar no bolso.
List<(int, String)> trocasDoModo(String modo, int total) {
  final l = <(int, String)>[];
  var antes = '';
  for (var s = 0; s < total - 30; s += 10) {
    final p = pedidoDoModo(modo, s);
    if (p.isNotEmpty && p != antes && (s - total ~/ 2).abs() > 40) l.add((s, p));
    antes = p;
  }
  return l;
}

const _passeios = {'caminhada', 'bicicleta'};
const ridesPorConferencia = 10;

class ResumoPasseios {
  ResumoPasseios(List<TreinoFeito> treinos, DateTime agora, {DateTime? conferida})
      : doMes = [for (final t in treinos) if (_passeios.contains(t.pratica) && t.dia.year == agora.year && t.dia.month == agora.month) t],
        pedaladas = treinos.where((t) => t.pratica == 'bicicleta' && (conferida == null || t.dia.isAfter(soDia(conferida)))).length;
  final List<TreinoFeito> doMes;

  /// Desde a última conferência da bicicleta.
  final int pedaladas;
  bool get conferirBike => pedaladas >= ridesPorConferencia;
  int get minutos => doMes.fold(0, (s, t) => s + t.minutos);
  int get maior => doMes.fold(0, (m, t) => t.minutos > m ? t.minutos : m);

  /// O lugar que mais apareceu; vazio se nenhum foi dito.
  String get lugar {
    final n = <String, int>{};
    for (final t in doMes) {
      final l = '${t.json['lugar'] ?? ''}';
      if (l.isNotEmpty) n[l] = (n[l] ?? 0) + 1;
    }
    return n.isEmpty ? '' : (n.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }
}

/// O passeio que alguém da casa contou, para pôr no dia de quem foi junto.
/// null quando já está lá, ou quando a própria pessoa também anotou o mesmo.
Map<String, dynamic>? passeioRecebido(List<Map<String, dynamic>> doDia, Map<String, dynamic> d, String de) {
  final p = d['bike'] == true ? 'bicicleta' : 'caminhada', min = (d['min'] as num?)?.toInt() ?? 0;
  if (min < 1 || doDia.any((t) => t['id'] == d['id'])) return null;
  if (doDia.any((t) => t['p'] == p && t['quem'] == true && ((t['min'] as num? ?? 0) - min).abs() <= 10)) return null;
  return {'id': d['id'], 'p': p, 'y': '', 't': p == 'bicicleta' ? 'Bicicleta' : 'Caminhada', 'min': min, 'forca': false, 'gosto': '', 'parou': false, 'como': 'familia', 'de': de};
}

/// "2h50", "45 minutos".
String tempoDito(int m) => m < 60 ? '$m minutos' : '${m ~/ 60}h${m % 60 == 0 ? '' : (m % 60).toString().padLeft(2, '0')}';

/// A mensagem para mandar a alguém: quem escolhe e envia é a pessoa.
String mensagemDeSaida(DateTime agora, int minutos, {required bool bike}) {
  final v = agora.add(Duration(minutes: minutos + 10));
  return 'Saí para ${bike ? 'pedalar' : 'andar'}. Volto perto das ${v.hour}h${v.minute == 0 ? '' : v.minute.toString().padLeft(2, '0')}.';
}
