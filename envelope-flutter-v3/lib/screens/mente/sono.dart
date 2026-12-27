import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'mente_screen.dart';
import 'preocupacao.dart';

class SonoTela extends ConsumerWidget {
  const SonoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(menteProvider), h = m.horaDeDormir;
    return TelaSimples('Me preparar para dormir', filhos: [
      const FalaRabbit('São quatro passos, um de cada vez. Pode começar agora ou pedir para eu avisar.',
          humor: UnicornMood.love, mais: 'Dormir em um horário parecido todo dia ajuda muito o humor e a atenção. Eu aviso uma vez só, na hora que você escolher.'),
      BotaoLargo('Começar agora', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const PassosDoSono())),
      const SizedBox(height: 16),
      CartaoCuidar(titulo: 'Avisar todo dia neste horário', filhos: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          BotaoRedondo('menos', dica: 'Meia hora mais cedo', cor: NBColors.verdeClaro, onTap: () => ref.avisoDeDormir(hora: mudarHoraDeDormir(h, -30))),
          SizedBox(width: 130, child: FittedBox(fit: BoxFit.scaleDown, child: Text(horaEscrita(h), style: NBText.tituloTela))),
          BotaoRedondo('mais', dica: 'Meia hora mais tarde', cor: NBColors.verdeClaro, onTap: () => ref.avisoDeDormir(hora: mudarHoraDeDormir(h, 30))),
        ]),
        BotaoLargo(m.avisaDormir ? 'Desligar o aviso' : 'Ligar o aviso', onTap: () => ref.avisoDeDormir(ligado: !m.avisaDormir)),
        Nota(m.avisaDormir ? 'Ligado. Eu aviso às ${horaEscrita(h)}, uma vez só.' : 'Desligado.'),
      ]),
    ]);
  }
}

class PassosDoSono extends StatefulWidget {
  const PassosDoSono({super.key});

  @override
  State<PassosDoSono> createState() => _PassosDoSonoState();
}

class _PassosDoSonoState extends State<PassosDoSono> {
  var _n = 0;

  void _segue() {
    if (_n < passosDoSono.length - 1) return setState(() => _n++);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const _BoaNoite()));
  }

  @override
  Widget build(BuildContext context) {
    final (titulo, texto, botao) = passosDoSono[_n];
    return TelaSimples('Passo ${_n + 1} de ${passosDoSono.length}', passo: (_n + 1, passosDoSono.length), onVoltar: _n == 0 ? null : () => setState(() => _n--), filhos: [
      FalaRabbit('$titulo.', humor: UnicornMood.love),
      CartaoCuidar(cor: NBColors.lavandaClara, filhos: [Text(texto, style: NBText.corpo.copyWith(fontSize: 20, height: 1.4))]),
      if (_n == 1)
        BotaoLargo('Guardar uma preocupação', onTap: () async {
          await abrirTela(context, const TirarPreocupacao(voltarSo: true));
          if (mounted) _segue();
        }),
      BotaoLargo(botao, tipo: TipoBotao.principal, onTap: _segue),
      LinkCuidar('Parar', onTap: () => voltarParaMente(context)),
    ]);
  }
}

/// A tela fica escura; um toque volta.
class _BoaNoite extends StatelessWidget {
  const _BoaNoite();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0B0E14),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => voltarParaMente(context),
          child: SizedBox.expand(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Boa noite.\n\nPode guardar o celular. Para voltar, toque na tela.', textAlign: TextAlign.center, style: NBText.corpo.copyWith(fontSize: 18, color: const Color(0xFF9AA3B5))),
              ),
            ),
          ),
        ),
      );
}
