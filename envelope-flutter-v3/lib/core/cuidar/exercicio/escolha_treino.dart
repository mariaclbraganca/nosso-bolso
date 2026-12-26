/// O cuidado do dia. A ordem das regras: segurança, recuperação, como a pessoa
/// chega, equilíbrio da semana e fase.
library;

import '../alimentos.dart' show junta;
import 'adaptacao.dart';
import 'movimentos.dart';
import 'perfil_treino.dart';

const jeitosDeChegar = {'cansa': 'Com cansaço', 'tenso': 'Com tensão', 'animo': 'Sem ânimo', 'bem': 'Bem', 'dor': 'Com dor'};

class Sugestao {
  const Sugestao(this.pratica, this.yoga, this.minutos, this.porque, {this.aula});

  /// forca, yoga, respirar ou pausa.
  final String pratica, yoga;
  final int minutos;
  final List<String> porque;

  /// Aula em vídeo, quando a pessoa preferiu uma.
  final ({String id, String titulo})? aula;

  String get titulo => aula != null
      ? 'Aula: ${aula!.titulo}'
      : switch (pratica) { 'forca' => 'Força de corpo todo', 'yoga' => roteirosYoga[yoga]!.$1, 'pausa' => 'Pausa', _ => 'Respiração para acalmar' };
}

class Escolha {
  Escolha(this.p, this.a, this.dia);
  final PerfilTreino p;
  final Adaptacao a;
  final DiaTreino dia;

  bool pode(String m) => serve(m, p, dia);

  String get yogaDoPerfil => p.tem('quando', 'dormir') ? 'noite' : p.sentadoDemais ? 'quadril' : 'acordar';

  /// Do passo atual para baixo; o que faltou no último treino vem primeiro.
  List<String> movimentosDeForca() {
    List<String> abaixo(String g) => passosDoGrupo[g]!.sublist(0, a.passo(g) + 1).reversed.toList();
    double peso(String g) => a.falta.contains(g) ? -1 : a.grupos[g]!.vez * 2 + ((p.niveis[g] ?? 0) < 0 ? 0 : 1);
    final l = <(String, List<String>)>[
      ('pernas', [...abaixo('pernas'), 'agacha', 'ponte']), ('empurrar', abaixo('empurrar')), ('costas', ['superh', 'perdig']),
      ('abdomen', abaixo('abdomen')), ('quadril', ['ponte']),
    ];
    final ordem = {for (final (i, g) in l.indexed) g.$1: i};
    l.sort((x, y) {
      final c = peso(x.$1).compareTo(peso(y.$1));
      return c != 0 ? c : ordem[x.$1]!.compareTo(ordem[y.$1]!);
    });
    final out = <String>[];
    for (final (_, ms) in l) {
      final m = ms.where((x) => pode(x) && !out.contains(x)).firstOrNull;
      if (m != null) out.add(m);
    }
    return out;
  }

  Sugestao sugerir(String chegou) {
    final pq = <String>[];
    var pr = dia.tipo, d = a.dur, y = yogaDoPerfil;
    Sugestao fim() => Sugestao(pr, y, d < 3 ? 3 : d, pq);
    if (p.alerta) {
      pr = 'respirar';
      d = 3;
      pq.add('Você marcou um cuidado de saúde. Até falar com um médico, só respiração.');
      return fim();
    }
    if (dia.jejumLongo) {
      if (pr == 'forca') pq.add('A força fica para perto da sua refeição.');
      pq.insert(0, 'O Jejum avisou: ${dia.horasSemComer} horas sem comer. Hoje vai leve, sem cabeça para baixo.');
      if (pr != 'respirar') pr = 'yoga';
      y = 'costas';
      d = d < 10 ? d : 10;
    }
    if (chegou == 'dor') {
      pr = 'yoga';
      y = 'costas';
      d = a.curto;
      pq.add('Você chegou com dor${dia.dorHoje.isEmpty ? '' : ' em: ${dia.dorHoje.map(regiao).join(', ')}'}. Tirei o que poderia incomodar.');
    } else if (chegou == 'tenso') {
      pr = 'yoga';
      y = 'costas';
      pq.add('Com tensão, soltar costas e ombros costuma ajudar mais do que fazer força.');
    } else if (chegou == 'cansa') {
      d = a.curto;
      pq.add(pr == 'forca' ? 'É dia de força, mas você está com cansaço: fica só a versão curta.' : 'Com cansaço, a versão curta basta.');
    } else if (chegou == 'animo') {
      d = a.curto;
      pq.add('Sem ânimo, o combinado é só começar. Pode parar quando quiser.');
    } else if (pq.isEmpty) {
      pq.add(pr == 'forca' ? 'Você chegou bem e hoje é dia de força.' : 'Hoje é dia de ${pr == 'yoga' ? 'yoga' : 'respirar'} na sua semana.');
    }
    if (dia.semanaCheia && chegou != 'bem') {
      pr = 'respirar';
      pq
        ..clear()
        ..add('Sua semana está cheia. Três minutos de respiração antes de tudo.');
    }
    if (a.volta > 0) {
      d = a.curto;
      pq.add('Você está voltando, então recomeço mais leve.');
    } else if (pr == 'forca' && a.novo.isNotEmpty) {
      pq.add('Ajustei pelo último treino. ${a.novo}');
    }
    if (pr == 'forca' && a.falta.isNotEmpty) {
      pq.add('Começo por ${junta([for (final g in a.falta) nomeDoGrupo[g]!.toLowerCase()])}, que faltou da última vez.');
    }
    if (dia.comeuHaPouco && pr != 'respirar') {
      pr = 'respirar';
      pq
        ..clear()
        ..add('A Alimentação avisou: você comeu há pouco. Agora só respiração; o treino combina melhor daqui a uma hora.');
    }
    if (pr == 'respirar') d = 3;
    if (pr == 'forca' && movimentosDeForca().length < 2) {
      pr = 'yoga';
      y = 'noite';
      pq.add('Com as dores que você marcou, sobrou pouca força segura. Troquei por yoga.');
    }
    if (pr != 'respirar' && p.dores.isNotEmpty) pq.add('Protegi: ${p.dores.map(regiao).join(', ')}.');
    return fim();
  }

  /// Por que cada prática pode estar fechada agora; vazio = liberada.
  String travaForca() => p.alerta
      ? 'Depois de falar com um médico'
      : dia.jejumLongo
          ? 'Depois da sua refeição'
          : dia.comeuHaPouco
              ? 'Daqui a uma hora, você comeu há pouco'
              : movimentosDeForca().length < 2
                  ? 'Pouca opção segura com essas dores'
                  : '';
  String travaYoga() => p.alerta ? 'Depois de falar com um médico' : '';
}
