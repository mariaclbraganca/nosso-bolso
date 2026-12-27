import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'navegacao.dart';

const _fundos = [
  [Color(0xFFFFF6DE), Color(0xFFFBE3B0)],
  [Color(0xFFFFF0DE), Color(0xFFFFD9B0)],
  [Color(0xFFFFECE6), Color(0xFFFBCDC2)],
  [Color(0xFFFFE9EF), Color(0xFFF8C8D6)],
  [Color(0xFFFBE9F8), Color(0xFFEBC6EA)],
  [Color(0xFFF0EAFB), Color(0xFFD6C8F2)],
];

/// Escolha do plano: horas por dia ou dias da semana.
class PlanosJejum extends ConsumerStatefulWidget {
  const PlanosJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  ConsumerState<PlanosJejum> createState() => _PlanosJejumState();
}

class _PlanosJejumState extends ConsumerState<PlanosJejum> {
  var _semana = false;

  Future<void> _horas(int h, {bool volta = true}) async {
    final a = widget.j.ativo, jejuns = ref.read(jejunsProvider.notifier);
    if (volta) ref.irJejum(TelaJejum.jejum);
    await ref.read(cuidarProvider.notifier).guardarSecao('jejum', {'plano': h, 'proximo': null});
    if (a != null) await tentar(() => jejuns.mudarMeta(a, h)); // vale já no jejum de agora
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoJejum('Escolha seu plano', para: TelaJejum.jejum),
      raposaNa('planos', texto: _semana ? 'Escolha quantos dias na semana. Pode mudar depois.' : null),
      Row(children: [
        for (final (v, nome) in const [(false, 'Horas por dia'), (true, 'Dias da semana')])
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: v ? 0 : 8),
              child: Semantics(
                button: true,
                selected: _semana == v,
                child: Material(
                  color: _semana == v ? NBColors.verde : NBColors.cartao,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _semana = v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                      child: Text(nome,
                          textAlign: TextAlign.center,
                          style: NBText.rotulo.copyWith(fontSize: 15, color: _semana == v ? Colors.white : NBColors.tinta)),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 14),
      if (_semana)
        for (final (k, s) in semanasJejum.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _Plano(s.nome, s.texto, s.exigencia, _fundos[k * 2], j.semana == k,
                () => ref.read(cuidarProvider.notifier).guardarSecao('jejum', {'semana': k})),
          )
      else ...[
        for (var i = 0; i < planosJejum.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final k in [i, i + 1]) ...[
                  if (k > i) const SizedBox(width: 12),
                  Expanded(
                    child: switch (_Plano('${planosJejum[k].$1}:${24 - planosJejum[k].$1}', '${planosJejum[k].$1} horas de jejum', planosJejum[k].$2,
                        _fundos[k], j.plano == planosJejum[k].$1, () => _horas(planosJejum[k].$1))) {
                      final p => k == 0 ? ToqueAqui('planos', raio: 18, child: p) : p,
                    },
                  ),
                ],
              ]),
            ),
          ),
        CartaoCuidar(titulo: 'Do meu jeito', filhos: [
          Row(children: [
            BotaoRedondo('menos',
                dica: 'Uma hora a menos', cor: NBColors.verdeClaro, onTap: j.plano > jejumMinimo ? () => _horas(j.plano - 1, volta: false) : null),
            Expanded(child: Text('${j.plano} horas', textAlign: TextAlign.center, style: NBText.secao)),
            BotaoRedondo('mais',
                dica: 'Uma hora a mais', cor: NBColors.verdeClaro, onTap: j.plano < jejumMaximo ? () => _horas(j.plano + 1, volta: false) : null),
          ]),
        ]),
      ],
      Text(
        'Paramos em $jejumMaximo horas de propósito: acima disso, só com acompanhamento. Gestação, amamentação, menos de 18 anos, '
        'diabetes com remédio ou histórico de transtorno alimentar: fale com o médico antes.',
        style: NBText.legenda.copyWith(fontSize: 14),
      ),
    ]);
  }
}

class _Plano extends StatelessWidget {
  const _Plano(this.titulo, this.texto, this.exigencia, this.fundo, this.escolhido, this.onTap);
  final String titulo, texto;
  final int exigencia;
  final List<Color> fundo;
  final bool escolhido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: escolhido,
        label: '$titulo. $texto. Exigência $exigencia de 3',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: fundo),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(width: 3, color: escolhido ? NBColors.verdeProfundo : Colors.transparent),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 112),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(titulo, style: NBText.valorCartao.copyWith(fontSize: 24)),
                      Text(texto, style: NBText.corpo.copyWith(fontSize: 14)),
                    ]),
                    const SizedBox(height: 10),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 1; i <= 3; i++)
                        Icon(Icons.bolt_rounded, size: 20, color: i <= exigencia ? NBColors.tinta : const Color(0x301A2420)),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
