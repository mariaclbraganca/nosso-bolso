import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/providers/saude_provider.dart';
import '../../../core/providers/usuarios_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/pecas.dart';

/// Peso: escondido até a pessoa pedir, e só para ela.
class CartaoPeso extends ConsumerWidget {
  const CartaoPeso(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> mostrar(bool v) => ref.read(cuidarProvider.notifier).guardarSecao('jejum', {'peso': v});
    if (!j.mostrarPeso) {
      return CartaoCuidar(titulo: 'Peso', filhos: [
        Text('Opcional. Só aparece se você quiser, e só para você.', style: NBText.corpo),
        BotaoLargo('Mostrar meu peso', onTap: () => mostrar(true)),
      ]);
    }
    final eu = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['id'] as String? ?? '';
    final r = ref.watch(historicoPesoProvider(eu));
    final pesos = [
      for (final p in ((r.valueOrNull?['registros'] as List?) ?? const []).take(6))
        if ((p as Map)['peso_kg'] is num) (p['peso_kg'] as num).toDouble(),
    ].reversed.toList();
    return CartaoCuidar(titulo: 'Peso', filhos: [
      if (r.isLoading && pesos.isEmpty)
        const Center(child: CircularProgressIndicator())
      else if (r.hasError)
        Text('Não consegui buscar seu peso agora.', style: NBText.corpo)
      else if (pesos.isEmpty)
        Text('Você ainda não anotou nenhum peso.', style: NBText.corpo)
      else ...[
        Semantics(
          label: 'Peso: de ${_kg(pesos.first)} a ${_kg(pesos.last)} quilos',
          child: SizedBox(height: 120, child: CustomPaint(painter: _LinhaPeso(pesos))),
        ),
        const SizedBox(height: 8),
        Text('O peso oscila de um dia para o outro; olhe o caminho.', style: NBText.legenda.copyWith(fontSize: 14)),
      ],
      BotaoLargo('Anotar o peso de hoje', onTap: () => _anotarPeso(context, ref)),
      LinkCuidar('Esconder o peso', onTap: () => mostrar(false)),
    ]);
  }
}

/// Guarda a pesagem de hoje. O app não avalia o número.
Future<void> _anotarPeso(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final campo = TextEditingController();
  String? erro;
  final kg = await abrirFolha<double>(context, 'Seu peso hoje', (c, mudar) => [
        TextField(
          controller: campo,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Peso em quilos', hintText: 'Ex.: 70,5'),
        ),
        ErroFolha(erro),
        BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: () {
          final v = double.tryParse(campo.text.trim().replaceAll(',', '.'));
          v != null && v >= 25 && v <= 300 ? Navigator.pop(c, v) : mudar(() => erro = 'Confira o número, em quilos.');
        }),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 400), campo.dispose));
  final perfil = ref.read(perfilUsuarioLogadoProvider).valueOrNull;
  if (kg == null || perfil == null) return;
  final agora = DateTime.now();
  await tentar(() => ref.read(cuidarApiProvider).guardarPeso({
        'membro_id': perfil['id'], 'familia_id': perfil['familia_id'], 'peso_kg': kg, 'data_medicao': chaveDia(agora),
      }));
  ref.invalidate(historicoPesoProvider);
}

String _kg(double p) => p.toStringAsFixed(1).replaceAll('.', ',');

class _LinhaPeso extends CustomPainter {
  _LinhaPeso(this.p);
  final List<double> p;

  @override
  void paint(Canvas canvas, Size s) {
    var lo = p.reduce((a, b) => a < b ? a : b), hi = p.reduce((a, b) => a > b ? a : b);
    // Faixa mínima de 2 kg: variação pequena não parece um tombo.
    if (hi - lo < 2) (lo, hi) = ((hi + lo) / 2 - 1, (hi + lo) / 2 + 1);
    Offset o(int i) => Offset(
        p.length == 1 ? s.width / 2 : 24 + (s.width - 64) * i / (p.length - 1), 30 + (s.height - 44) * (hi - p[i]) / (hi - lo));
    final linha = Path()..moveTo(o(0).dx, o(0).dy);
    for (var i = 1; i < p.length; i++) {
      linha.lineTo(o(i).dx, o(i).dy);
    }
    canvas
      ..drawPath(
          linha,
          Paint()
            ..color = NBColors.verde
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeJoin = StrokeJoin.round)
      ..drawCircle(o(p.length - 1), 5, Paint()..color = NBColors.verde);
    void texto(String t, Offset c, FontWeight w) {
      final tp = TextPainter(
          text: TextSpan(text: t, style: NBText.legenda.copyWith(fontSize: 14, color: NBColors.tinta, fontWeight: w)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset((c.dx - tp.width / 2).clamp(0, s.width - tp.width), c.dy - 28));
    }

    if (p.length > 1) texto(_kg(p.first), o(0), FontWeight.w400);
    texto('${_kg(p.last)} kg', o(p.length - 1), FontWeight.w700);
  }

  @override
  bool shouldRepaint(_LinhaPeso a) => '${a.p}' != '$p';
}
