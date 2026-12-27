import 'package:flutter/material.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';

/// Os onze assuntos da reunião, um por tela.
enum Passo {
  certo('Abertura', 'O que deu certo'),
  mes('Dinheiro', 'Como o mês começa'),
  variam('Dinheiro', 'Gastos que variam'),
  semana('Dinheiro', 'Gastos da semana'),
  ritmo('Dinheiro', 'Como o mês vai fechar'),
  sete('Dinheiro', 'Contas dos próximos 7 dias'),
  comida('Nossa vida', 'O que a casa comprou de comida'),
  corpo('Nossa vida', 'Corpo e mente'),
  metas('Nossa vida', 'Nossas metas'),
  sonho('Nossa vida', 'Descanso e sonho'),
  combina('Combinados', 'O que vamos combinar');

  const Passo(this.bloco, this.nome);
  final String bloco, nome;
}

/// Reais sem centavos: na conversa, o número redondo basta.
String reais(double v) => brl(v.round(), curto: true);

/// O número que importa no cartão.
class Numero extends StatelessWidget {
  const Numero(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: Text(texto, style: NBText.tituloTela.copyWith(fontSize: 32, height: 1.2)))),
      );
}

/// Barra com um risco: quanto já foi e em que ponto do mês estamos.
class BarraComRisco extends StatelessWidget {
  const BarraComRisco(this.partes, {super.key, required this.risco, required this.leitura});

  /// (tamanho de 0 a 1, cor), da esquerda para a direita.
  final List<(double, Color)> partes;
  final double risco;
  final String leitura;

  @override
  Widget build(BuildContext context) => Semantics(
        label: leitura,
        excludeSemantics: true,
        child: SizedBox(
          height: 20,
          child: LayoutBuilder(builder: (_, c) {
            final l = c.maxWidth;
            return Stack(children: [
              Positioned.fill(
                top: 3,
                bottom: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: ColoredBox(
                    color: NBColors.afundado,
                    child: Row(children: [for (final (t, cor) in partes) SizedBox(width: (l * t.clamp(0, 1)).floorToDouble(), child: ColoredBox(color: cor, child: const SizedBox.expand()))]),
                  ),
                ),
              ),
              Positioned(left: (l * risco.clamp(0, 1) - 1.5).clamp(0, l - 3), top: 0, bottom: 0, width: 3, child: const ColoredBox(color: NBColors.tinta)),
            ]);
          }),
        ),
      );
}

/// Bolinha de cor com o que ela quer dizer.
class Legenda extends StatelessWidget {
  const Legenda(this.cor, this.texto, {super.key, this.risco = false});
  final Color cor;
  final String texto;
  final bool risco;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          SizedBox(width: 18, child: Center(child: Container(width: risco ? 3 : 14, height: 14, decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(risco ? 0 : 5))))),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: NBText.corpo)),
        ]),
      );
}

/// O dinheiro ainda não chegou do servidor.
class SemDinheiro extends StatelessWidget {
  const SemDinheiro({super.key});

  @override
  Widget build(BuildContext context) => CartaoCuidar(titulo: 'Ainda estou juntando os números', filhos: [
        Text('Se demorar, confira a internet. Vocês podem continuar a reunião e voltar aqui depois.', style: NBText.corpo),
      ]);
}

/// Avisa que faltou o que vem do servidor, sem parar a conversa.
class SemServidor extends StatelessWidget {
  const SemServidor({super.key});

  @override
  Widget build(BuildContext context) => CartaoCuidar(titulo: 'Não consegui buscar esta parte', filhos: [
        Text('Confira a internet. Vocês podem conversar sobre isto mesmo assim.', style: NBText.corpo),
      ]);
}

const verdeDaBarra = NBColors.verde, ambarDaBarra = NBColors.ambarBarra, vermelhoDaBarra = NBColors.estouro;

Color corDoPasso(PassoDaCategoria p) => switch (p) { PassoDaCategoria.passou => vermelhoDaBarra, PassoDaCategoria.rapido => ambarDaBarra, _ => verdeDaBarra };
