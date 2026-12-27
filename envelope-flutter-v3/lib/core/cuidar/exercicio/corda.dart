/// Pular corda como uma viagem: cada 5 segundos pulando valem uma estrela, e as
/// estrelas levam do quintal até Saturno. Nada se perde, nem quem tropeça.
library;

import '../horarios.dart';
import 'perfil_treino.dart';
import 'semana_treino.dart';

enum FaseCorda { aquece, pula, descansa, solta }

typedef Trecho = ({FaseCorda fase, int segundos, int rodada});

/// (pulando, descansando) em cada nível.
const niveisDaCorda = [(15, 45), (20, 40), (25, 35), (30, 30), (40, 20)];
const rodadasDaCorda = [3, 5, 8], diasDaCorda = [1, 2, 3];
const segundosPorEstrela = 5, segundosAquecendo = 40, segundosSoltando = 30;

/// Onde a viagem passa, com as estrelas que levam até lá e a corda que se ganha.
const lugaresDaCorda = <({String nome, int estrelas, String corda, int cor, String frase})>[
  (nome: 'Quintal', estrelas: 0, corda: 'Laranja', cor: 0xFFF28C28, frase: 'Toda viagem começa em casa.'),
  (nome: 'Copa da árvore', estrelas: 8, corda: 'Verde', cor: 0xFF4C9A2A, frase: 'Você já passou da copa da árvore!'),
  (nome: 'Telhado', estrelas: 24, corda: 'Vermelha', cor: 0xFFC8402F, frase: 'Dá para ver a rua inteira daqui.'),
  (nome: 'Alto da serra', estrelas: 48, corda: 'Azul', cor: 0xFF1F5FBF, frase: 'Chegou no alto da serra!'),
  (nome: 'Nuvens', estrelas: 80, corda: 'Branca', cor: 0xFFFFFFFF, frase: 'As nuvens são macias.'),
  (nome: 'Arco-íris', estrelas: 120, corda: 'Rosa', cor: 0xFFE05A9C, frase: 'Você escorregou no arco-íris!'),
  (nome: 'Avião', estrelas: 170, corda: 'Turquesa', cor: 0xFF17A2A2, frase: 'Você alcançou o avião!'),
  (nome: 'Céu estrelado', estrelas: 230, corda: 'Amarela', cor: 0xFFFFD23F, frase: 'Agora você está entre as estrelas.'),
  (nome: 'Lua', estrelas: 300, corda: 'Prata', cor: 0xFFD5DCE6, frase: 'Você pulou até a Lua!'),
  (nome: 'Saturno', estrelas: 400, corda: 'Dourada', cor: 0xFFE8B23A, frase: 'Saturno! O mapa inteiro é seu.'),
];

/// O último lugar alcançado com estas estrelas.
int lugarCom(int estrelas) => lugaresDaCorda.lastIndexWhere((l) => estrelas >= l.estrelas);

/// Quanto do caminho até o próximo lugar já foi feito; 1 no fim do mapa.
double caminhoAte(int estrelas) {
  final i = lugarCom(estrelas);
  if (i == lugaresDaCorda.length - 1) return 1;
  final a = lugaresDaCorda[i].estrelas, b = lugaresDaCorda[i + 1].estrelas;
  return (estrelas - a) / (b - a);
}

/// O que a pessoa guardou: estrelas, metas, nível e a cor da corda.
class Corda {
  Corda.de(Object? j) : _m = j is Map ? j.cast<String, dynamic>() : const {};
  final Map<String, dynamic> _m;
  int _n(String k, int padrao, int de, int ate) => ((_m[k] as num?)?.toInt() ?? padrao).clamp(de, ate);
  int get estrelas => _n('est', 0, 0, 1 << 30);
  int get rodadas => rodadasDaCorda.contains(_m['rod']) ? _m['rod'] as int : 3;
  int get dias => _n('dias', 2, 1, 3);
  int get nivel => _n('niv', 0, 0, niveisDaCorda.length - 1);
  int get lugar => lugarCom(estrelas);

