import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/exercicio/caminhada.dart' show relogioDe;
import '../../../../core/cuidar/exercicio/corda.dart';
import '../../../../core/services/midia_treino.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/tela_simples.dart';
import '../pecas_treino.dart' show BarraProgresso;
import '../ultrax_fala.dart' show BalaoUltrax;
import 'cena_corda.dart';

/// A partida: o relógio, o Ultrax no ritmo e as estrelas chegando.
class PartidaCorda extends ConsumerStatefulWidget {
  const PartidaCorda({super.key, required this.jogo, required this.corda, required this.voz, required this.musica, required this.onFim});
  final JogoCorda jogo;
  final Corda corda;
  final bool voz, musica;

  /// Segundos que passaram; é chamado uma vez só.
  final ValueChanged<int> onFim;

  @override
  ConsumerState<PartidaCorda> createState() => _PartidaCordaState();
}

class _PartidaCordaState extends ConsumerState<PartidaCorda> with WidgetsBindingObserver {
  late final MidiaTreino _midia = ref.read(midiaTreinoProvider);
  late final Timer _relogio = Timer.periodic(const Duration(seconds: 1), (_) => _passou());
  var _s = 0, _pausa = false, _acabou = false;

  static const _nomes = {FaseCorda.aquece: 'Aquecer', FaseCorda.pula: 'Pule!', FaseCorda.descansa: 'Descanse', FaseCorda.solta: 'Soltar o corpo'};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _relogio;
    _midia.telaAcesa(true);
    if (widget.musica) _midia.musica('calistenia');
    _dizer(falaDaCorda(widget.jogo.trechos.first));
  }

  void _dizer(String t) {
    if (widget.voz) _midia.dizer([t]);
  }

  void _passou() {
    if (_pausa || _acabou) return;
    final antes = widget.jogo.em(_s);
    setState(() => _s++);
    if (_s >= widget.jogo.total) return _terminar();
    final agora = widget.jogo.em(_s);
    if (agora.indice != antes.indice) {
      HapticFeedback.mediumImpact();
      _dizer(falaDaCorda(agora.trecho, semPulo: widget.jogo.semPulo));
    } else if (agora.falta == 6 && agora.trecho.fase != FaseCorda.solta) {
      _dizer('Cinco segundos');
    }
  }

  void _terminar() {
    if (_acabou) return;
    _acabou = true;
    _relogio.cancel();
    widget.onFim(_s);
  }

  void _pausar(bool sim) {
    if (_pausa == sim) return;
    setState(() => _pausa = sim);
    if (sim) _midia.calar();
    if (widget.musica) _midia.musica(sim ? null : 'calistenia');
  }

  /// Saiu do app: o jogo espera.
  @override
  void didChangeAppLifecycleState(AppLifecycleState e) {
    if (e == AppLifecycleState.paused && !_acabou) _pausar(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relogio.cancel();
    _midia.parar();
    _midia.telaAcesa(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.jogo;
    final (:trecho, indice: _, :falta) = j.em(_s);
    final pula = trecho.fase == FaseCorda.pula, ganhas = j.estrelas(_s);
    final total = widget.corda.estrelas + ganhas, lugar = lugarCom(total);
    final gesto = _pausa ? GestoCorda.parado : pula && !j.semPulo ? GestoCorda.pula : GestoCorda.marcha;
    final altura = (MediaQuery.sizeOf(context).height * .38).clamp(230.0, 340.0);
    return TelaSimples('Pular corda', onVoltar: _terminar, filhos: [
      Stack(children: [
        CenaCorda(lugar: lugar, gesto: gesto, cor: widget.corda.cor, estrelas: ganhas, altura: altura),
        Positioned(left: 10, top: 10, child: _Placa('$ganhas', icone: 'estrela', dito: '$ganhas estrelas nesta vez')),
        Positioned(right: 10, top: 10, child: _Placa(lugaresDaCorda[lugar].nome)),
      ]),
      const SizedBox(height: 10),
      CartaoCuidar(cor: pula ? NBColors.verdeClaro : NBColors.cartao, meio: true, filhos: [
        Text(_pausa ? 'Pausa' : j.semPulo && pula ? 'Passo leve!' : _nomes[trecho.fase]!, style: NBText.tituloTela.copyWith(fontSize: 26)),
        Text(relogioDe(falta), style: NBText.saldo.copyWith(fontSize: 52, height: 1.1)),
        Text(trecho.rodada == 0 ? '${j.rodadas} rodadas' : 'Rodada ${trecho.rodada} de ${j.rodadas}', style: apoio),
        const SizedBox(height: 8),
        BarraProgresso(_s / j.total, NBColors.verde),
      ]),
      BalaoUltrax(_pausa ? 'Pausa. Quando quiser, a gente continua.' : falaDaCorda(trecho, semPulo: j.semPulo), desenho: false),
      BotaoLargo(_pausa ? 'Continuar' : 'Pausar', tipo: _pausa ? TipoBotao.principal : TipoBotao.contorno, onTap: () => _pausar(!_pausa)),
      BotaoLargo('Terminar agora', onTap: _terminar),
      const Nota('Dor, tontura ou falta de ar forte: pare e sente.', meio: true),
    ]);
  }
}

class _Placa extends StatelessWidget {
  const _Placa(this.texto, {this.icone, this.dito});
  final String texto;
  final String? icone, dito;

  @override
  Widget build(BuildContext context) => Semantics(
        label: dito ?? texto,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: NBColors.cartao.withValues(alpha: .92), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icone != null) ...[Icone(icone!, tamanho: 20, cor: NBColors.ambarTexto), const SizedBox(width: 6)],
            Text(texto, style: forte),
          ]),
        ),
      );
}
