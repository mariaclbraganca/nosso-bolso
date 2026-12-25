import 'package:flutter/material.dart';
import '../../../core/futuro/acoes_futuro.dart';
import '../../../core/futuro/simulador.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart';
import 'pecas.dart';
import 'simulacao_acoes.dart';

/// O que fazer para acontecer: ações tiradas dos gastos da família.
class CartaoAcoes extends StatelessWidget {
  const CartaoAcoes(this.a, {super.key});
  final AcoesSimulacao a;

  @override
  Widget build(BuildContext context) {
    final s = a.s, sim = a.sim;
    if (sim.acoes.isEmpty && s.rendaExtra <= 0) return const SizedBox.shrink();
    final leve = sim.maisLeve(s), resolve = sim.diagnostico(leve).ok;
    // Compara só com as ações que ainda existem: uma categoria pode ter saído.
    final ligadas = {for (final x in sim.ligadas(s)) x.chave};
    final igual = ligadas.length == leve.acoes.length && ligadas.containsAll(leve.acoes);
    return CartaoNB(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('O que fazer para acontecer', style: NBText.secao),
        Text('Ligue as ações que topam. O diagnóstico muda na hora.', style: NBText.legenda),
        if (!igual) ...[
          const SizedBox(height: NBSpacing.m),
          BotaoPrincipal(
            rotulo: resolve ? 'Montar o plano mais leve' : 'Ligar todas as ações',
            onPressed: () => a.mudar(leve, texto: 'Ações ligadas. Veja o diagnóstico.'),
          ),
        ],
        const SizedBox(height: NBSpacing.s),
        for (final (i, x) in sim.acoes.indexed) ...[if (i > 0) const Divider(), _Acao(x, ligadas.contains(x.chave), (v) => a.ligar(x.chave, v))],
        if (s.rendaExtra > 0) ...[
          const Divider(),
          LinhaFuturoItem(
            nome: 'Renda extra',
            detalhe: '+${brl(s.rendaExtra)} por mês. Precisa ser uma renda nova.',
            fim: IconButton(
              tooltip: 'Tirar a renda extra',
              onPressed: () => a.mudar(s.copyWith(rendaExtra: 0), texto: 'Renda extra tirada.'),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Acao extends StatelessWidget {
  const _Acao(this.acao, this.ligada, this.onChanged);
  final AcaoFuturo acao;
  final bool ligada;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final anual = acao.porAno > 0;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      horizontalTitleGap: 4,
      value: ligada,
      onChanged: (v) => onChanged(v ?? false),
      title: Text(acao.titulo, style: NBText.corpo),
      subtitle: Text(acao.detalhe, style: NBText.legenda),
      secondary: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('+${brl(anual ? acao.porAno : acao.porMes)}', style: NBText.rotulo.copyWith(color: NBColors.verde)),
        Text(anual ? 'por ano' : 'por mês', style: NBText.legenda),
      ]),
    );
  }
}

/// Quanto pedir de renda extra para fechar: arredonda para cima no centavo.
double rendaQueFecha(Simulador sim, AcoesSimulacao a) =>
    a.s.rendaExtra + (sim.diagnostico(a.s).extra * 100).ceil() / 100;
