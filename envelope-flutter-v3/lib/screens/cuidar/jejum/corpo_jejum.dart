import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'cartoes_leitura.dart';
import 'navegacao.dart';

/// "No corpo" (em jejum) ou "Hora de comer": as etapas, uma a uma.
class CorpoJejum extends ConsumerStatefulWidget {
  const CorpoJejum(this.j, {super.key});
  final MeuJejum j;

  @override
  ConsumerState<CorpoJejum> createState() => _CorpoJejumState();
}

class _CorpoJejumState extends ConsumerState<CorpoJejum> {
  int? _ver;

  @override
  Widget build(BuildContext context) => RelogioVivo(builder: (context, agora) {
        final m = widget.j.em(agora), l = m.emJejum ? etapasCorpo : etapasComer;
        final aqui = m.etapaAtual, k = (_ver ?? aqui).clamp(0, l.length - 1), e = l[k];
        final faixa = m.emJejum
            ? 'Mais ou menos de ${e.inicio.round()} h ${k + 1 < l.length ? 'a ${l[k + 1].inicio.round()} h' : 'em diante'}'
            : const ['Ao voltar a comer', 'Durante a janela', 'No fim da janela'][k];
        final meta = widget.j.ativo?.meta ?? widget.j.plano;
        final prox = aqui + 1 < l.length ? l[aqui + 1] : null;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TopoJejum(m.emJejum ? 'No corpo' : 'Hora de comer', para: TelaJejum.jejum),
          raposaNa(m.emJejum ? 'corpo' : 'comer'),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            BotaoRedondo('volta', dica: 'Anterior', onTap: k > 0 ? () => setState(() => _ver = k - 1) : null),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: NBColors.cartao,
                border: Border.all(
                    width: 6, color: k == aqui ? NBColors.verde : k < aqui ? const Color(0xFF9CCBB8) : const Color(0xFFD5DBE1)),
              ),
              child: Center(child: Icone(e.icone, tamanho: 56, cor: k <= aqui ? CorCuidar.brasa : NBColors.tintaSuave)),
            ),
            ToqueAqui('corpo', raio: 30, child: BotaoRedondo('vai', dica: 'Próxima', onTap: k < l.length - 1 ? () => setState(() => _ver = k + 1) : null)),
          ]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < l.length; i++)
              Container(
                width: i == k ? 22 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(color: i == k ? NBColors.verde : const Color(0xFFB9C3CC), borderRadius: BorderRadius.circular(4)),
              ),
          ]),
          const SizedBox(height: 14),
          CartaoCuidar(meio: true, filhos: [
            Etiqueta(k == aqui ? 'Você está aqui' : k < aqui ? 'Já passou' : 'Mais adiante'),
            const SizedBox(height: 8),
            Text(e.nome, style: NBText.secao, textAlign: TextAlign.center),
            Text(faixa, style: NBText.legenda.copyWith(fontSize: 14), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('${e.resumo} ${e.texto}', style: NBText.corpo, textAlign: TextAlign.center),
          ]),
          if (m.emJejum && prox != null && prox.inicio < meta)
            Text('Próxima etapa em cerca de ${horasMinutos(Duration(hours: prox.inicio.round()) - m.passou)}.',
                textAlign: TextAlign.center, style: NBText.corpo),
          const SizedBox(height: 14),
          const ParaLer(),
        ]);
      });
}
