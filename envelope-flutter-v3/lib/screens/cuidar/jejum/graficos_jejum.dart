import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_dias.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import 'folhas_dia.dart';

const _alto = 150.0;

Widget _data(DateTime d, bool hoje) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('${d.day}',
          style: NBText.legenda.copyWith(
              fontSize: 14, color: hoje ? NBColors.verde : NBColors.tintaSuave, fontWeight: hoje ? FontWeight.w700 : FontWeight.w400)),
    );

/// Uma coluna por dia; o toque corrige.
class BarrasJejum extends ConsumerWidget {
  const BarrasJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = DateTime.now(), a = j.ativo, dias = j.dias(agora);
    return CartaoCuidar(titulo: 'Meus jejuns', filhos: [
      Text('Toque num dia para corrigir.', style: NBText.legenda.copyWith(fontSize: 14)),
      const SizedBox(height: 8),
      Row(children: [
        for (final (k, d) in dias.indexed)
          Expanded(child: _coluna(context, ref, d, k == 6, k == 6 && a != null ? agora.difference(a.inicio).inMinutes / 60 : d.horas)),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 14, runSpacing: 4, children: [
        for (final (cor, nome) in const [(NBColors.verde, 'No plano'), (CorCuidar.menos, 'Menos horas'), (NBColors.lavanda, 'Descanso')])
          Row(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 6, backgroundColor: cor),
            const SizedBox(width: 6),
            Text(nome, style: NBText.legenda.copyWith(fontSize: 14)),
          ]),
      ]),
      BotaoLargo('Adicionar registro', onTap: () => escolherDia(context, ref)),
    ]);
  }

  Widget _coluna(BuildContext context, WidgetRef ref, DiaJejum d, bool hoje, double h) {
    final folga = d.descanso && h == 0;
    return Semantics(
      button: true,
      label: '${semanaLonga[diaDaSemana(d.data)]}: ${folga ? 'dia de descanso' : h > 0 ? horasTexto(h) : 'sem registro'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => corrigirDia(context, ref, d),
        child: Column(children: [
          Container(
            height: _alto,
            width: 32,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.bottomCenter,
            decoration: BoxDecoration(color: CorCuidar.coluna, borderRadius: BorderRadius.circular(16)),
            child: Container(
              height: folga ? _alto : _alto * (h / jejumMaximo).clamp(0, 1),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: folga ? NBColors.lavanda : d.menosHoras ? CorCuidar.menos : NBColors.verde,
                borderRadius: BorderRadius.circular(16),
              ),
              child: folga
                  ? const Icone('lua', tamanho: 18, cor: Colors.white)
                  : h >= 4
                      ? FittedBox(child: Text('${h.round()}h', style: NBText.rotulo.copyWith(fontSize: 13, color: Colors.white)))
                      : null,
            ),
          ),
          _data(d.data, hoje),
        ]),
      ),
    );
  }
}

/// As 24 horas de cada dia: onde ficou o jejum.
class RitmoJejum extends StatelessWidget {
  const RitmoJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now(), dias = j.dias(agora);
    return CartaoCuidar(titulo: 'Meu ritmo', filhos: [
      Text('Cada coluna é um dia. O verde é o tempo sem comer.', style: NBText.legenda.copyWith(fontSize: 14)),
      const SizedBox(height: 10),
      ExcludeSemantics(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: _alto,
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final t in const ['0h', '12h', '24h']) Text(t, style: NBText.legenda),
            ]),
          ),
          const SizedBox(width: 6),
          for (final (k, d) in dias.indexed)
            Expanded(
              child: Column(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: _alto,
                    width: 22,
                    child: ColoredBox(
                      color: CorCuidar.coluna,
                      child: Stack(children: [
                        for (final (de, ate) in trechosDoDia(j.registros, d.data, agora))
                          Positioned(
                            top: de / 1440 * _alto,
                            height: (ate - de) / 1440 * _alto,
                            left: 0,
                            right: 0,
                            child: const ColoredBox(color: NBColors.verde),
                          ),
                      ]),
                    ),
                  ),
                ),
                _data(d.data, k == 6),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
