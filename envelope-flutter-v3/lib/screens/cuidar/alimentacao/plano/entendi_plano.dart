import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart' show junta;
import '../../../../core/cuidar/plano_alimentar/textos.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';
import 'linha_plano.dart';
import 'meu_plano.dart';
import 'navegar_plano.dart';

/// O que a raposa concluiu, com cada resposta aberta para corrigir.
class EntendiPlano extends ConsumerWidget {
  const EntendiPlano(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.p, primeira = primeiraMudanca(p), jeito = jeitoDela(p);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('O que eu entendi', para: TelaComida.plano),
      GuiaRaposa(m.rascunho
          ? 'Obrigada por contar. No seu caso, quem monta as porções é o médico ou nutricionista. Eu preparo a consulta com você.'
          : 'Obrigada por contar. Veja se é isso mesmo. Se algo estiver errado, toque para corrigir.'),
      if (m.rascunho)
        CartaoCuidar(cor: NBColors.ambarClaro, titulo: 'Aqui eu paro antes das porções', filhos: [
          Text('Motivo: ${junta(p.freios)}.\nVocê leva a folha pronta e volta com o plano que o profissional ajustar.', style: NBText.corpo),
        ]),
      FaltaResposta(m),
      FaltaNomeRemedio(m),
      if (p.sofre)
        CartaoCuidar(cor: NBColors.lavandaClara, titulo: 'Sobre comida fazer você sofrer', filhos: [
          Text('Obrigada por confiar em mim. Vou esconder os números do seu plano.\nUm psicólogo ou nutricionista pode ajudar com isso. O posto de saúde também atende.', style: NBText.corpo),
        ]),
      if (primeira case (final titulo, final texto))
        CartaoCuidar(cor: NBColors.verdeClaro, titulo: 'Primeira mudança', filhos: [
          Text(titulo, style: grande),
          Text(texto, style: NBText.corpo),
          if (p.respondeu('comum') && p.um('comum') != 'sim') Text('Ontem não foi um dia comum. Vale refazer essa parte em outro dia.', style: apoio),
        ]),
      CartaoRecados('Cuidados que vou ter', m.cuidados),
      if (jeito.isNotEmpty) CartaoCuidar(titulo: 'Do seu jeito', filhos: [Pontos(jeito)]),
      CartaoCuidar(filhos: [
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          title: Text('Conferir ou corrigir minhas respostas', style: forte),
          children: [
            Linha(m.m.eu.corpo.isEmpty ? 'Você pulou esta' : m.m.eu.corpo, texto: 'Idade, altura e peso', traco: false, onTap: () => ref.irComida(TelaComida.planoSei), fim: const _Mudar()),
            for (final q in p.visiveis) Linha(p.dita(q), texto: q.titulo, onTap: () => ref.abrirPergunta(q.chave, volta: TelaComida.planoEntendi), fim: const _Mudar()),
          ],
        ),
      ]),
      BotaoLargo('Ver meu plano alimentar', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.plano)),
      LinkCuidar('Ver a folha para levar à consulta', onTap: () => ref.irComida(TelaComida.planoFolha)),
    ]);
  }
}

class _Mudar extends StatelessWidget {
  const _Mudar();

  @override
  Widget build(BuildContext context) => Text('Mudar', style: NBText.rotulo.copyWith(color: NBColors.verde, fontSize: 15));
}
