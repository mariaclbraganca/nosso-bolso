import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart';
import '../../../../core/cuidar/cardapio.dart';
import '../../../../core/cuidar/cardapio_textos.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/cuidar/despensa/preparo.dart';
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../guardar_comida.dart' show mudarComida;
import '../ideia_comida.dart' show comiReceita;
import '../navegacao.dart';
import 'acoes_despensa.dart';
import 'guia.dart';

/// Um passo por tela, só com o que usar nele.
class Cozinhar extends ConsumerWidget {
  const Cozinhar(this.m, this.r, {super.key});
  final MinhaComida m;
  final Receita r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(cozinhaProvider), cozinha = ref.read(cozinhaProvider.notifier), n = r.passos.length, i = c.passo.clamp(0, n - 1);
    final (texto, usa) = r.guia!.passos[i];
    final pula = [for (final k in usa) if (c.sem.contains(k)) nomeComida(k)], min = minutosDoPasso(texto);
    void ir(int p) => cozinha.mudar(c.copia(passo: p));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoDespensa(r.nome),
      Text('Passo ${i + 1} de $n', style: forte),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: (i + 1) / n, minHeight: 10, color: NBColors.verde, backgroundColor: CorCuidar.trilho, semanticsLabel: 'Passo ${i + 1} de $n'),
      ),
      GuiaRaposa(pula.isEmpty ? texto : '$texto (Você está sem ${junta(pula)}. Pule essa parte.)', feliz: i == 0),
      if (c.tempoAte != null)
        CartaoCuidar(meio: true, filhos: [
          Text(c.tempoPasso == i ? 'Falta este tempo:' : 'Tempo do passo ${c.tempoPasso + 1}:', style: apoio),
          RelogioVivo(builder: (_, agora) => Text(_falta(c.tempoAte!.difference(agora)), style: NBText.saldo.copyWith(fontSize: 44, height: 1.2))),
          LinkCuidar('Parar o tempo', onTap: cozinha.pararTempo),
        ])
      else if (min > 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: BotaoGrande('Marcar o tempo: $min ${min == 1 ? 'minuto' : 'minutos'}', 'Eu aviso quando acabar', icone: 'relogio', onTap: () => cozinha.marcarTempo(min, som: m.ajuda('som'))),
        ),
      if (usa.any((k) => !c.sem.contains(k)))
        CartaoCuidar(titulo: 'O que usar neste passo', filhos: [
          for (final (j, k) in [for (final k in usa) if (!c.sem.contains(k)) k].indexed)
            Linha(comidas[k]!.nome, traco: j > 0, texto: quantoDe(k, paraTodos(m.momento, r, k, c.pessoas), r.guia!.ing[k]!.$2, semGramas: m.eu.semCalorias)),
        ]),
      BotaoLargo(i + 1 == n ? 'Já fiz. Terminei' : 'Já fiz. Próximo passo', tipo: TipoBotao.principal, onTap: () {
        if (i + 1 < n) return ir(i + 1);
        cozinha.pararTempo();
        ref.irComida(TelaComida.comidaPronta);
      }),
      if (i > 0) BotaoLargo('Voltar um passo', onTap: () => ir(i - 1)),
      LinkCuidar('Ver todos os ingredientes', onTap: () => ref.irComida(TelaComida.ingredientes)),
    ]);
  }
}

String _falta(Duration d) {
  final s = d.isNegative ? 0 : (d.inMilliseconds / 1000).ceil();
  return '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
}

/// Fim da receita: o que acabou, guardar como comida de sempre e anotar no dia.
class ComidaPronta extends ConsumerWidget {
  const ComidaPronta(this.m, this.r, {super.key});
  final MinhaComida m;
  final Receita r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(cozinhaProvider), sempre = m.deSempre.contains(r.nome);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Comida pronta'),
      const GuiaRaposa('Você conseguiu! Acabou algum alimento? Toque no nome. Eu ponho na lista do mercado.', feliz: true),
      CartaoCuidar(titulo: 'O que acabou?', filhos: [
        Fichas({for (final k in c.usados) k: comidas[k]!.nome}, marcadas: [for (final k in c.usados) if (m.casa.tem(k) == false) k], onTap: (k) => marcarUm(ref, m.casa, k, m.casa.tem(k) == false)),
      ]),
      CartaoCuidar(titulo: 'Quer comer isto mais vezes?', filhos: [
        BotaoLargo(sempre ? 'Tirar das comidas de sempre' : 'Guardar nas comidas de sempre',
            onTap: () => mudarComida(ref, {'de_sempre': sempre ? [for (final x in m.deSempre) if (x != r.nome) x] : [...m.deSempre, r.nome]})),
      ]),
      BotaoLargo('Anotar que eu comi', onTap: () {
        ref.read(cozinhaProvider.notifier).terminar();
        comiReceita(ref, m, r);
      }),
      BotaoLargo('Terminar', tipo: TipoBotao.principal, onTap: () {
        ref.read(cozinhaProvider.notifier).terminar();
        ref.irComida(TelaComida.despensa);
        ref.read(recadoDespensaProvider.notifier).state = 'Bom apetite! Quando quiser, é só voltar aqui.';
      }),
    ]);
  }
}
