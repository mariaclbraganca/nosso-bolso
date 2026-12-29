import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/providers/relogio_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'avisos_jejum.dart';
import 'folhas_dia.dart' show grade3;

import 'navegacao.dart';

/// A água sobe na tela conforme a pessoa bebe.
class AguaJejum extends ConsumerStatefulWidget {
  const AguaJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  ConsumerState<AguaJejum> createState() => _AguaJejumState();
}

class _AguaJejumState extends ConsumerState<AguaJejum> with SingleTickerProviderStateMixin {
  late final _onda = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  var _atras = 0; // dias antes de hoje

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _onda.stop() : _onda.repeat();
  }

  @override
  void dispose() {
    _onda.dispose();
    super.dispose();
  }

  Future<void> _escolher(String titulo, String campo, List<int> opcoes, int atual, [String? nota]) async {
    final ref = this.ref.firme;
    final v = await abrirFolha<int>(context, titulo, (c, _) => [
          grade3([for (final v in opcoes) Opcao('$v ml', marcada: v == atual, onTap: () => Navigator.pop(c, v))]),
          if (nota != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(nota, style: NBText.legenda.copyWith(fontSize: 14))),
          BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
        ]);
    if (v != null) await ref.read(cuidarProvider.notifier).guardarSecao('jejum', {campo: v});
  }

  Future<void> _meta() => _escolher('Meta de água do dia', 'meta_agua', const [1500, 1750, 2000, 2250, 2500, 3000], widget.j.metaAgua,
      'Problema no rim ou no coração: siga a quantidade que o médico passou.');
  Future<void> _copo() => _escolher('Tamanho do copo', 'copo', const [200, 250, 300, 350, 500, 750], widget.j.copo);

  Future<void> _ajustes() => abrirFolha(context, 'Água', (c, _) => [
        const AvisosJejum(so: 'agua'),
        BotaoLargo('Meta do dia', onTap: () => {Navigator.pop(c), _meta()}),
        BotaoLargo('Tamanho do copo', onTap: () => {Navigator.pop(c), _copo()}),
        BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
      ]);

  @override
  Widget build(BuildContext context) {
    ref.watch(horaCheiaProvider); // virou o dia: a água recomeça
    final j = widget.j, dia = somaDias(soDia(DateTime.now()), -_atras), ml = j.agua(dia), falta = j.metaAgua - ml;
    void beber(int n) => ref.read(cuidarProvider.notifier).guardarDia(dia, {'agua_ml': (ml + n * j.copo).clamp(0, 8000)});
    final nome = switch (_atras) { 0 => 'Hoje', 1 => 'Ontem', _ => semanaLonga[diaDaSemana(dia)] };
    const claro = CorCuidar.aguaClara, fundo = CorCuidar.aguaFunda;
    return ColoredBox(
      color: Colors.white,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: .16 + (ml / j.metaAgua).clamp(0, 1) * .64),
        duration: const Duration(milliseconds: 600),
        builder: (_, nivel, filho) => CustomPaint(painter: _Mar(nivel, _onda), child: filho),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (_, b) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: b.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(children: [
                      Row(children: [
                        BotaoRedondo('volta', dica: 'Voltar para o jejum', cor: claro, frente: fundo, onTap: () => ref.irJejum(TelaJejum.jejum)),
                        Expanded(
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            BotaoRedondo('volta', dica: 'Dia anterior', cor: Colors.transparent, onTap: _atras < 6 ? () => setState(() => _atras++) : null),
                            Flexible(child: Text(nome, textAlign: TextAlign.center, style: NBText.secao)),
                            BotaoRedondo('vai', dica: 'Dia seguinte', cor: Colors.transparent, onTap: _atras > 0 ? () => setState(() => _atras--) : null),
                          ]),
                        ),
                        BotaoRedondo('sino', dica: 'Ajustes da água', cor: claro, frente: fundo, onTap: _ajustes),
                      ]),
                      raposaNa('agua'),
                      FittedBox(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: '$ml', style: NBText.saldo.copyWith(fontSize: 64, height: 1.15)),
                          TextSpan(text: ' ml', style: NBText.secao.copyWith(fontSize: 24)),
                        ])),
                      ),
                      OutlinedButton(
                        onPressed: _meta,
                        style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: NBColors.tinta, shape: const StadiumBorder()),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Flexible(child: Text('Meta do dia: ${j.metaAgua} ml', textAlign: TextAlign.center)),
                          const SizedBox(width: 6),
                          const Icone('lapis', tamanho: 18, cor: NBColors.tinta),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        falta <= 0 ? 'Meta do dia feita. Beba só se tiver sede.' : '${_atras == 0 ? 'Faltam' : 'Faltaram'} $falta ml',
                        textAlign: TextAlign.center,
                        style: NBText.corpo.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ]),
                    Padding(
                      padding: const EdgeInsets.only(top: 32, bottom: 8),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        BotaoRedondo('menos', dica: 'Tirar um copo', tamanho: 60, frente: fundo, onTap: ml > 0 ? () => beber(-1) : null),
                        const SizedBox(width: 24),
                        ToqueAqui('agua', raio: 56, child: Semantics(
                          button: true,
                          label: 'Bebi ${j.copo} ml',
                          excludeSemantics: true,
                          child: Material(
                            color: fundo,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => beber(1),
                              child: SizedBox.square(
                                dimension: 112,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(children: [
                                    const Icone('mais', tamanho: 44, cor: Colors.white),
                                    Text('${j.copo} ml', style: NBText.rotulo.copyWith(fontSize: 16, color: Colors.white)),
                                  ]),
                                ),
                              ),
                            ),
                          ),
                        )),
                        const SizedBox(width: 24),
                        BotaoRedondo('garrafa', dica: 'Trocar o tamanho do copo', tamanho: 60, frente: fundo, onTap: _copo),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Mar extends CustomPainter {
  _Mar(this.nivel, this.onda) : super(repaint: onda);
  final double nivel;
  final Animation<double> onda;

  @override
  void paint(Canvas canvas, Size s) {
    final regua = Paint()..color = const Color(0x552F7FB8);
    for (var y = 0.0; y < s.height; y += 18) {
      canvas.drawRect(Rect.fromLTWH(0, y, 18, 2), regua);
    }
    final topo = s.height * (1 - nivel), mar = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width + 8; x += 8) {
      mar.lineTo(x, topo + 9 * sin(2 * pi * (x / max(s.width, 1) + onda.value)));
    }
    canvas.drawPath(mar..lineTo(s.width + 8, s.height), Paint()..color = const Color(0xFFA9D3EE));
  }

  @override
  bool shouldRepaint(_Mar o) => o.nivel != nivel;
}
