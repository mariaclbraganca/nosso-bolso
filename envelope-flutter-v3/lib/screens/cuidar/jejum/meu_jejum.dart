import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_dias.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/pecas.dart';
import 'avisos_jejum.dart';
import 'graficos_jejum.dart';
import 'hoje_jejum.dart';
import 'navegacao.dart';
import 'peso_jejum.dart';

/// Aba Meu: dias cuidados, números da semana, conquistas e avisos.
class AbaMeuJejum extends ConsumerWidget {
  const AbaMeuJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dias = j.dias(DateTime.now()), com = [for (final d in dias) if (d.registro != null) d.horas];
    final horas = com.fold(0.0, (a, b) => a + b), c = j.cuidados, alvo = proximaConquista(c), falta = alvo - c, agua = mediaAgua(dias);
    final numeros = [
      ('Jejuns na semana', '${com.length}'),
      ('Horas na semana', '${horas.round()} h'),
      ('Média por jejum', com.isEmpty ? '–' : horasTexto(horas / com.length)),
      ('Dias de descanso', '${dias.where((d) => d.descanso).length}'),
      ('Água por dia', agua == null ? '–' : '$agua ml'),
      ('Meu plano', '${j.plano}:${24 - j.plano}'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoJejum('Meu'),
      CartaoCuidar(filhos: [
        Row(children: [
          Expanded(child: Text('Dias cuidados', style: NBText.secao)),
          Text('$c', style: NBText.valorCartao),
        ]),
        const SizedBox(height: 8),
        BarraProgresso(c / alvo, NBColors.ambarBarra),
        const SizedBox(height: 8),
        Text('${falta == 1 ? 'Falta 1 dia' : 'Faltam $falta dias'} para $alvo. Jejum e descanso contam igual.',
            style: NBText.legenda.copyWith(fontSize: 14)),
      ]),
      for (var i = 0; i < numeros.length; i += 2)
        Padding(
          padding: EdgeInsets.only(bottom: i == 4 ? 12 : 10),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _numero(numeros[i]),
              const SizedBox(width: 10),
              _numero(numeros[i + 1]),
            ]),
          ),
        ),
      CartaoCuidar(titulo: 'Conquistas', filhos: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (n, nome) in conquistasJejum)
            Expanded(
              child: Semantics(
                label: '$nome: ${c >= n ? 'feita' : 'mais adiante'}',
                excludeSemantics: true,
                child: Column(children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c >= n ? NBColors.ambarBarra : NBColors.afundado,
                      border: c >= n ? Border.all(width: 4, color: NBColors.ambarClaro) : null,
                    ),
                    child: Text('$n', style: NBText.secao.copyWith(color: c >= n ? NBColors.tinta : NBColors.tintaSuave)),
                  ),
                  const SizedBox(height: 6),
                  Text(nome, textAlign: TextAlign.center, style: NBText.legenda.copyWith(fontSize: 13)),
                ]),
              ),
            ),
        ]),
      ]),
      BarrasJejum(j),
      RitmoJejum(j),
      CartaoPeso(j),
      const CartaoCuidar(titulo: 'Avisos', filhos: [AvisosJejum()]),
      const FalaCuidar.raposa('Cuidar um pouquinho por dia já muda muita coisa.', humor: UnicornMood.celebrate),
    ]);
  }

  Widget _numero((String, String) n) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: NBColors.cartao, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.$1, style: NBText.legenda.copyWith(fontSize: 14)),
            Text(n.$2, style: NBText.secao.copyWith(fontSize: 20)),
          ]),
        ),
      );
}