  /// Só vale cor já ganha.
  int get cor => _n('cor', 0, 0, lugar);
  Map<String, dynamic> com(Map<String, dynamic> campos) => {..._m, ...campos};
}

/// A rodada inteira: aquecer, pular e descansar, soltar o corpo.
class JogoCorda {
  JogoCorda({required int nivel, required this.rodadas, this.semPulo = false}) {
    final (pula, descansa) = niveisDaCorda[nivel];
    trechos = [
      (fase: FaseCorda.aquece, segundos: segundosAquecendo, rodada: 0),
      for (var r = 1; r <= rodadas; r++) ...[
        (fase: FaseCorda.pula, segundos: pula, rodada: r),
        if (r < rodadas) (fase: FaseCorda.descansa, segundos: descansa, rodada: r),
      ],
      (fase: FaseCorda.solta, segundos: segundosSoltando, rodada: rodadas),
    ];
  }
  final int rodadas;
  final bool semPulo;
  late final List<Trecho> trechos;
  int get total => trechos.fold(0, (s, t) => s + t.segundos);

  /// Em que trecho está neste segundo, e quanto falta nele.
  ({Trecho trecho, int indice, int falta}) em(int s) {
    var antes = 0;
    for (final (i, t) in trechos.indexed) {
      if (s < antes + t.segundos) return (trecho: t, indice: i, falta: antes + t.segundos - s);
      antes += t.segundos;
    }
    return (trecho: trechos.last, indice: trechos.length - 1, falta: 0);
  }

  int pulados(int s) {
    var antes = 0, n = 0;
    for (final t in trechos) {
      if (t.fase == FaseCorda.pula) n += (s - antes).clamp(0, t.segundos);
      antes += t.segundos;
    }
    return n;
  }

  int estrelas(int s) => pulados(s) ~/ segundosPorEstrela;
}

const falasPulando = [
  'Pule baixinho, com os dois pés. Se tropeçar, é só continuar.',
  'Quem gira a corda é o punho. Cotovelos perto do corpo.',
  'Joelhos macios e olhar para a frente.',
];
const falaAquecer = 'Vamos aquecer. Marche no lugar e gire os punhos.', falaSemPulo = 'Passo leve no lugar, girando as mãos. Sem pular.';
const falaDescansar = 'Descanse. Ande devagar e respire.', falaSoltar = 'Muito bem! Agora solte as pernas e respire.';

String falaDaCorda(Trecho t, {bool semPulo = false}) => switch (t.fase) {
      FaseCorda.aquece => falaAquecer,
      FaseCorda.pula => semPulo ? falaSemPulo : falasPulando[(t.rodada - 1) % falasPulando.length],
      FaseCorda.descansa => falaDescansar,
      FaseCorda.solta => falaSoltar,
    };

/// Impacto não combina com estas dores nem com quem treina no passo mais leve.
bool cordaSemPulo(PerfilTreino p, DiaTreino d) => p.leve || const ['joelhos', 'quadril', 'lombar'].any((x) => p.dores.contains(x) || d.dorHoje.contains(x));

/// Dias desta semana em que a pessoa pulou.
int diasPulados(List<TreinoFeito> treinos, DateTime agora) =>
    {for (final t in treinos) if (t.pratica == 'corda' && !t.dia.isBefore(segundaDe(agora))) chaveDia(t.dia)}.length;

/// As pernas pedem um dia de folga entre um dia de corda e outro.
bool pulouOntem(List<TreinoFeito> treinos, DateTime agora) => treinos.any((t) => t.pratica == 'corda' && diasEntre(t.dia, agora) == 1);

/// Leve sobe um nível, pesado desce um; na medida, fica.
int proximoNivel(int nivel, String como) => (nivel + switch (como) { 'leve' => 1, 'pesado' => -1, _ => 0 }).clamp(0, niveisDaCorda.length - 1);
