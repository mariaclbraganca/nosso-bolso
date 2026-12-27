import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/providers/casa_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../core/providers/cupom_provider.dart';
import '../../../../core/providers/ref_firme.dart';
import '../../../../core/services/aparelho_cuidar.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/icone.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../entradas_comida.dart' show ouvirFrase;
import '../navegacao.dart';
import 'guia.dart';

/// Três jeitos de contar o que chegou do mercado.
class GuardarCompras extends ConsumerWidget {
  const GuardarCompras({super.key});

  Future<void> _falar(WidgetRef ref) async {
    ref = ref.firme;
    final frase = await ouvirFrase(ref, 'Fale o que você comprou. Por exemplo: frango, tomate e pão francês');
    if (frase == null) return;
    final achei = comidasDaFrase(frase, (ref.read(casaProvider).valueOrNull ?? const Casa({})).nomes), c = ref.read(cozinhaProvider);
    if (achei.isEmpty) return avisar('Não reconheci nenhum alimento. Tente de novo ou escreva.');
    ref.read(cozinhaProvider.notifier).mudar(c.copia(escritos: {...c.escritos, ...achei}.toList()));
    ref.irComida(TelaComida.escreverCompras);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Guardar as compras'),
        const GuiaRaposa('Me mostre o cupom do mercado. Eu leio e anoto para você.'),
        BotaoGrande('Fotografar o cupom', 'O jeito mais rápido', icone: 'camera', principal: true, onTap: () => ref.irComida(TelaComida.fotoCupom)),
        BotaoGrande('Falar o que comprei', 'Diga os nomes, eu escrevo', icone: 'mic', onTap: () => _falar(ref)),
        BotaoGrande('Escrever o que comprei', 'Duas letras já bastam', icone: 'lapis', onTap: () => ref.irComida(TelaComida.escreverCompras)),
        Text('Também serve a foto das sacolas ou da geladeira aberta.', textAlign: TextAlign.center, style: apoio),
      ]);
}

/// Tira a foto e começa a ler. A leitura segue mesmo se a pessoa sair da tela.
Future<void> fotografarCupom(WidgetRef ref, {required bool galeria, bool resto = false}) async {
  ref = ref.firme;
  try {
    final f = await ref.read(aparelhoProvider).fotografar(galeria: galeria, largura: 1800);
    if (f == null) return;
    ref.irComida(TelaComida.cupomLendo);
    await ref.read(cupomProvider.notifier).ler(f.path, resto: resto);
  } catch (_) {
    avisar('Não consegui abrir a câmera. Confira a permissão do aplicativo.', erro: true);
  }
}

class FotoCupom extends ConsumerWidget {
  const FotoCupom({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Fotografar o cupom'),
        const GuiaRaposa('Deixe o cupom reto e com boa luz. Depois, toque em “Abrir a câmera”.'),
        BotaoLargo('Abrir a câmera', tipo: TipoBotao.principal, onTap: () => fotografarCupom(ref, galeria: false)),
        BotaoLargo('Escolher uma foto', onTap: () => fotografarCupom(ref, galeria: true)),
        const SizedBox(height: 12),
        Text('A foto passa pela inteligência artificial do Google. Depois de lida, ela é apagada do aplicativo.', textAlign: TextAlign.center, style: apoio),
      ]);
}

/// Espera visível até terminar, com a saída livre.
class LendoCupom extends ConsumerWidget {
  const LendoCupom({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Lendo o cupom'),
        const GuiaRaposa('Estou lendo. Pode sair, se quiser. Eu continuo e aviso quando terminar.'),
        CartaoCuidar(filhos: [
          const LinearProgressIndicator(minHeight: 10, color: NBColors.verde, backgroundColor: CorCuidar.trilho, semanticsLabel: 'Lendo o cupom'),
          const SizedBox(height: 14),
          for (final (icone, texto) in const [('ok', 'Foto guardada'), ('vai', 'Lendo os produtos'), ('vai', 'Depois: você confere')])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Icone(icone, tamanho: 20, cor: icone == 'ok' ? NBColors.verde : NBColors.tintaSuave),
                const SizedBox(width: 10),
                Expanded(child: Text(texto, style: NBText.corpo)),
              ]),
            ),
        ]),
        BotaoLargo('Fazer outra coisa enquanto isso', onTap: () => ref.irComida(TelaComida.despensa)),
      ]);
}

/// Não leu: a foto está guardada e há sempre outro caminho.
class CupomCaiu extends ConsumerWidget {
  const CupomCaiu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vazio = ref.watch(cupomProvider).estado == EstadoCupom.vazio;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Ainda não consegui'),
      GuiaRaposa(vazio ? 'Não achei nomes de alimentos nesta foto. Vamos tirar outra, mais de perto?' : 'A leitura não respondeu. A sua foto está guardada aqui, não precisa tirar outra.'),
      if (vazio)
        BotaoLargo('Tirar outra foto', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.fotoCupom))
      else
        BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () {
          ref.irComida(TelaComida.cupomLendo);
          ref.read(cupomProvider.notifier).deNovo();
        }),
      BotaoLargo('Escrever o que comprei', onTap: () => ref.irComida(TelaComida.escreverCompras)),
      LinkCuidar(vazio ? 'Desistir desta foto' : 'Tentar mais tarde', onTap: () {
        if (vazio) ref.read(cupomProvider.notifier).limpar();
        ref.irComida(TelaComida.despensa);
      }),
    ]);
  }
}
