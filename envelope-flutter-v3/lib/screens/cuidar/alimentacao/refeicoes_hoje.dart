import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/foto_arquivo.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'entradas_comida.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';

Widget figuraDoPrato(Itens i, {String? foto}) {
  final quadro = Quadro(gruposDe(i).firstOrNull?.icone ?? 'prato');
  if (foto == null) return quadro;
  return ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: FotoArquivo(foto, width: 46, height: 46, fit: BoxFit.cover, cacheWidth: 140, seFaltar: quadro),
  );
}

/// As quatro refeições do dia, com um toque para registrar cada uma.
class RefeicoesDeHoje extends ConsumerWidget {
  const RefeicoesDeHoje(this.m, {super.key});
  final MinhaComida m;

  void _abrir(BuildContext context, WidgetRef ref, int k) {
    final r = m.hoje[k];
    if (r.itens.isEmpty) {
      // Registrada pelo Jejum antes de existir o prato: dá para completar.
      ref.read(pratoProvider.notifier).state = Prato(qual: r.qual, indice: k, dia: m.agora, quem: r.quem);
    } else {
      ref.read(pratoProvider.notifier).state =
          Prato(qual: r.qual, itens: r.itens, nome: r.nome, foto: r.foto, quem: r.quem, indice: k, dia: m.agora, pesados: r.pesados);
    }
    ref.irComida(TelaComida.prato);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = refeicaoDaHora(m.agora.hour);
    return CartaoCuidar(titulo: 'Refeições de hoje', filhos: [
      for (final (n, q) in refeicoes.indexed)
        DecoratedBox(
          decoration: BoxDecoration(border: n == 0 ? null : const Border(top: BorderSide(color: NBColors.linha))),
          child: Row(children: [
            Expanded(
              child: Column(children: [
                if (!m.hoje.any((r) => r.qual == q))
                  Linha(q, texto: q == agora && !m.emJejum ? 'Agora é uma boa hora' : 'Nada registrado', inicio: const Quadro('prato', vazio: true), traco: false),
                for (final (k, r) in m.hoje.indexed)
                  if (r.qual == q)
                    Linha(q,
                        texto: '${r.nome}${m.calorias && r.itens.isNotEmpty ? '\n${r.conta.texto}' : ''}',
                        inicio: figuraDoPrato(r.itens, foto: r.foto),
                        fim: Text(r.hora, style: apoio),
                        traco: false,
                        onTap: () => _abrir(context, ref, k)),
              ]),
            ),
            const SizedBox(width: 8),
            if (BotaoRedondo('mais', dica: 'Registrar ${q.toLowerCase()}', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, tamanho: 46, onTap: () => anotar(ref, m, q)) case final Widget b)
              q == agora ? ToqueAqui('hoje', child: b) : b,
          ]),
        ),
    ]);
  }
}

/// "Fulano registrou o almoço de vocês."
class ConviteMesa extends ConsumerWidget {
  const ConviteMesa(this.m, this.convite, {super.key});
  final MinhaComida m;
  final Map<String, dynamic> convite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = (convite['refeicao'] as Map).cast<String, dynamic>(), i = itensDe(r['i'], r['g'], r['x']);
    final c = contem(i, m.eu.evita);
    return CartaoCuidar(titulo: 'Vocês comeram juntos?', icone: 'gente', filhos: [
      Text('${convite['de']} registrou ${'${r['q']}'.toLowerCase()}: ${r['t']}.', style: NBText.corpo),
      if (c.isNotEmpty) Text('Tem ${junta([for (final e in c) restricoes[e]!.toLowerCase()])}, que você evita.', style: apoio.copyWith(color: NBColors.ambarTexto)),
      BotaoLargo('Comi também', tipo: TipoBotao.principal, onTap: () => aceitarConvite(ref, convite, i)),
      LinkCuidar('Não comi', onTap: () => recusarConvite(ref, convite)),
    ]);
  }
}

Future<bool> confirmar(BuildContext context, String titulo, String? texto, String sim) async =>
    await abrirFolha<bool>(context, titulo, (c, _) => [
          if (texto != null) Text(texto, style: NBText.corpo),
          BotaoLargo(sim, tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
        ]) ==
    true;
