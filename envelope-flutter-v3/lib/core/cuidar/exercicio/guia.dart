/// Conduz o treino: conta o tempo e as repetições, fala e diz à tela o que
/// mostrar. Funciona igual sem voz e sem vídeo.
library;

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/midia_treino.dart';
import 'andamento.dart';
import 'montar_treino.dart';
import 'movimentos.dart';

class GuiaTreino extends ChangeNotifier {
  GuiaTreino(this.andamento, this.midia, {this.voz = true, this.musica = true, required this.aoTerminar}) {
    midia.telaAcesa(true);
    _comecar();
    _t = Timer.periodic(const Duration(milliseconds: 500), (_) => meioSegundo());
  }

  final Andamento andamento;
  final MidiaTreino midia;
  final VoidCallback aoTerminar;
  bool voz, musica;
  late final Timer _t;

  /// Segundos para se ajeitar antes de começar.
  int preparo = 0;

  /// Segundos passados (tempo) ou que faltam (descanso).
  int segundos = 0;
  int contadas = 0;
  bool pausado = false, facil = false, _meio = false, _fim = false, _seguro = false, _par = false;

  /// Figura do começo (0) ou do ponto mais difícil (1) do movimento.
  int posicao = 0;
  int _batidas = 0;

  /// O que falar quando a folha fechar.
  List<String>? _depois;

  Passo get passo => andamento.atual;
  int get alvo => passo.tempo ?? andamento.reps(passo);
  bool get porTempo => passo.tempo != null;

  /// Respiração: 4 segundos puxando, 6 soltando.
  bool get puxando => segundos % 10 < 4;
  int get contaAr => puxando ? 4 - segundos % 10 : 10 - segundos % 10;

  void _dizer(List<String> l) {
    if (_seguro) {
      _depois = l;
    } else if (voz && !pausado) {
      midia.dizer(l);
    }
  }

  void _comecar() {
    segundos = contadas = _batidas = posicao = 0;
    preparo = 0;
    _meio = facil = false;
    final p = passo;
    _tocarMusica();
    switch (p.tipo) {
      case TipoPasso.ar:
        _dizer(['Puxe o ar']);
      case TipoPasso.descanso:
        segundos = p.segundos!;
        _dizer(['Descanse. A seguir', movimentos[andamento.passos[andamento.pos + 1].mov]!.nome]);
      case TipoPasso.movimento:
        preparo = 6;
        _dizer([p.m.nome, if (p.nota.isNotEmpty) p.nota, p.m.dica]);
    }
  }

  void _tocarMusica() => midia.musica(!musica ? null : andamento.temForca && passo.tipo != TipoPasso.ar ? 'calistenia' : 'yoga');

  @visibleForTesting
  void meioSegundo() {
    if (pausado || _seguro || _fim) return;
    if (_par = !_par) andamento.segundos++;
    final p = passo;
    if (p.tipo == TipoPasso.movimento && preparo == 0 && !porTempo) return _repetir();
    _meio = !_meio;
    if (_meio) return;
    switch (p.tipo) {
      case TipoPasso.ar:
        if (++segundos >= p.segundos!) return proximo();
        if (segundos % 10 == 0) _dizer(['Puxe o ar']);
        if (segundos % 10 == 4) _dizer(['Solte devagar']);
      case TipoPasso.descanso:
        if (--segundos <= 0) return proximo();
        if (segundos <= 3) _dizer(['$segundos']);
      case TipoPasso.movimento when preparo > 0:
        if (--preparo == 0) _dizer(['Vamos']);
      case TipoPasso.movimento:
        if (++segundos >= alvo) return proximo();
        if (alvo - segundos == 5) _dizer(['Cinco segundos']);
    }
    notifyListeners();
  }

  /// Uma repetição a cada três segundos e meio.
  void _repetir() {
    final f = ++_batidas % 7;
    if (f == 1) posicao = 1;
    if (f == 4) posicao = 0;
    if (f == 0) {
      contadas++;
      _dizer(['$contadas']);
      if (contadas >= alvo) return proximo();
    }
    if (f == 0 || f == 1 || f == 4) notifyListeners();
  }

  void proximo() {
    pausado = false;
    midia.segurar(false);
    if (andamento.proximo()) return _terminar();
    _comecar();
    notifyListeners();
  }

  void encerrar() {
    andamento.parou = true;
    _terminar();
  }

  void _terminar() {
    if (_fim) return;
    _fim = true;
    midia.parar();
    aoTerminar();
  }

  void pausar() {
    pausado = !pausado;
    midia.segurar(pausado || _seguro);
    notifyListeners();
  }

  /// Uma folha está aberta por cima: o tempo espera.
  void segurar(bool sim) {
    _seguro = sim;
    midia.segurar(sim || pausado);
    final f = _depois;
    _depois = null;
    if (!sim && f != null && !_fim) _dizer(f);
  }

  void maisDescanso() {
    segundos += 15;
    notifyListeners();
  }

  void mudarFacil() {
    facil = !facil;
    _dizer([facil ? passo.m.facil! : passo.m.dica]);
    notifyListeners();
  }

  void mudarVoz() {
    voz = !voz;
    if (!voz) midia.calar();
    notifyListeners();
  }

  void mudarMusica() {
    musica = !musica;
    _tocarMusica();
    notifyListeners();
  }

  /// Muda a resposta sem mexer no tempo.
  void responder(VoidCallback f) {
    f();
    notifyListeners();
  }

  /// Cansaço no músculo não é dor: alivia e segue.
  void cansou() {
    andamento.cansou();
    andamento.pos < andamento.passos.length - 1 ? proximo() : encerrar();
  }

  String? trocar({String? dor}) {
    final n = andamento.trocar(dor: dor);
    if (n != null) {
      pausado = false;
      _comecar();
      notifyListeners();
    }
    return n;
  }

  @override
  void dispose() {
    _t.cancel();
    midia
      ..parar()
      ..telaAcesa(false);
    super.dispose();
  }
}
