import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/alimentos.dart' show junta;
import '../../../../core/cuidar/anamnese.dart' show casosGraves;
import '../../../../core/cuidar/plano_alimentar/textos.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../jejum/pergunta_saude.dart' show perguntarSaude;
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';
import 'casa_plano.dart';
import 'linha_plano.dart';
import 'navegar_plano.dart';

/// O plano de um dia, no formato da folha do nutricionista.
class TelaMeuPlano extends ConsumerWidget {
  const TelaMeuPlano(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.p, r = m.rascunho;
    if (!m.podeMontar) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Meu plano alimentar', para: TelaComida.semana),
        const GuiaRaposa('Falta pouco. Preciso de mais uma coisa sobre você antes de montar o plano.'),
        FaltaResposta(m),
        LinkCuidar('Ver o que eu entendi', onTap: () => ref.irComida(TelaComida.planoEntendi)),
      ]);
    }
    final dia = m.dia, avisos = r ? const <String>[] : avisosPlano(p, dia, diminuiu: m.energia.diminui);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Meu plano alimentar', para: TelaComida.semana),
      GuiaRaposa(r
          ? 'Este é um rascunho para levar. No seu caso, as quantidades ficam em branco, e o profissional preenche.'
          : 'Este é o seu plano para um dia. Quer mudar uma comida? Toque nela e veja o que vale o mesmo.'),
      CartaoCuidar(cor: NBColors.ambarClaro, titulo: r ? 'Não siga este rascunho ainda' : 'Proposta para o profissional avaliar', filhos: [
        Text(r ? 'Motivo: ${junta(p.freios)}.' : 'Montei com as suas respostas. Antes de seguir, leve ao médico ou nutricionista.', style: NBText.corpo),
        // Este motivo foi contado em Exercícios ou no Jejum: aqui também dá para corrigir.
        if (r && m.m.eu.saude.any(casosGraves.containsKey)) BotaoLargo('Mudar o que contei sobre a saúde', onTap: () => perguntarSaude(context, ref)),
      ]),
      FaltaNomeRemedio(m),
      if (avisos.isNotEmpty)
        CartaoCuidar(titulo: 'O que eu considerei', filhos: [Pontos(avisos)]),
      FaltaNoPlano(m),
      for (final e in dia.refeicoes.entries) RefeicaoDoPlano(m, e.key, e.value),
      if (!r) ...[
        CartaoCuidar(titulo: 'Sobremesa, 2 vezes na semana', filhos: [
          Text(p.tem('cond', 'pre') ? 'Fruta com canela ou o doce que o profissional combinar.' : 'Um pedaço pequeno do doce que você gosta, depois do almoço.', style: NBText.corpo),
        ]),
        CartaoCuidar(titulo: 'Refeição por prazer, 1 vez na semana', filhos: [
          Text('${diaDoPrazer(p)}. Coma o que gosta, com calma. Não precisa compensar depois.', style: NBText.corpo),
        ]),
      ],
      CartaoRecados('Orientações', orientacoesPlano(p, dia)),
      CartaoRecados('Cuidados com a sua saúde', m.cuidados),
      if (!r) BotaoLargo('Ver a lista de trocas', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.planoTrocas)),
      BotaoLargo('Ver a folha para a consulta', tipo: r ? TipoBotao.principal : TipoBotao.contorno, onTap: () => ref.irComida(TelaComida.planoFolha)),
      LinkCuidar('Conferir ou corrigir minhas respostas', onTap: () => ref.irComida(TelaComida.planoEntendi)),
      const SizedBox(height: 8),
      Text('Sugestão de retorno: em 3 ou 4 semanas, para ajustar pelo que aconteceu. As medidas são aproximadas e não substituem o profissional.', style: apoio),
    ]);
  }
}

/// O que falta para montar com segurança, e o botão que leva até lá.
class FaltaResposta extends ConsumerWidget {
  const FaltaResposta(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.p, f = p.faltaSaude;
    if (m.podeMontar) return const SizedBox.shrink();
    if (!p.temCorpo) {
      return CartaoCuidar(cor: NBColors.ambarClaro, titulo: 'Falta idade, altura ou peso', filhos: [
        Text('Sem os três eu não consigo calcular a quantidade de comida.', style: NBText.corpo),
        BotaoLargo('Preencher agora', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.planoSei)),
      ]);
    }
    final quais = f.length > 1 ? 'as perguntas sobre doenças e remédios' : f.single == 'cond' ? 'a pergunta sobre doenças' : 'a pergunta sobre remédios';
    return CartaoCuidar(cor: NBColors.ambarClaro, titulo: 'Falta uma resposta importante', filhos: [
      Text('Você pulou $quais. Sem isso eu não monto as quantidades, para não errar com a sua saúde.', style: NBText.corpo),
      BotaoLargo('Responder agora', tipo: TipoBotao.principal, onTap: () => ref.abrirPergunta(f.first, volta: TelaComida.plano)),
    ]);
  }
}

class FaltaNomeRemedio extends ConsumerWidget {
  const FaltaNomeRemedio(this.m, {super.key});
  final MeuPlano m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duvida = m.p.remedios.any((x) => x.duvida != null);
    if (!m.p.faltaNome && !duvida) return const SizedBox.shrink();
    return CartaoCuidar(cor: NBColors.ambarClaro, titulo: duvida ? 'Falta conferir um remédio' : 'Falta o nome do remédio', filhos: [
      Text(duvida ? 'Um nome ficou parecido com outro remédio. Alguns mudam o plano.' : 'Você marcou que toma remédio, mas não escreveu qual. Alguns mudam o plano.', style: NBText.corpo),
      BotaoLargo(duvida ? 'Conferir o nome' : 'Escrever o nome', tipo: TipoBotao.principal, onTap: () => ref.abrirPergunta('quais', volta: ref.read(telaComidaProvider))),
    ]);
  }
}
