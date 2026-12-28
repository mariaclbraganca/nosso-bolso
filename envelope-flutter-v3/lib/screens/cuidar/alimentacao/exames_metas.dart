import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/metas_exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'exames_acoes.dart';
import 'navegacao.dart';

void _abrir(WidgetRef ref, String k) {
  ref.read(marcadorProvider.notifier).state = k;
  ref.irComida(TelaComida.exameMeta);
}

class SeloMeta extends StatelessWidget {
  const SeloMeta(this.lugar, {super.key});
  final Lugar lugar;

  @override
  Widget build(BuildContext context) {
    final ok = lugar == Lugar.dentro, cor = ok ? NBColors.verdeProfundo : NBColors.ambarTexto;
    final (icone, texto) = switch (lugar) {
      Lugar.dentro => ('ok', 'Na sua meta'),
      Lugar.abaixo => ('desce', 'Abaixo da sua meta'),
      Lugar.acima => ('sobe', 'Acima da sua meta'),
      Lugar.semExame => ('exame', 'Falta o exame'),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: ok ? NBColors.verdeClaro : NBColors.ambarClaro, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icone(icone, tamanho: 16, cor: cor),
          const SizedBox(width: 6),
          Flexible(child: Text(texto, style: NBText.rotulo.copyWith(fontSize: 13.5, color: cor))),
        ]),
      ),
    );
  }
}

/// Em Meus exames: como estão as metas, ou o convite para ter uma.
class CartaoMetas extends ConsumerWidget {
  const CartaoMetas(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = m.metas;
    if (!x.pode) return const SizedBox.shrink();
    String nomes(Lugar l) => junta([for (final k in x.em(l)) marcadores[k]!.nome]);
    final abaixo = nomes(Lugar.abaixo), dentro = nomes(Lugar.dentro), acima = nomes(Lugar.acima);
    return CartaoCuidar(titulo: 'Minhas metas', filhos: [
      if (x.metas.isEmpty) Text('A referência diz se está normal. A meta é onde você quer chegar.', style: NBText.corpo),
      if (abaixo.isNotEmpty) Text('Para subir: $abaixo.', style: NBText.corpo),
      if (acima.isNotEmpty) Text('Passou da meta: $acima.', style: NBText.corpo),
      if (dentro.isNotEmpty) Text('Na meta: $dentro.', style: NBText.corpo),
      BotaoLargo(x.metas.isEmpty ? 'Escolher minhas metas' : 'Ver minhas metas', onTap: () => ref.irComida(TelaComida.exameMetas)),
    ]);
  }
}

class MetasTela extends ConsumerWidget {
  const MetasTela(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = m.metas;
    if (!x.pode) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Minhas metas', para: TelaComida.exames),
        raposaNa('metas', texto: 'No seu caso, a meta de cada exame é a que o médico combinar com você.'),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Minhas metas', para: TelaComida.exames),
      raposaNa('metas', humor: UnicornMood.love),
      for (final k in estudosDeMeta.keys)
        CartaoCuidar(titulo: marcadores[k]!.nome, filhos: [
          if (x.resultado(k) case final r?) ...[
            Text('${numero(r.valor)} ${marcadores[k]!.unidade}', style: NBText.secao),
            Text('Exame de ${mesLongo(m.exames.quando(k)!)}', style: apoio),
          ] else
            Text('Ainda não tem exame guardado.', style: apoio),
          if (x.metas[k] case final meta?) ...[
            const SizedBox(height: 6),
            Text('Meta${meta.medico ? ' do médico' : ''}: ${meta.faixa}. ${x.resultado(k) == null ? '' : x.frase(k)}', style: NBText.corpo),
            SeloMeta(x.lugar(k)),
          ],
          BotaoLargo(x.metas[k] == null ? 'Escolher a meta' : 'Ver ou mudar', onTap: () => _abrir(ref, k)),
        ]),
      if (m.exames.ultimo != null) BotaoLargo('Folha dos exames', tipo: TipoBotao.principal, onTap: () => resumoConsulta(context, m)),
      const SizedBox(height: 10),
      Text('Meta não é tratamento. Suplemento e dose, só com o médico ou nutricionista.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}
