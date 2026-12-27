import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/utils/moeda.dart';
import '../theme/nb_theme.dart';
import 'acima_do_teclado.dart';

part 'nb_barra_progresso.dart';
part 'nb_cartao_envelope.dart';
part 'nb_segmentado.dart';
part 'nb_linha_previa.dart';


double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

/// Aba triangular do envelope (assinatura visual).
class AbaEnvelope extends StatelessWidget {
  const AbaEnvelope({super.key, required this.cor, this.altura = 18});
  final Color cor;
  final double altura;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: altura, width: double.infinity, child: CustomPaint(painter: _AbaPainter(cor)));
}

class _AbaPainter extends CustomPainter {
  _AbaPainter(this.cor);
  final Color cor;

  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width / 2, s.height * 0.95)
      ..lineTo(s.width, 0)
      ..close();
    c.drawPath(p, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_AbaPainter o) => o.cor != cor;
}

/// Estrela de 4 pontas âmbar: marca tudo que vem da IA.
class EstrelaIA extends StatelessWidget {
  const EstrelaIA({super.key, this.tamanho = 20, this.cor = NBColors.ambar});
  final double tamanho;
  final Color cor;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(tamanho), painter: _EstrelaPainter(cor));
}

class _EstrelaPainter extends CustomPainter {
  _EstrelaPainter(this.cor);
  final Color cor;

  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 24;
    final p = Path()
      ..moveTo(12 * k, 3 * k)
      ..cubicTo(12.6 * k, 7.5 * k, 15.5 * k, 10.4 * k, 20 * k, 11 * k)
      ..cubicTo(15.5 * k, 11.6 * k, 12.6 * k, 14.5 * k, 12 * k, 19 * k)
      ..cubicTo(11.4 * k, 14.5 * k, 8.5 * k, 11.6 * k, 4 * k, 11 * k)
      ..cubicTo(8.5 * k, 10.4 * k, 11.4 * k, 7.5 * k, 12 * k, 3 * k)
      ..close();
    c.drawPath(p, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_EstrelaPainter o) => o.cor != cor;
}

/// Painel escuro de aviso da IA.
class PainelIA extends StatelessWidget {
  const PainelIA({super.key, required this.texto, this.onTap, this.titulo});
  final String texto;
  final String? titulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NBColors.tinta,
      borderRadius: BorderRadius.circular(NBRadius.cartao),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 1), child: EstrelaIA()),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titulo != null)
                      Text(titulo!, style: NBText.rotulo.copyWith(color: NBColors.ambar)),
                    Text(texto,
                        style: NBText.corpo.copyWith(
                            color: NBColors.papel, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4)),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: NBColors.ambar, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Superfície padrão: papel claro, borda fina, sem sombra.
class CartaoNB extends StatelessWidget {
  const CartaoNB({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(NBSpacing.l),
    this.onTap,
    this.borda = NBColors.linha,
    this.larguraBorda = 1,
    this.cor = NBColors.cartao,
    this.raio = NBRadius.cartao,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color borda;
  final double larguraBorda;
  final Color cor;
  final double raio;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(raio),
      side: BorderSide(color: borda, width: larguraBorda),
    );
    return Material(
      color: cor,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}
