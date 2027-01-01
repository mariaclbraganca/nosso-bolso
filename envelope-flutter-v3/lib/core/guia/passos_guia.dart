/// Monta o dia: uma coisa depois da outra. Se uma atrasa, as próximas andam;
/// o que não cabe sem tirar do sono fica para outro dia.
library;

import 'dia_servicos.dart';
import 'rotina.dart';
import 'servicos.dart';

/// Os assuntos que a pessoa pode desligar, com o nome que aparece.
const tiposDeAviso = {
  'agua': 'Água', 'comer': 'Comer', 'manha': 'Manhã', 'almoco': 'Volta do almoço', 'chegada': 'Chegada em casa', 'conta': 'Contas', 'mexer': 'Exercício',
  'estudo': 'Estudo', 'reuniao': 'Reunião', 'noite': 'Noite', 'pausa': '', 'foco': 'Trabalho e aula', 'casa': 'Casa e cachorros',
};

class PassoGuia {
  const PassoGuia(this.chave, this.inicio, this.minutos, this.tipo, this.quem, this.titulo, this.texto, {this.afazer = ''});
  final String chave, tipo;
  final int inicio, minutos;

  /// O mascote responsável, pelo nome.
  final String quem;
  final String titulo, texto;

  /// A chave do afazer que entrou neste horário livre; vazio nos outros passos.
  final String afazer;
  int get fim => inicio + minutos;
  bool get refeicao => tipo == 'comer';
  bool get estudo => tipo == 'estudo';
}

/// O que muda de um dia para o outro e vem dos outros módulos.
class DadosGuia {
  const DadosGuia({this.exercicio = 'Exercício', this.minutosExercicio = 15, this.textoExercicio = 'Eu mostro, você faz.', this.podeBicicleta = true, this.comidas = const {}, this.pausa = '', this.reuniao, this.contas = 0, this.lazer = ''});
  final String exercicio, textoExercicio;
  final int minutosExercicio;
  final bool podeBicicleta;

  /// {cafe, alm, lanche, jantar: o que comer}. Sem a chave, a refeição não entra.
  final Map<String, String> comidas;

  /// O nome da página liberada para a conta; vazio = não há.
  final String pausa;

  /// Minuto da reunião da família, quando é hoje.
  final int? reuniao;
  final int contas;
  final String lazer;
}

String _frase(String t) => t.endsWith('.') ? t : '$t.';

