import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'entradas_comida.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';

/// Conferir e ajustar o prato antes de guardar.
class PratoComida extends ConsumerWidget {
  const PratoComida(this.m, this.p, {super.key});
  final MinhaComida m;
  final Prato p;

  String? get _fala {
    if (p.nao.contains('#')) return 'Não consegui ler a foto agora. Toque no que tem no prato, ou escreva.';
    if (p.nao.isNotEmpty) return 'Não reconheci: ${p.nao.join(', ')}. ${p.itens.isEmpty ? 'Escreva de outro jeito?' : 'O resto está aqui.'}';
    if (p.indice != null) return 'Quer mudar alguma coisa?';
    if (p.foto != null) return p.itens.isEmpty ? 'O que tem no prato? Toque para montar.' : 'Confira o que eu achei. Está certo? Toque em “Guardar”.';
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = p.itens, c = contem(i, m.eu.evita), edita = p.indice != null, moradores = m.casa.moradores;
    void mudar(Prato n) => ref.read(pratoProvider.notifier).state = n;
    void por(String k, double v) => mudar(p.copia(
        itens: v <= 0 ? {for (final e in i.entries) if (e.key != k) e.key: e.value} : {...i, k: v.clamp(0, 12).toDouble()}, manterNome: v > 0 && i.containsKey(k)));
    final guardado = m.sempre.any((s) => s.n == p.titulo);
    final sugestoes = [for (final k in const ['arroz', 'feijao', 'salada', 'azeite', 'ovos', 'farofa', 'fruta', 'suco']) if (!i.containsKey(k)) k];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(p.qual,
          para: edita ? TelaComida.hoje : TelaComida.registrar,
          fim: i.isEmpty
              ? null
              : BotaoRedondo('marca',
                  dica: guardado ? 'Tirar de O de sempre' : 'Guardar em O de sempre',
                  cor: guardado ? NBColors.verde : NBColors.cartao,
                  frente: guardado ? Colors.white : NBColors.tinta,
                  onTap: () => mudarComida(ref, {
                        'sempre': [
                          if (!guardado) {'n': p.titulo, 'i': i},
                          for (final s in m.sempre) if (s.n != p.titulo) {'n': s.n, 'i': s.i},
                        ],
                      }))),
      if (p.foto != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(File(p.foto!), height: 150, fit: BoxFit.cover, cacheWidth: 900, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        ),
      raposaNa('prato', texto: _fala),
      if (c.isNotEmpty)
        CartaoCuidar(cor: NBColors.ambarClaro, filhos: [
          Text('Atenção: tem ${junta([for (final e in c) restricoes[e]!.toLowerCase()])}', style: forte),
          Text('Você me disse que evita.', style: NBText.corpo),
        ]),
      CartaoCuidar(titulo: 'No prato', filhos: [
        if (i.isEmpty) Text('Nada por aqui ainda.', style: NBText.corpo),
        for (final (n, k) in i.keys.toList().indexed)
          Linha(alimentos[k]!.nome,
              texto: medida(k, i[k]!),
              traco: n > 0,
              inicio: MediaQuery.sizeOf(context).width < 360 ? null : Quadro(alimentos[k]!.grupo?.icone ?? 'prato'),
              fim: Row(mainAxisSize: MainAxisSize.min, children: [
                BotaoRedondo('menos', dica: 'Menos ${alimentos[k]!.nome}', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => por(k, i[k]! - alimentos[k]!.passo)),
                const SizedBox(width: 6),
                BotaoRedondo('mais', dica: 'Mais ${alimentos[k]!.nome}', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => por(k, i[k]! + alimentos[k]!.passo)),
              ])),
        const SizedBox(height: 12),
        Text(i.isEmpty ? 'O que tem?' : 'Faltou algo?', style: apoio),
        Fichas({for (final k in sugestoes.take(i.isEmpty ? 8 : 4)) k: '+ ${alimentos[k]!.nome}', 'outro': 'Outro'},
            marcadas: const [], onTap: (k) => k == 'outro' ? escreverPrato(context, ref) : por(k, i.isEmpty ? alimentos[k]!.padrao : 1)),
      ]),
      if (m.calorias && i.isNotEmpty)
        CartaoCuidar(meio: true, filhos: [
          Text('Aproximadamente', style: apoio),
          Text(faixaTexto(i), textAlign: TextAlign.center, style: grande),
          Text('Medida caseira não pesa comida. Por isso mostro uma faixa.', textAlign: TextAlign.center, style: apoio),
        ]),
      if (moradores.isNotEmpty || edita)
        CartaoCuidar(titulo: 'Quem comeu junto?', filhos: [
          Fichas({'eu': 'Só eu', 'dois': 'Mais uma pessoa', if (moradores.length > 1 || edita) 'todos': 'A família toda'}, marcadas: [p.quem], onTap: (q) {
            final ids = [for (final x in moradores) '${x['id']}'];
            mudar(p.copia(quem: q, com: q == 'eu' ? [] : q == 'todos' || ids.length == 1 ? ids : []));
          }),
          if (!edita && p.quem == 'dois' && moradores.length > 1) ...[
            const SizedBox(height: 8),
            Text('Quem?', style: apoio),
            Fichas({for (final x in moradores) '${x['id']}': '${x['nome']}'}, marcadas: p.com, onTap: (id) => mudar(p.copia(com: [id]))),
          ],
          if (!edita && p.quem != 'eu')
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('Aparece para confirmar no celular de quem comeu. Cada um ajusta a sua porção.', style: apoio)),
        ]),
      if (edita) LinkCuidar('Apagar esta refeição', onTap: () => apagarRefeicao(context, ref, p)),
      ToqueAqui.botao('prato', child: BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: i.isEmpty ? null : () => guardarPrato(context, ref, p))),
    ]);
  }
}
