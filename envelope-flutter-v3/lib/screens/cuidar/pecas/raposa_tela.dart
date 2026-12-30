import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/providers/usuarios_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import 'guia_fala.dart';

/// O que a raposa diz em cada tela e como ela explica de outro jeito.
const falasDaRaposa = <String, (String, String)>{
  'hoje': ('O que você vai comer agora? Toque no + da refeição e me mostre o prato.', 'Aqui ficam as refeições do dia. O desenho do prato mostra os grupos que já apareceram. Não precisa completar tudo.'),
  'registrar': ('Me mostre o prato ou o cupom do que você comprou para comer.', 'A foto é o mais rápido. No cupom, o peso já vem escrito. Se preferir, fale o que tem no prato. “O de sempre” guarda os pratos que você mais repete.'),
  'cupom': ('Você comeu tudo?', 'Eu uso o peso que está no papel. Isto não entra na despensa: serve só para o que você comprou e já comeu.'),
  'cupomVarios': ('Marque só o que você comeu agora.', 'O que ficar sem marcar não entra na refeição nem na despensa. Compra para guardar em casa vai pela Despensa.'),
  'fotoCaiu': ('Não consegui ler a foto. Ela está guardada: escolha como continuar.', 'Pode ser a luz, a foto tremida ou a internet. Se preferir, escreva o que comeu: também funciona.'),
  'prato': ('Confira o prato. Está certo? Toque em “Guardar”.', 'Quer mudar a quantidade? Use o mais e o menos, ou toque no número e escreva o peso da balança. Para tirar um alimento, toque no menos até ele sumir. Sem balança, o palpite serve.'),
  'semana': ('Escolha uma coisa para comer mais nesta semana. Só uma.', 'Eu olho a semana inteira, não um prato só. Um dia diferente não muda nada.'),
  'meu': ('Aqui está o que eu sei sobre você. Mudou alguma coisa? Toque nela.', '“Seu retrato” são as suas respostas. “Meus exames” guarda os resultados. Só você vê os dois.'),
  'retrato': ('É assim que eu conheço você. Leia e corrija o que não for verdade.', 'Cada linha é uma resposta sua. Toque em “Mudar” para trocar só aquela, sem refazer tudo.'),
  'receitas': ('Toque em uma receita para abrir. Quer guardar a da família? Toque em “Guardar uma receita”.', 'O caderno é da casa toda. Pode tirar foto do papel antigo: eu leio e você confere.'),
  'exames': ('Traga o exame que você já tem. A leitura acontece no seu aparelho.', 'Eu só pego os números. Seu nome e o arquivo não saem dele. Ninguém da família vê.'),
  'conferir': ('Olhe um número por vez e compare com o papel.', 'O número no quadro é o que eu li. Embaixo fica a referência do laudo. Está diferente do papel? Toque e corrija.'),
  'resultado': ('Veja o que é e o que pôr no prato. Quem explica o resultado é o médico.', 'Eu comparo com a referência do próprio laudo. Isto não diz se você está doente.'),
  'repetir': ('Veja o que já está na hora e o que pode esperar.', 'Os prazos vêm de sociedades médicas e valem para quem está bem. O seu médico pode pedir antes ou depois: vale o que ele disser.'),
  'comparar': ('Veja o que mudou desde o registro anterior.', 'Os laudos trazem exames diferentes. Por isso eu comparo cada um com a última vez que ele apareceu. O que não veio agora continua guardado.'),
  'metas': ('A referência diz se está normal. A meta é onde você quer chegar.', 'Escolha uma por vez. Eu mostro o que os estudos com atletas dizem e quanto falta. Mais alto nem sempre é melhor.'),
  'meta': ('Veja o que os estudos dizem e escolha a sua meta.', 'A etiqueta mostra se a prova é forte ou ainda inicial. Se o médico deu outros números, use os dele.'),
  'nutrientes': ('Toque em um para ver o que ele faz e em qual comida está.', 'São as 13 vitaminas e os 14 minerais de que o corpo precisa. Eu olho as refeições que você registrou e escolho ideias com o que apareceu pouco.'),
  'nutriente': ('Veja para que serve e o que pôr no prato.', 'Eu conto os dias em que a comida apareceu, não a quantidade exata. Por isso não digo que falta no seu corpo: quem confirma é o médico.'),
  'planos': ('Está começando? Escolha o primeiro. Pode mudar depois.', 'O número é quantas horas ficar sem comer. Paramos em 18 horas de propósito.'),
  'corpo': ('Veja em que parte do jejum você está. É só para conhecer.', 'As horas são aproximadas e mudam de pessoa para pessoa. O que vale é como você se sente.'),
  'comer': ('Veja como voltar a comer com calma. Toque nas setas para ler.', 'Isto é um guia, não um exame. O que vale é como você se sente.'),
  'agua': ('Bebeu? Toque no botão grande. Cada toque é um copo.', 'O tamanho do copo muda nos ajustes, no sino. Tem problema no rim ou no coração? Siga a quantidade do médico.'),
  'terminou': ('Muito bem! Diga como está e toque em “Guardar”. Depois, coma com calma.', 'A hora saiu errada? Dá para corrigir o começo e o fim. Toda hora cuidada conta.'),
  'meuJejum': ('Olhe o que já deu certo. Aqui ninguém compara você com ninguém.', 'Os números são só seus. Dia de descanso também aparece, porque descansar faz parte.'),
};

