import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'dias_mente.dart' show falaDiasSeguidos;
import 'mente_screen.dart';
import 'sente.dart' show deixarDiaLeve;

/// Abre o telefone com o número pronto; quem liga é a pessoa.
Future<void> _ligar(String numero) async {
  try {
    if (await launchUrl(Uri(scheme: 'tel', path: numero))) return;
  } catch (_) {/* sem telefone neste aparelho */}
  avisar('Este aparelho não abriu o telefone. O número é $numero.');
}

class FalarComAlguem extends ConsumerWidget {
  const FalarComAlguem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chama = ref.watch(menteProvider).doCombinado('chama');
    return TelaSimples('Falar com alguém', filhos: [
      const FalaRabbit('Você não precisa passar por isso sem companhia. Toque em um botão para ligar.',
          humor: UnicornMood.thinking, mais: 'O botão 188 liga para o CVV. Lá, uma pessoa escuta você, a qualquer hora, sem julgar. O botão 192 é para emergência.'),
      CartaoCuidar(titulo: 'Quero conversar agora', cor: NBColors.estouroClaro, filhos: [
        Text('CVV: atende de graça, 24 horas, por telefone.', style: NBText.corpo),
        BotaoLargo('Ligar para 188', tipo: TipoBotao.principal, onTap: () => _ligar('188')),
        const SizedBox(height: 14),
        Text('Se houver risco de alguém se machucar agora, ligue para o SAMU ou vá a um pronto-socorro.', style: NBText.corpo),
        BotaoLargo('Ligar para 192', tipo: TipoBotao.principal, onTap: () => _ligar('192')),
      ]),
      if (chama.isNotEmpty) CartaoCuidar(titulo: 'Quem você escolheu chamar', cor: CorCuidar.aguaClara, filhos: [Text('${emFrase(chama)}.', style: NBText.corpo)]),
      CartaoCuidar(titulo: 'Quero começar um cuidado', filhos: [
        Text('Posto de saúde', style: forte),
        Text('Peça acolhimento em saúde mental. É gratuito.', style: NBText.corpo),
        const SizedBox(height: 8),
        Text('CAPS', style: forte),
        Text('Atende sem encaminhamento quando está difícil dar conta do dia.', style: NBText.corpo),
      ]),
      const Nota('Quem já faz tratamento: continue com o seu médico. O aplicativo não muda remédio nem dá diagnóstico.'),
    ]);
  }
}

class DiasSeguidos extends ConsumerWidget {
  const DiasSeguidos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Posso falar uma coisa com você?', filhos: [
        const FalaRabbit(falaDiasSeguidos, humor: UnicornMood.thinking),
        CartaoCuidar(filhos: [
          Text('Não sei o motivo, e você não precisa me contar. Quando dura assim, conversar com um profissional ajuda de verdade.', style: NBText.corpo),
          const Nota('Ninguém da família foi avisado.'),
        ]),
        Resposta('Quero ajuda para procurar alguém', onTap: () {
          ref.jaConversou();
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const FalarComAlguem()));
        }),
        Resposta('Quero um dia mais leve', onTap: () {
          ref.jaConversou();
          deixarDiaLeve(context, ref);
        }),
        Resposta('Estou bem, foi só uma fase', onTap: () {
          ref.jaConversou();
          Navigator.pop(context);
        }),
        const Nota('Aparece uma vez, sem insistir.'),
      ]);
}

class AjudarAlguem extends StatelessWidget {
  const AjudarAlguem({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Ajudar uma pessoa da casa', filhos: [
        const FalaRabbit('Você não precisa resolver. Comece por esta pergunta.', mais: 'Você não precisa consertar o que a pessoa sente. Ficar perto já ajuda. E você também pode pedir ajuda para você.'),
        CartaoCuidar(cor: CorCuidar.aguaClara, filhos: [Text('“Você quer companhia ou quer ficar em silêncio?”', style: grande.copyWith(fontSize: 22))]),
        const CartaoCuidar(titulo: 'O que costuma ajudar', filhos: [
          Pontos(['Falar pouco e devagar', 'Oferecer uma coisa só: água, comida ou banho', 'Diminuir barulho e luz', 'Ficar por perto, mesmo sem conversar']),
        ]),
        const CartaoCuidar(titulo: 'O que costuma piorar', filhos: [
          Pontos(['Dizer “isso é besteira” ou “se esforça”', 'Fazer muitas perguntas seguidas', 'Discutir ou decidir coisa importante agora']),
        ]),
        CartaoCuidar(titulo: 'Se a pessoa falar em morrer ou se machucar', cor: NBColors.ambarClaro, filhos: [
          Text('Leve a sério, fique com ela e peça ajuda na hora.', style: NBText.corpo),
          BotaoLargo('Ver os telefones', onTap: () => abrirTela(context, const FalarComAlguem())),
        ]),
      ]);
}
