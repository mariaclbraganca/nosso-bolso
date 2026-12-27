import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/caminho.dart';
import '../../../core/services/caminho_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/tela_simples.dart';

/// Distância, velocidade e o desenho do caminho, sem ruas e sem as pontas.
class CartaoCaminho extends ConsumerWidget {
  const CartaoCaminho({super.key, required this.bike, this.titulo = 'O caminho'});
  final bool bike;
  final String titulo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texto = ref.watch(caminhoTextoProvider).valueOrNull ?? '';
    final c = Caminho.ler(texto, bike: bike), v = c.velocidade, d = c.desenho;
    if (c.vazio) return const SizedBox.shrink();
    return CartaoCuidar(titulo: titulo, filhos: [
      Text(distanciaDita(c.metros), style: NBText.saldo),
      if (v != null) Text('Em média, ${v.round()} km por hora em movimento', style: NBText.corpo),
      const SizedBox(height: 10),
      if (d.isNotEmpty)
        Semantics(label: 'Desenho do caminho, sem ruas', child: SizedBox(height: 180, width: double.infinity, child: CustomPaint(painter: _Desenho(d)))),
      Text(d.isEmpty ? 'Foi perto de casa. Não desenho, para não mostrar onde você mora.' : 'O começo e o fim ficam escondidos, para não mostrar onde você mora.', style: apoio),
      Text('Está só neste celular. O próximo caminho marcado entra no lugar deste.', style: apoio),
      BotaoLargo('Apagar só o caminho', onTap: () async {
        await ref.read(caminhoCelularProvider).apagar();
        if (context.mounted) ref.invalidate(caminhoTextoProvider);
        avisar('Caminho apagado. O tempo continua anotado.');
      }),
    ]);
  }
}

class _Desenho extends CustomPainter {
  const _Desenho(this.trechos);
  final List<List<({double x, double y})>> trechos;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(16)), Paint()..color = NBColors.verdeClaro);
    final lado = s.shortestSide - 32, o = Offset((s.width - lado) / 2, (s.height - lado) / 2);
    final p = Paint()
      ..color = NBColors.verde
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final l in trechos) {
      final path = Path()..moveTo(o.dx + l.first.x * lado, o.dy + l.first.y * lado);
      for (final q in l.skip(1)) {
        path.lineTo(o.dx + q.x * lado, o.dy + q.y * lado);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_Desenho a) => a.trechos != trechos;
}
