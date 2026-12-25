import 'package:flutter/material.dart';
import '../../../core/futuro/custos.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import 'cartao_acoes.dart' show rendaQueFecha;
import 'simulacao_acoes.dart';

typedef _Caminho = ({String titulo, String texto, String botao, VoidCallback onTap});

/// Outros jeitos de caber: renda nova, outra data, menos dias, um custo menor.
class CartaoCaminhos extends StatelessWidget {
  const CartaoCaminhos(this.a, {super.key});
  final AcoesSimulacao a;

  @override
  Widget build(BuildContext context) {
    final s = a.s, sim = a.sim, d = sim.diagnostico(s), c = sim.conta(s);
    if (d.ok && c.mes < 0) return const SizedBox.shrink(); // já alivia o mês
    final data = d.ok ? null : sim.primeiraData(s), maior = sim.maiorCusto(s);
    final umDiaMenos = s.dias > 1 ? s.copyWith(dias: s.dias - 1) : null;
    final economia = umDiaMenos == null ? 0.0 : c.total - sim.conta(umDiaMenos).total;
    final caminhos = <_Caminho>[
      if (!d.ok)
        (
          titulo: 'Manter tudo como está',
          texto: 'Precisa de mais ${brl(d.extra)} por mês, em renda ou em cortes, além do que já está ligado acima.',
          botao: 'Simular essa renda',
          onTap: () => a.mudar(s.copyWith(rendaExtra: rendaQueFecha(sim, a))),
        ),
      if (data != null && data != s.quando)
        (
          titulo: 'Mudar para ${sim.base.nome(sim.base.indice(data))}',
          texto: 'É a primeira data em que cabe com as ações ligadas.',
          botao: 'Usar essa data',
          onTap: () => a.mudar(s.copyWith(quando: data)),
        ),
      if (economia > 0.5)
        (
          titulo: 'Ficar ${plural(s.dias - 1, 'dia', 'dias')} em vez de ${s.dias}',
          texto: 'Economiza ${brl(economia)}.',
          botao: 'Tirar um dia',
          onTap: () => a.passo(dias: -1),
        ),
      if (!d.ok && maior != null && s.custos.length > 1)
        (
          titulo: 'Rever ${maior.nome}',
          texto: 'É o maior custo: ${brl(valorDoCusto(s, maior))}, ${(valorDoCusto(s, maior) / c.total * 100).round()}% do total.',
          botao: 'Abrir esse custo',
          onTap: () => a.editarCusto(maior),
        ),
    ];
    if (caminhos.isEmpty) return const SizedBox.shrink();
    return CartaoNB(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Caminhos possíveis', style: NBText.secao),
        for (final (i, x) in caminhos.indexed) ...[
          if (i > 0) const Divider(),
          const SizedBox(height: NBSpacing.m),
          Text(x.titulo, style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
          Text(x.texto, style: NBText.legenda),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 44)),
            onPressed: x.onTap,
            child: Text(x.botao),
          ),
        ],
        if (!d.ok && data == null)
          Text('Só mudar a data não resolve: com as ações ligadas, não cabe nem em 10 anos.', style: NBText.legenda),
      ]),
    );
  }
}
