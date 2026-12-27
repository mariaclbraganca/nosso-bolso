/// A semana de treinos: o que já foi feito e o que falta. Perdeu um dia, ele
/// só anda para a frente; ninguém fica devendo.
library;

import '../horarios.dart';
import 'adaptacao.dart';
import 'perfil_treino.dart';

const nomeTipo = {'forca': 'Força', 'yoga': 'Yoga', 'respirar': 'Respiração', 'caminhada': 'Caminhada', 'bicicleta': 'Bicicleta', 'corda': 'Pular corda'};

DateTime segundaDe(DateTime d) => somaDias(soDia(d), 1 - d.weekday);

int diasEntre(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Segunda a sexta; vazio = livre.
List<String> modeloDaSemana(PerfilTreino p, int dias) => switch (dias) {
      2 => ['forca', '', '', 'yoga', ''],
      3 => ['forca', '', 'yoga', '', 'forca'],
      4 => ['forca', 'yoga', '', 'forca', 'yoga'],
      _ => ['forca', 'yoga', p.peso >= 1 || p.tem('respira', 'sim') ? 'respirar' : 'yoga', 'forca', 'yoga'],
    };

/// Um treino guardado no dia.
class TreinoFeito {
  TreinoFeito(this.dia, this.json);
  final DateTime dia;
  final Map<String, dynamic> json;
  String get pratica => '${json['p'] ?? ''}';
  String get titulo => '${json['t'] ?? ''}';
  int get minutos => (json['min'] as num?)?.round() ?? 0;
  bool get forca => json['forca'] == true;

  /// Corpo em movimento: respirar e a descoberta não contam como treino.
  bool get treino => pratica == 'forca' || pratica == 'yoga' || pratica == 'caminhada' || pratica == 'bicicleta' || pratica == 'corda';
}

class DiaDaSemana {
  const DiaDaSemana(this.dia, this.tipo, {this.feito = false, this.hoje = false, this.passou = false});
  final DateTime dia;
  final String tipo;
  final bool feito, hoje, passou;
}

/// Os sete dias: o que foi feito fica no lugar; o que falta ocupa os dias seguintes.
List<DiaDaSemana> semanaDe(DateTime agora, PerfilTreino p, Adaptacao a, List<TreinoFeito> treinos) {
  final hoje = soDia(agora), seg = segundaDe(hoje), n = hoje.weekday - 1;
  String feitoEm(int i) => treinos.where((t) => soDia(t.dia) == somaDias(seg, i) && nomeTipo.containsKey(t.pratica)).map((t) => t.pratica).fold('', (x, y) => x == 'forca' ? x : y);
  final feitos = [for (var i = 0; i < 7; i++) i <= n ? feitoEm(i) : ''];
  final modelo = [...modeloDaSemana(p, a.dias), '', ''], faltam = [for (final t in modelo) if (t.isNotEmpty) t];
  for (final f in feitos) {
    if (f.isNotEmpty && !faltam.remove(f) && faltam.isNotEmpty) faltam.removeLast();
  }
  final livres = [for (var i = n; i < 7; i++) if (feitos[i].isEmpty) i];
  // Primeiro os dias que o modelo já previa; se não couber, os outros.
  final dias = [for (final i in livres) if (modelo[i].isNotEmpty) i];
  for (final i in livres) {
    if (dias.length < faltam.length && !dias.contains(i)) dias.add(i);
  }
  dias.sort();
  final plano = {for (var k = 0; k < faltam.length && k < dias.length; k++) dias[k]: faltam[k]};
  return [
    for (var i = 0; i < 7; i++)
      DiaDaSemana(somaDias(seg, i), feitos[i].isNotEmpty ? feitos[i] : plano[i] ?? '', feito: feitos[i].isNotEmpty, hoje: i == n, passou: i < n),
  ];
}

/// O que cuidar hoje. Em dia livre, algo leve; força nunca em dois dias seguidos.
String tipoDeHoje(DateTime agora, List<DiaDaSemana> semana, List<TreinoFeito> treinos) {
  final d = semana.firstWhere((x) => x.hoje), ontem = somaDias(soDia(agora), -1);
  final tipo = d.feito || d.tipo.isEmpty ? 'yoga' : d.tipo;
  return tipo == 'forca' && treinos.any((t) => t.forca && soDia(t.dia) == ontem) ? 'yoga' : tipo;
}

/// Confere o tempo que passou desde a última vez: semanas fechadas e ausência.
/// Não grava nada; repetir dá sempre o mesmo resultado.
void passarOTempo(Adaptacao a, PerfilTreino p, List<TreinoFeito> treinos, DateTime agora, {DateTime? comecou}) {
  final so = [for (final t in treinos) if (t.treino) t], atual = segundaDe(agora);
  final ultimo = so.isEmpty ? comecou : so.map((t) => t.dia).reduce((x, y) => x.isAfter(y) ? x : y);
  if (ultimo == null) return;
  final parado = diasEntre(ultimo, agora);
  if (parado >= 7) {
    if (so.isNotEmpty && a.semVolta != chaveDia(ultimo)) a.ausencia(parado);
    a.fechada = atual;
    return;
  }
  // A primeira semana só conta inteira.
  final inicio = segundaDe(comecou ?? ultimo);
  var s = a.fechada ?? (diasEntre(inicio, comecou ?? ultimo) <= 1 ? inicio : somaDias(inicio, 7));
  for (var n = 0; s.isBefore(atual) && n < 12; n++, s = somaDias(s, 7)) {
    final dias = {for (final t in so) if (!t.dia.isBefore(s) && t.dia.isBefore(somaDias(s, 7))) soDia(t.dia)}.length;
    a.fecharSemana(dias, modeloDaSemana(p, a.dias).where((x) => x == 'forca' || x == 'yoga').length);
  }
  a.fechada = s.isBefore(atual) ? atual : s;
}

/// Semana do plano, começando em 1.
int numeroDaSemana(DateTime? comecou, DateTime agora) => comecou == null ? 1 : diasEntre(segundaDe(comecou), agora) ~/ 7 + 1;
