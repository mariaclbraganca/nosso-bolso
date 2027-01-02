/// Como um guardião aparece num instante, e os objetos da cena dele.
library;

/// Um objeto desenhado da cena (maçã, corda, peso). Fica no espaço do guardião:
/// pés em (0, 0), cabeça para cima. [d] é um caminho em texto; cores em ARGB.
class Peca {
  const Peca(this.d, {this.cor, this.linha, this.traco = 0, this.alfa = 1, this.giro = 0, this.gx = 0, this.gy = 0, this.tx = 0, this.ty = 0, this.recorte});
  final String d;
  final int? cor, linha;
  final double traco, alfa, giro, gx, gy, tx, ty;
  final String? recorte;
}

String oval(num x, num y, num rx, num ry) => 'M${x - rx} ${y}a$rx $ry 0 1 0 ${2 * rx} 0a$rx $ry 0 1 0 ${-2 * rx} 0z';
String caixa(num x, num y, num w, num h, num r) =>
    'M${x + r} ${y}h${w - 2 * r}a$r $r 0 0 1 $r ${r}v${h - 2 * r}a$r $r 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a$r $r 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a$r $r 0 0 1 $r ${-r}z';

class Pose {
  const Pose({
    this.pulo = 0,
    this.gira = 0,
    this.sx = 1,
    this.sy = 1,
    this.dx = 0,
    this.dy = 0,
    this.alfa = 1,
    this.olha,
    this.fx = '',
    this.fxX = 0,
    this.fxY = 0,
    this.fxA = 1,
    this.fxT = 17,
    this.aura = 0,
    this.auraA = 0,
    this.cena = const [],
    this.chuta = false,
  });

  /// [pulo] sobe o corpo; [gira] em graus; [dx] e [dy] tiram do lugar só durante a cena.
  final double pulo, gira, sx, sy, dx, dy, alfa;
  final int? olha;

  /// Texto curto ao lado (fala, contagem, emoji), com lugar, tamanho e transparência.
  final String fx;
  final double fxX, fxY, fxA, fxT;
  final double aura, auraA;
  final List<Peca> cena;

  /// Pernas esperneando mesmo sem sair do lugar.
  final bool chuta;
}
