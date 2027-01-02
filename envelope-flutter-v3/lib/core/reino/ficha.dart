/// Cadastro único da Vila: cada castelo é uma ficha. Mapa, lista e porta leem daqui.
/// Castelo novo = uma ficha a mais no fim da lista; nada mais muda.
library;

import 'mapa.dart';

enum Guardiao { astrix, raposa, ultrax, rabbit, geronimo, happy, sweet }

/// Jeito de andar: passo (px por segundo), descanso entre passeios (segundos) e pulinho.
class Jeito {
  const Jeito(this.passo, this.descansoDe, this.descansoAte, this.pulo, {this.louco = false});
  final double passo, descansoDe, descansoAte, pulo;
  final bool louco;
}

/// [olha]: para que lado o desenho está virado (-1 esquerda, 1 direita, 0 de frente).
class DadosDoGuardiao {
  const DadosDoGuardiao(this.nome, this.olha, this.jeito, {this.mora});
  final String nome;
  final int olha;
  final Jeito jeito;
  final String? mora;
}

const guardioes = <Guardiao, DadosDoGuardiao>{
  Guardiao.astrix: DadosDoGuardiao('Astrix', -1, Jeito(36, 1.5, 4, 3)),
  Guardiao.raposa: DadosDoGuardiao('Raposinha', 0, Jeito(32, 2, 5, 3)),
  Guardiao.ultrax: DadosDoGuardiao('Ultrax', 1, Jeito(48, 1, 3, 4)),
  Guardiao.rabbit: DadosDoGuardiao('Rabbit', 0, Jeito(34, 2, 5, 9)),
  Guardiao.geronimo: DadosDoGuardiao('Geronimo', -1, Jeito(120, .2, .9, 6, louco: true), mora: 'lazer'),
  Guardiao.happy: DadosDoGuardiao('Happy', -1, Jeito(38, 1.5, 4, 4)),
  Guardiao.sweet: DadosDoGuardiao('Sweet', -1, Jeito(24, 3, 7, 2)),
};

/// [show]: a entrada é um espetáculo (o guardião vem pela estrada e entra em piruetas).
class Ficha {
  const Ficha(this.id, this.nome, this.guardiao, {this.show = false});
  final String id, nome;
  final Guardiao guardiao;
  final bool show;
}

/// A ordem é o lugar no mapa. Nunca reordenar: só acrescentar no fim.
const fichasDoReino = <Ficha>[
  Ficha('familia', 'Salão Encantado', Guardiao.geronimo, show: true),
  Ficha('bolso', 'Nosso Bolso', Guardiao.astrix),
  Ficha('alimentacao', 'Cozinha da Raposinha', Guardiao.raposa),
  Ficha('exercicios', 'Exercícios', Guardiao.ultrax),
  Ficha('mente', 'Jardim da Calma', Guardiao.rabbit),
  Ficha('lazer', 'Torre dos Sonhos', Guardiao.geronimo),
  Ficha('guia', 'Meu Dia', Guardiao.happy),
  Ficha('afazeres', 'Missões', Guardiao.sweet),
];

int indiceDaFicha(String id) => fichasDoReino.indexWhere((f) => f.id == id);
Lugar lugarDaFicha(String id) => lugar(indiceDaFicha(id));

/// Castelo onde o guardião mora. Quem cuida de dois mora em um só.
int casteloDoGuardiao(Guardiao g) {
  final mora = guardioes[g]!.mora;
  return fichasDoReino.indexWhere((f) => mora != null ? f.id == mora : f.guardiao == g);
}

/// Ponto onde o guardião fica quando está em casa, ao lado do castelo.
(double, double) casaDoGuardiao(Guardiao g) {
  final i = casteloDoGuardiao(g), p = lugar(i);
  return i == 0 ? (286, fy + 16) : (p.x + (p.direita ? -70 : 70), p.y + 16);
}