/// A raposa no alto da tela. [texto] entra quando há algo do momento a dizer.
GuiaFala raposaNa(String tela, {String? texto, UnicornMood humor = UnicornMood.wave}) =>
    GuiaFala(UnicornType.raposa, texto ?? falasDaRaposa[tela]!.$1, mais: falasDaRaposa[tela]!.$2, humor: humor);

/// Telas que esta pessoa já abriu neste celular.
final telasVistasProvider = FutureProvider<Set<String>>((ref) async {
  final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
  return {...?(await SharedPreferences.getInstance()).getStringList('raposa_vistas_$dono')};
});

/// Contorno amarelo no lugar de tocar, só na primeira visita à tela.
class ToqueAqui extends ConsumerStatefulWidget {
  const ToqueAqui(this.tela, {super.key, required this.child, this.raio = 22, this.cima = 0, this.baixo = 0});
  const ToqueAqui.botao(this.tela, {super.key, required this.child}) : raio = 28, cima = 10, baixo = 0;
  const ToqueAqui.cartao(this.tela, {super.key, required this.child}) : raio = 20, cima = 0, baixo = 12;
  final String tela;

  /// [cima] e [baixo]: a folga que a peça já traz em volta.
  final double raio, cima, baixo;
  final Widget child;

  @override
  ConsumerState<ToqueAqui> createState() => _ToqueAquiState();
}

class _ToqueAquiState extends ConsumerState<ToqueAqui> {
  var _primeira = false;

  @override
  void initState() {
    super.initState();
    _olhar();
  }

  Future<void> _olhar() async {
    try {
      final vistas = await ref.read(telasVistasProvider.future);
      if (!mounted || !vistas.add(widget.tela)) return;
      setState(() => _primeira = true);
      final dono = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['id'] ?? '';
      await (await SharedPreferences.getInstance()).setStringList('raposa_vistas_$dono', [...vistas]);
    } catch (_) {/* sem memória do celular: só não mostra o contorno */}
  }

  @override
  Widget build(BuildContext context) => Semantics(
        hint: _primeira ? 'Comece por aqui' : null,
        child: Stack(fit: StackFit.passthrough, children: [
          widget.child,
          if (_primeira)
            Positioned.fill(
              top: widget.cima,
              bottom: widget.baixo,
              child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(widget.raio), border: Border.all(color: NBColors.ambarBarra, width: 4)))),
            ),
        ]),
      );
}
