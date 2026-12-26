import 'package:flutter/material.dart';
import '../../../core/cuidar/exercicio/guia.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'ar_guiado.dart';
import 'midia_tela.dart';
import 'navegacao.dart' show TituloTreino;
import 'pecas_treino.dart';

TextStyle get _numero => NBText.tituloTela.copyWith(fontSize: 52, height: 1.15);

class PassoAr extends StatelessWidget {
  const PassoAr(this.g, {super.key});
  final GuiaTreino g;

  @override
  Widget build(BuildContext context) {
    final r = g.passo.segundos! - g.segundos;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino(g.puxando ? 'Puxe o ar pelo nariz' : 'Solte devagar pela boca', meio: true),
      BolaDeAr(cheia: g.puxando, texto: '${g.contaAr}'),
      Text('Faltam ${r ~/ 60}:${'${r % 60}'.padLeft(2, '0')}. Sem prender o ar.', textAlign: TextAlign.center, style: apoio),
      ParBotoes(BotaoLargo(g.pausado ? 'Continuar' : 'Pausar', onTap: g.pausar), BotaoLargo('Já me sinto bem', onTap: g.proximo)),
    ]);
  }
}

class PassoDescanso extends StatelessWidget {
  const PassoDescanso(this.g, {super.key});
  final GuiaTreino g;

  @override
  Widget build(BuildContext context) {
    final a = g.andamento, p = g.passo, antes = a.passos[a.pos - 1], vem = a.passos[a.pos + 1];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TituloTreino('Descanse', meio: true),
      Text('${g.segundos}', textAlign: TextAlign.center, style: _numero),
      if (a.pos == a.meio)
        EstaSendoBom(g)
      else if (antes.forca) ...[
        Text('${antes.m.nome}: como foi?', textAlign: TextAlign.center, style: forte),
        Escolhas(const {'facil': 'Fácil', 'certo': 'Certo', 'dificil': 'Difícil'}, marcada: p.nota3, onTap: (v) => g.responder(() => a.notar(v))),
        Text(switch (p.nota3) { 'facil' => 'Subi duas repetições nas próximas.', 'dificil' => 'Tirei duas repetições das próximas.', _ => ' ' }, textAlign: TextAlign.center, style: apoio),
      ],
      CartaoCuidar(filhos: [Linha(movimentos[vem.mov]!.nome, texto: 'A seguir', traco: false, inicio: Miniatura(vem.mov))]),
      ParBotoes(BotaoLargo('Mais 15 segundos', onTap: g.maisDescanso), BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: g.proximo)),
    ]);
  }
}

class PassoMovimento extends StatelessWidget {
  const PassoMovimento(this.g, {super.key, required this.onTrocar});
  final GuiaTreino g;
  final VoidCallback onTrocar;

  @override
  Widget build(BuildContext context) {
    final a = g.andamento, p = g.passo, m = p.m, yoga = a.sugestao.pratica == 'yoga';
    final onde = [if (p.nota.isNotEmpty) p.nota, if (p.series > 1) 'série ${p.serie} de ${p.series}'].join(' · ');
    final (numero, sub) = g.preparo > 0
        ? ('${g.preparo}', 'Prepare-se')
        : g.porTempo
            ? ('${g.alvo - g.segundos}', 'segundos')
            : ('${g.contadas} de ${g.alvo}', 'repetições');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino(m.nome, meio: true),
      MostraMovimento(p.mov, key: ValueKey(p.mov), posicao: g.posicao, pausado: g.pausado),
      const SizedBox(height: 10),
      Text(g.facil && m.facil != null ? m.facil! : m.dica, textAlign: TextAlign.center, style: NBText.corpo),
      Text(numero, textAlign: TextAlign.center, style: _numero),
      Text(onde.isEmpty ? sub : '$sub · $onde', textAlign: TextAlign.center, style: apoio),
      if (a.pos == a.meio) EstaSendoBom(g),
      ParBotoes(BotaoLargo(g.pausado ? 'Continuar' : 'Pausar', onTap: g.pausar), BotaoLargo('Terminei', tipo: TipoBotao.principal, onTap: g.proximo)),
      if (yoga && m.facil != null)
        ParBotoes(BotaoLargo(g.facil ? 'Versão normal' : 'Mais fácil', onTap: g.mudarFacil), BotaoLargo('Trocar movimento', onTap: onTrocar))
      else
        BotaoLargo('Trocar movimento', onTap: onTrocar),
    ]);
  }
}

/// Uma pergunta só, no meio do treino: o prazer decide o que se repete.
class EstaSendoBom extends StatelessWidget {
  const EstaSendoBom(this.g, {super.key});
  final GuiaTreino g;

  @override
  Widget build(BuildContext context) {
    final a = g.andamento;
    return Column(children: [
      const SizedBox(height: 12),
      Text('Está sendo bom?', style: forte),
      Escolhas(const {'bom': 'Gostoso', 'ok': 'Tanto faz', 'ruim': 'Ruim'}, marcada: a.gosto, onTap: (v) => g.responder(() => a.avaliar(v))),
      Text(a.gosto == 'ruim' ? 'Deixei o resto mais leve${a.encurtou ? ' e mais curto.' : '.'}' : a.gosto.isEmpty ? ' ' : 'Anotado.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}
