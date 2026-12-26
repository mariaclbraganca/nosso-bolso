/// Minha evolução: medidas, retratos do mês e o que esperar do corpo.
library;

import 'adaptacao.dart';
import 'movimentos.dart';
import 'perguntas.dart' show perguntasMente;

/// (nome, unidade, mínimo, máximo, como medir).
const medidas = <String, (String, String, double, double, String)>{
  'cintura': ('Cintura', 'cm', 40, 200, 'Fita na altura do umbigo, depois de soltar o ar.'),
  'braco': ('Braço', 'cm', 15, 70, 'Braço solto, no meio entre ombro e cotovelo.'),
  'coxa': ('Coxa', 'cm', 25, 110, 'Em pé, no meio entre quadril e joelho.'),
  'peso': ('Peso', 'kg', 30, 250, 'De manhã, com pouca roupa.'),
};
const sinaisDoDia = {'escada': 'Subir escada', 'carga': 'Carregar as compras', 'disp': 'Disposição durante o dia'};
const respostasSinais = ['Mais fácil', 'Igual', 'Mais difícil'];
const fasesDoCorpo = [
  ('Primeiras semanas', 'Força e equilíbrio melhoram antes de o corpo mudar por fora.'),
  ('Por volta de 9 semanas', 'O músculo começa a crescer. Em casa, com pouca carga, pode levar mais.'),
  ('Depois de 12 semanas', 'As mudanças ficam mais visíveis para quem mantém a rotina.'),
];
int faseDaSemana(int s) => s < 9 ? 0 : s < 13 ? 1 : 2;

String numero(num n) {
  final v = (n * 10).round() / 10;
  return v == v.roundToDouble() ? '${v.round()}' : '$v'.replaceAll('.', ',');
}

/// O retrato do mês: como se sente, o dia a dia e, só se quiser, as medidas.
class Retrato {
  const Retrato({required this.semana, this.mente = const [null, null, null], this.dia = const {}, this.medidas = const {}});
  factory Retrato.de(Map<String, dynamic> m) => Retrato(
        semana: (m['s'] as num?)?.round() ?? 1,
        mente: [for (final x in (m['m'] as List?) ?? const [null, null, null]) (x as num?)?.round()],
        dia: {for (final e in ((m['v'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).round()},
        medidas: {for (final e in ((m['med'] as Map?) ?? const {}).entries) '${e.key}': (e.value as num).toDouble()},
      );
  final int semana;
  final List<int?> mente;
  final Map<String, int> dia;
  final Map<String, double> medidas;
  Map<String, dynamic> get json => {'s': semana, 'm': mente, 'v': dia, 'med': medidas};
  Retrato com({List<int?>? mente, Map<String, int>? dia, Map<String, double>? medidas}) =>
      Retrato(semana: semana, mente: mente ?? this.mente, dia: dia ?? this.dia, medidas: medidas ?? this.medidas);
}

List<({int semana, double valor})> serieDe(List<Retrato> l, String k) => [
      for (final r in l)
        if (r.medidas[k] != null) (semana: r.semana, valor: r.medidas[k]!),
    ];

/// Diferença menor que 2 pode ser só do jeito de medir.
String leituraDaMedida(List<Retrato> l, String k) {
  final s = serieDe(l, k), u = medidas[k]!.$2;
  if (s.length < 2) return 'Este é o seu ponto de partida.';
  final d = s.last.valor - s.first.valor;
  if (d.abs() < 2) return 'Praticamente igual. Diferença pequena pode ser só do jeito de medir.';
  return '${numero(d.abs())} $u a ${d < 0 ? 'menos' : 'mais'} desde a semana ${s.first.semana}.';
}

/// null quando o texto está vazio; erro escrito quando não faz sentido.
({double? valor, String? erro}) lerMedida(String k, String texto) {
  final t = texto.trim().replaceAll(',', '.');
  final (_, u, de, ate, _) = medidas[k]!;
  if (t.isEmpty) return (valor: null, erro: null);
  final v = RegExp(r'^\d+(\.\d+)?$').hasMatch(t) ? double.parse(t) : null;
  if (v == null || v < de || v > ate) return (valor: null, erro: 'Confira: o valor costuma ficar entre ${numero(de)} e ${numero(ate)} $u.');
  return (valor: (v * 10).round() / 10, erro: null);
}

/// Uma vez por mês; ou já, quando a pessoa acabou de ligar uma medida.
bool horaDoRetrato(List<Retrato> l, int semana, Iterable<String> quer) =>
    l.isEmpty || semana - l.last.semana >= 4 || (quer.isNotEmpty && !quer.any((k) => serieDe(l, k).isNotEmpty));

/// Um retrato por semana: refazer troca o da mesma semana. O primeiro guarda
/// as respostas da entrevista como ponto de partida.
List<Retrato> guardarRetrato(List<Retrato> l, Retrato r, List<int?> menteInicial) {
  final base = l.isEmpty ? [Retrato(semana: 1, mente: menteInicial.isEmpty ? const [null, null, null] : menteInicial)] : [...l];
  final ultimo = base.last.mente;
  final novo = r.com(mente: [for (var i = 0; i < perguntasMente.length; i++) r.mente[i] ?? (i < ultimo.length ? ultimo[i] : null)]);
  if (base.length > 1 && base.last.semana == r.semana) base.removeLast();
  return [...base, novo];
}

/// Como o grupo começou e onde está: "Agachamento, 10 vezes".
String feitoNoGrupo(String g, int passo, int extra) {
  final m = movimentos[passosDoGrupo[g]![passo]]!;
  return '${m.nome}, ${m.segundos != null ? '${(m.segundos! + extra * 2.5).round()} s' : '${m.reps! + extra} vezes'}';
}

class ForcaDoGrupo {
  ForcaDoGrupo(this.grupo, Adaptacao a) : inicio = Grupo.inicial(grupo, a.perfil.niveisComeco[grupo]), agora = a.grupos[grupo]!;
  final String grupo;
  final Grupo inicio, agora;
  bool get passoNovo => agora.passo > inicio.passo;
  bool get subiu => passoNovo || (agora.passo == inicio.passo && agora.extra > inicio.extra);
  String get comeco => feitoNoGrupo(grupo, inicio.passo, inicio.extra);
  String get hoje => feitoNoGrupo(grupo, agora.passo, agora.extra);
}
