import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/conta_calorias.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/foto_arquivo.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'entradas_comida.dart';
import 'guardar_comida.dart';
import 'ler_comida.dart' show guardarPesos;
import 'linha_gramas.dart';
import 'navegacao.dart';
import 'qual_fruta.dart';

/// Conferir e ajustar o prato antes de guardar.
class PratoComida extends ConsumerWidget {
  const PratoComida(this.m, this.p, {super.key});
  final MinhaComida m;
  final Prato p;

  String? get _fala {
    if (p.semIA) return 'Estou sem a IA agora. Usei só o que eu já conheço. ${p.nao.isEmpty ? '' : 'Não reconheci: ${p.nao.join(', ')}. '}Confira.';
    if (p.nao.isNotEmpty) return 'Não reconheci: ${p.nao.join(', ')}. ${p.itens.isEmpty ? 'Escreva de outro jeito?' : 'O resto está aqui.'}';
    final sem = [for (final k in p.itens.keys) if (semCalorias(k)) '“${alimentos[k]!.nome}”'];
    if (sem.isNotEmpty) return 'Não conheço ${junta(sem)}. Não vou trocar por outra comida: você escolhe.';
    if (p.indice != null) return 'Quer mudar alguma coisa?';
    if (p.doCupom && p.itens.isNotEmpty && !m.eu.semCalorias && p.itens.keys.every(p.pesados.contains)) return 'O peso veio do cupom. Está certo? Toque em “Guardar”.';
    if (p.foto != null) return p.itens.isEmpty ? 'O que tem no prato? Toque para montar.' : m.eu.semCalorias ? 'Confira o que eu achei. Está certo? Toque em “Guardar”.' : 'Pela foto, o peso é só um palpite. Tem balança? Toque no número e corrija.';
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = p.itens, c = contem(i, m.eu.evita), edita = p.indice != null, moradores = m.casa.moradores;
    void mudar(Prato n) => ref.read(pratoProvider.notifier).state = n;
    void por(String k, double v, {bool pesado = false, String? aprendeu}) => mudar(p.copia(
        aprendeu: aprendeu,
        pesados: pesado ? {...p.pesados, k} : p.pesados.difference({k}),
        itens: v <= 0 ? {for (final e in i.entries) if (e.key != k) e.key: e.value} : {...i, k: v}, manterNome: v > 0 && i.containsKey(k)));
    /// O peso escrito é certo; se a pessoa disse quantos comeu, vale para a próxima.
    void pesei(String k, double v) {
      final q = alimentos[k] is AlimentoProprio ? p.contados[k] : null;
      por(k, v, pesado: true, aprendeu: q == null ? null : alimentos[k]!.nome.toLowerCase());
      if (q != null) guardarPesos(ref, {apelido(alimentos[k]!.nome): {'g': gramas(k, v) / q, 'b': true}});
    }

    /// A fruta entra com o nome dela; a que estava sem nome dá lugar, com o mesmo peso.
    Future<void> fruta() async {
      final k = await escolherFruta(context, m);
      if (k == null || k == 'fruta' && i.containsKey('fruta')) return;
      final v = i['fruta'] == null ? alimentos[k]!.padrao : deGramas(k, gramas('fruta', i['fruta']!));
      mudar(p.copia(itens: {for (final e in i.entries) if (e.key != 'fruta') e.key: e.value, k: i[k] ?? v}));
    }

    final conta = ContaCalorias.doPrato(i, p.pesados), proprias = i.keys.any((k) => alimentos[k] is AlimentoProprio);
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
                          if (!guardado) {'n': p.titulo, ...guardarItens(i)},
                          for (final s in m.sempre) if (s.n != p.titulo) {'n': s.n, ...guardarItens(s.i)},
                        ],
                      }))),
      if (p.foto != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: FotoArquivo(p.foto!, height: 150, fit: BoxFit.cover, cacheWidth: 900),
        ),
      raposaNa('prato', texto: _fala),
      if (c.isNotEmpty)
        CartaoCuidar(cor: NBColors.ambarClaro, filhos: [
          Text('${contem({for (final e in i.entries) if (alimentos[e.key] is! AlimentoProprio) e.key: e.value}, m.eu.evita).isEmpty ? 'Confira: pode ter' : 'Atenção: tem'} ${junta([for (final e in c) restricoes[e]!.toLowerCase()])}', style: forte),
          Text('Você me disse que evita.', style: NBText.corpo),
        ]),
      if (c.isEmpty && proprias && m.eu.evita.isNotEmpty)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('Não garanto que não tenha ${junta([for (final e in m.eu.evita) if (restricoes[e] != null) restricoes[e]!.toLowerCase()])}. Confira com quem fez ou no rótulo.', style: apoio)),
      CartaoCuidar(titulo: 'No prato', filhos: [
        if (i.isEmpty) Text('Nada por aqui ainda.', style: NBText.corpo),
        for (final (n, k) in i.keys.toList().indexed)
          LinhaGramas(k, i[k]!, semNumeros: m.eu.semCalorias, traco: n > 0, quantos: p.contados[k], lembrado: m.pesos.containsKey(apelido(alimentos[k]!.nome)), onMudou: (v) => por(k, v), onPesou: (v) => pesei(k, v)),
        for (final k in i.keys)
          if (semCalorias(k)) ...[
            if (!edita)
              BotaoLargo('Escrever de outro jeito', onTap: () {
                por(k, 0);
                escreverPrato(context, ref);
              }),
            LinkCuidar('Tirar ${alimentos[k]!.nome.toLowerCase()}', onTap: () => por(k, 0)),
          ],
        if (i.containsKey('fruta')) LinkCuidar('Dizer qual fruta foi', onTap: fruta),
        const SizedBox(height: 12),
        Text(i.isEmpty ? 'O que tem?' : 'Faltou algo?', style: apoio),
        Fichas({for (final k in sugestoes.take(i.isEmpty ? 8 : 4)) k: '+ ${alimentos[k]!.nome}', 'outro': 'Outro'},
            marcadas: const [], onTap: (k) => k == 'outro' ? escreverPrato(context, ref) : k == 'fruta' ? fruta() : por(k, alimentos[k]!.padrao)),
      ]),
      if (m.calorias && i.isNotEmpty)
        CartaoCuidar(meio: true, filhos: [
          Text(conta.texto, textAlign: TextAlign.center, style: grande),
          if (conta.kcal > 0) Text('${conta.varia}${i.keys.every(p.pesados.contains) ? '' : '. Com o peso da balança, fica mais perto'}', textAlign: TextAlign.center, style: apoio),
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
