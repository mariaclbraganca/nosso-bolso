import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajuda_mente.dart';
import 'mente_screen.dart';
import 'preocupacao.dart';

class CalmaTela extends StatelessWidget {
  const CalmaTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Acalmar a mente', filhos: [
        const FalaRabbit('Escolha um. Se não souber qual, comece pelo primeiro.', mais: 'Os três servem para acalmar. Se não souber qual, toque no primeiro. Se um não ajudar, pare e tente outro, ou nenhum.'),
        BotaoGrande('Respirar comigo', '1 minuto. Eu mostro a hora de cada passo', icone: 'nuvem', principal: true, onTap: () => abrirTela(context, const RespirarTela())),
        BotaoGrande('Prestar atenção em volta', '3 minutos. Boa quando a cabeça não para', icone: 'sol', onTap: () => abrirTela(context, const EmVoltaTela())),
        BotaoGrande(Acao.tira.nome, '1 minuto. Você fala ou escreve', icone: 'lapis', onTap: () => abrirTela(context, const TirarPreocupacao())),
        const PrecisoDeAjuda(),
      ]);
}

/// O círculo cresce para puxar o ar e diminui para soltar, por um minuto.
class RespirarTela extends StatefulWidget {
  const RespirarTela({super.key});

  @override
  State<RespirarTela> createState() => _RespirarTelaState();
}

class _RespirarTelaState extends State<RespirarTela> {
  Timer? _t;
  DateTime? _inicio;
  var _s = 0;

  void _comecar() {
    _inicio = DateTime.now();
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final s = DateTime.now().difference(_inicio!).inSeconds;
      if (s >= segundosDeAr) {
        _t?.cancel();
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ComoFicou(Acao.ar)));
      } else if (s != _s) {
        setState(() => _s = s);
      }
    });
    setState(() => _s = 0);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vai = _inicio != null, puxa = vai && puxando(_s);
    return TelaSimples('Respirar por 1 minuto', filhos: [
      Semantics(liveRegion: true, child: Text(!vai ? 'Toque em “Começar” e siga o Rabbit' : puxa ? 'Puxe o ar pelo nariz' : 'Solte devagar pela boca', textAlign: TextAlign.center, style: grande)),
      SizedBox(
        height: 290,
        child: Center(
          child: AnimatedContainer(
            duration: Duration(seconds: puxa ? 4 : 6),
            curve: Curves.easeInOut,
            width: puxa ? 270 : 170,
            height: puxa ? 270 : 170,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: CorCuidar.aguaClara, shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: CorCuidar.agua, width: 3))),
            child: const UnicornWidget(type: UnicornType.rabbit, mood: UnicornMood.chaos, size: 104),
          ),
        ),
      ),
      Text(vai ? 'Faltam ${segundosDeAr - _s} segundos' : '1 minuto', textAlign: TextAlign.center, style: forte),
      if (!vai) BotaoLargo('Começar', tipo: TipoBotao.principal, onTap: _comecar),
      LinkCuidar('Parar', onTap: () => Navigator.pop(context)),
      const Nota('O círculo cresce: puxe o ar. Diminui: solte. Se ficar com tontura, pare e respire do seu jeito.', meio: true),
    ]);
  }
}

class EmVoltaTela extends StatefulWidget {
  const EmVoltaTela({super.key});

  @override
  State<EmVoltaTela> createState() => _EmVoltaTelaState();
}

class _EmVoltaTelaState extends State<EmVoltaTela> {
  var _n = 0;
  void _segue() => _n < emVolta.length - 1 ? setState(() => _n++) : Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ComoFicou(Acao.volta)));

  @override
  Widget build(BuildContext context) {
    final (oque, como) = emVolta[_n];
    return TelaSimples('Prestar atenção em volta', passo: (_n + 1, emVolta.length), onVoltar: _n == 0 ? null : () => setState(() => _n--), filhos: [
      FalaRabbit('Procure $oque.', mais: 'Quando a cabeça corre, olhar para o que está em volta ajuda a voltar para o agora. Não precisa falar em voz alta nem achar tudo.'),
      CartaoCuidar(cor: CorCuidar.aguaClara, filhos: [Text(como, style: NBText.corpo.copyWith(fontSize: 20, height: 1.4))]),
      BotaoLargo(_n < emVolta.length - 1 ? 'Já procurei, ir para a próxima' : 'Terminar', tipo: TipoBotao.principal, onTap: _segue),
      if (_n < emVolta.length - 1) LinkCuidar('Pular esta', onTap: _segue),
      LinkCuidar('Parar', onTap: () => voltarParaMente(context)),
    ]);
  }
}

class ComoFicou extends ConsumerWidget {
  const ComoFicou(this.oque, {super.key});
  final Acao oque;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Terminou', filhos: [
        const FalaRabbit('Pronto. Como ficou agora?', humor: UnicornMood.celebrate),
        Resposta('Melhorou um pouco', onTap: () {
          ref.ajudouComigo(oque.name);
          voltarParaMente(context);
          avisar('Que bom. Guardei que isso ajuda você.');
        }),
        Resposta('Ficou igual', onTap: () {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const CalmaTela()));
          avisar('Tudo bem. Você pode tentar outro jeito.');
        }),
        Resposta('Piorou', onTap: () {
          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const FalarComAlguem()));
          avisar('Então vamos parar por aqui. Falar com alguém pode ajudar mais.');
        }),
        LinkCuidar('Não quero responder', onTap: () => voltarParaMente(context)),
      ]);
}