List<PassoGuia> passosDoDia(Rotina r, DateTime dia, {DiaGuia d = const DiaGuia(), DadosGuia x = const DadosGuia()}) {
  if (r.servicos) return passosDeServicos(r, dia, d: d, x: x);
  final l = <PassoGuia>[], sabado = dia.weekday == DateTime.saturday, domingo = dia.weekday == DateTime.sunday, util = r.fora && !sabado && !domingo;
  final acorda = r.hora('acorda'), volta = r.hora('volta'), chega = r.hora('chega'), deita = r.hora('deita'), reuniao = x.reuniao;
  var t = 0;
  void em(int m, String k, int dur, String tipo, String quem, String titulo, String texto) {
    final i = m + d.atraso(k);
    l.add(PassoGuia(k, i, dur, tipo, quem, titulo, texto));
    t = i + dur;
  }

  void comer(int m, String k, int dur, String titulo) {
    if (x.comidas[k] case final c?) em(m, k, dur, 'comer', 'raposa', titulo, _frase(c));
  }

  void mexer(int m) {
    final passeio = sabado && r.bicicletaNoSabado && x.podeBicicleta && !const ['dor', 'tenso'].contains(d.como), curto = d.leve || const ['cansa', 'dor', 'animo'].contains(d.como);
    t = m;
    if (d.bike && !passeio && x.podeBicicleta) {
      em(t, 'bike', 30, 'mexer', 'ultrax', 'Bicicleta', 'Primeiro ela, enquanto está claro. Leve, com capacete e água.');
      t += 5;
    }
    passeio
        ? em(t, 'mexer', curto ? 15 : 40, 'mexer', 'ultrax', 'Bicicleta', 'Passeio leve, dando para conversar. Capacete e água.')
        : em(t, 'mexer', d.leve && x.minutosExercicio > 5 ? 5 : x.minutosExercicio, 'mexer', 'ultrax', x.exercicio, x.textoExercicio);
  }

  void estudar(int m) {
    t = m;
    final dur = d.leve ? 15 : 50;
    for (final (i, k) in materiasDoDia(r, dia, leve: d.leve).indexed) {
      var ini = t + (i > 0 ? 10 : 0);
      if (reuniao != null && ini + d.atraso(k) < reuniao + 30 && ini + d.atraso(k) + dur > reuniao) ini = reuniao + 35;
      if (ini + dur + d.atraso(k) > deita - 75) continue;
      final e = estudos[k]!;
      em(ini, k, dur, 'estudo', 'happy', k == 'cur' && r.curso.isNotEmpty ? r.curso : e.$1, e.$2);
    }
  }

  em(acorda, 'bom', 0, 'manha', 'sweet', 'Beber água', 'Bom dia! Um copo antes de qualquer coisa.');
  comer(acorda + 5, 'cafe', 10, 'Café da manhã');
  if (util) {
    em(r.hora('sai'), 'sair', 0, 'manha', 'sweet', 'Sair de casa', x.comidas['lanche'] == null ? 'Chave, carteira, celular e água.' : 'Chave, carteira, celular, água e o lanche.');
    comer(volta - 70, 'alm', 30, 'Almoço em casa');
    em(volta - 35, 'soneca', 10, 'almoco', 'rabbit', 'Descansar', 'Dez minutos de olhos fechados. Eu chamo você.');
    em(volta - 10, 'volta', 0, 'almoco', 'rabbit', 'Voltar ao trabalho', 'Beba água e vá com calma.');
    if (chega - volta > 120) comer(volta + (chega - volta) * 3 ~/ 5 ~/ 15 * 15, 'lanche', 10, 'Lanche da tarde');
    em(chega, 'chegou', 10, 'chegada', 'rabbit', 'Seus 10 minutos', 'Você chegou. Agora ninguém precisa de você.');
    if (x.contas > 0) em(chega + 12, 'conta', 5, 'conta', 'geronimo', x.contas == 1 ? 'Uma conta para olhar' : '${x.contas} contas para olhar', x.contas == 1 ? 'Ela vence hoje ou já venceu.' : 'Elas vencem hoje ou já venceram.');
    mexer(chega + 25);
    em(t + 5, 'banho', 20, 'chegada', 'sweet', 'Banho', 'O trabalho do dia fica no ralo.');
    final cedo = chega + (r.horasNaSemana == 3 ? 85 : 115);
    comer(cedo > t + 10 ? cedo : t + 10, 'jantar', 30, 'Jantar');
    estudar(t + 15);
  } else {
    domingo ? mexer(acorda + 90) : estudar(acorda + 60);
    if (x.contas > 0) em(t + 5, 'conta', 5, 'conta', 'geronimo', x.contas == 1 ? 'Uma conta para olhar' : '${x.contas} contas para olhar', x.contas == 1 ? 'Ela vence hoje ou já venceu.' : 'Elas vencem hoje ou já venceram.');
    comer(t + 15 > 735 ? t + 15 : 735, 'alm', 40, 'Almoço');
    em(t + 5, 'soneca', 10, 'almoco', 'rabbit', 'Descansar', 'Dez minutos de olhos fechados. Eu chamo você.');
    comer(930, 'lanche', 10, 'Lanche da tarde');
    if (!domingo) {
      mexer(990);
      em(t + 5, 'banho', 20, 'chegada', 'sweet', 'Banho', 'Sem pressa hoje.');
    }
    comer(1150, 'jantar', 30, 'Jantar');
  }
  if (reuniao != null) em(reuniao, 'reuniao', 30, 'reuniao', 'happy', 'Reunião da família', 'O relatório já está pronto.');
  l.sort((a, b) => a.inicio.compareTo(b.inicio));
  t = l.last.fim;
  if (deita - 60 - t >= 30) {
    em(t + 5, 'livre', deita - 70 - t > 60 ? 60 : deita - 70 - t, 'livre', 'sweet', 'Tempo livre', x.lazer.isEmpty ? 'Família, filme ou nada. Sem culpa.' : 'Você escolheu: ${_frase(x.lazer)}');
  }
  em(deita - 60, 'cabeca', 10, 'noite', 'rabbit', 'Tirar da cabeça', 'O que está pesando? A gente guarda para amanhã.');
  em(deita - 30, 'luz', 10, 'noite', 'rabbit', 'Luz baixa', 'Celular longe da cama. Eu continuo cuidando.');
  if (x.pausa.isNotEmpty) em(deita - 15, 'p3', 10, 'pausa', 'ultrax', x.pausa, 'Vá para o quarto e faça agora. Depois, é só dormir.');
  em(deita, 'deitar', 0, 'noite', 'rabbit', 'Deitar', 'Boa noite. Até ${horaDita(acorda)}, nenhum aviso.');
  return l..sort((a, b) => a.inicio.compareTo(b.inicio));
}

/// O que fazer agora: o último que já começou e ainda faz sentido; senão, o
/// próximo. O que passou faz tempo não cobra ninguém.
PassoGuia? passoDeAgora(List<PassoGuia> l, DiaGuia d, int minuto) {
  final faltam = [for (final p in l) if (!d.acabou(p.chave)) p];
  final agora = faltam.where((p) => p.inicio <= minuto && minuto <= p.fim + 60).lastOrNull;
  return agora ?? faltam.where((p) => p.inicio > minuto).firstOrNull;
}

/// Até que minuto este passo ainda pode começar.
int _limite(String k, Rotina r, bool util) {
  if (util) {
    switch (k) {
      case 'bom' || 'cafe':
        return r.hora('sai');
      case 'alm' || 'soneca':
        return r.hora('volta') - 5;
      case 'lanche':
        return r.hora('chega');
    }
  }
  final deita = r.hora('deita');
  return switch (k) { 'p3' => deita + 15, 'luz' => deita, 'cabeca' => deita - 20, _ => deita - 75 };
}

/// Mais 15 minutos a partir de [minuto] ainda cabem?
bool cabeAdiar(PassoGuia p, Rotina r, DateTime dia, int minuto) =>
    (p.inicio > minuto ? p.inicio : minuto) + 15 + p.minutos <= _limite(p.chave, r, r.fora && dia.weekday <= DateTime.friday);

/// Quanto somar ao atraso para o passo voltar daqui a 15 minutos.
int quantoAdiar(PassoGuia p, int minuto) => (p.inicio > minuto ? p.inicio : minuto) + 15 - p.inicio;
