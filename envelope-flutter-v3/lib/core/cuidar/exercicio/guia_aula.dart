/// O andamento de uma aula do Ultrax: cada frase com a sua cena, sem pressa.
library;

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/midia_treino.dart';
import 'aula.dart';

const oiUltrax = 'Oi, eu sou o Ultrax! Eu falo, mostro e a gente faz junto. Leva uns 2 minutos.';
const fimUltrax = 'Terminamos! Me conta, como foi para você?';

class GuiaAula extends ChangeNotifier {
  GuiaAula(this.aula, this.midia, {this.voz = true, this.musica = true}) {
    midia.telaAcesa(true);
    _falar(oiUltrax, _vez);
  }

  final Aula aula;
  final MidiaTreino midia;
  bool voz, musica;

  /// -1 = apresentação; depois as partes, "Agora você" e "Como foi?".
  int parte = -1;
  Cena cena = const Cena();
  String legenda = oiUltrax;
  bool falando = false, pausado = false, umaVez = false;
  int _vez = 0;
  bool _viu = false;

  int get total => aula.partes.length + 1;
  bool get fim => parte >= total;
  bool get tentando => parte == aula.partes.length;
  String get titulo => parte < 0 ? aula.titulo : fim ? 'Como foi?' : tentando ? 'Agora você' : aula.partes[parte].titulo;

  /// A tela avisa que o movimento passou inteiro.
  void passou() => _viu = true;

  void _mostrar(Cena c, {bool umaVez = false}) {
    cena = c;
    this.umaVez = umaVez;
    _viu = !c.mexe;
    notifyListeners();
  }

  /// Espera contando só o tempo sem pausa.
  Future<void> _esperar(int ms, int k) async {
    for (var t = 0; t < ms && k == _vez;) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!pausado) t += 50;
    }
  }

  Future<void> _verAteOFim(int k, {int maximo = 9000}) async {
    for (var t = 0; t < maximo && !_viu && k == _vez;) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!pausado) t += 50;
    }
  }

  /// Fala e só segue quando termina; sem voz, dá o tempo de ler.
  Future<void> _falar(String t, int k) async {
    if (k != _vez) return;
    legenda = t;
    falando = voz;
    notifyListeners();
    final falou = voz && await midia.dizer([t], ritmo: aula.calma ? .88 : 1);
    if (k != _vez) return;
    if (!falou) {
      falando = false;
      notifyListeners();
      await _esperar(900 + t.split(' ').length * 340, k);
    }
    if (k != _vez) return;
    falando = false;
    notifyListeners();
    await _esperar(350, k);
  }

  void ir(int n) {
    final k = ++_vez;
    midia.calar();
    parte = n;
    if (pausado) midia.segurar(false);
    pausado = falando = false;
    midia.musica(!musica || n < 0 || fim ? null : aula.calma ? 'yoga' : 'calistenia');
    if (n < 0) {
      cena = const Cena();
      _falar(oiUltrax, k);
    } else if (fim) {
      cena = const Cena();
      _falar(fimUltrax, k);
    } else {
      tentando ? _tentar(k) : _ensinar(aula.partes[n], k);
    }
    notifyListeners();
  }

  Future<void> _ensinar(ParteAula p, int k) async {
    for (final f in p.falas) {
      if (k != _vez) return;
      _mostrar(f.cena);
      await _falar(f.texto, k);
      await _verAteOFim(k);
    }
    await _esperar(p.falas.last.cena.ar.isNotEmpty ? 2000 : 900, k);
    if (k == _vez) ir(parte + 1);
  }

  Future<void> _tentar(int k) async {
    _mostrar(Cena(video: aula.video, de: 0, ate: 0));
    await _falar(aula.convite, k);
    if (aula.segue.isNotEmpty) {
      if (k != _vez) return;
      _mostrar(Cena(video: aula.video, ar: const ['Puxe o ar', 'Solte o ar']));
      for (final f in aula.segue) {
        await _esperar(!aula.respira ? 2000 : f == aula.segue.last ? 14000 : 6000, k);
        if (k != _vez) return;
        if (f == aula.segue.last) _mostrar(Cena(video: aula.video, de: 0, ate: 0));
        await _falar(f, k);
      }
    }
    for (final (i, c) in aula.contagem.indexed) {
      final tam = aula.doisLados ? .5 : 1.0, ini = aula.doisLados ? .5 * (i % 2) : 0.0;
      for (final m in const [0, 1]) {
        if (k != _vez) return;
        _mostrar(Cena(video: aula.video, de: ini + tam / 2 * m, ate: ini + tam / 2 * (m + 1) - .02, ar: [aula.ar[m]]), umaVez: true);
        await Future.wait([_falar(aula.comandos[m], k), _verAteOFim(k)]);
      }
      await _falar(c, k);
    }
    await _esperar(500, k);
    if (k == _vez) ir(parte + 1);
  }

  void pausar() {
    pausado = !pausado;
    midia.segurar(pausado);
    notifyListeners();
  }

  void mudarVoz() {
    voz = !voz;
    ir(parte);
  }

  void mudarMusica() {
    musica = !musica;
    midia.musica(!musica || parte < 0 || fim ? null : aula.calma ? 'yoga' : 'calistenia');
    notifyListeners();
  }

  /// Resposta final, em voz alta.
  void responder(bool foiBem) => _falar(foiBem ? aula.facil : aula.dificil, ++_vez);

  /// Para tudo, para abrir um aviso por cima.
  void calar() {
    _vez++;
    midia.parar();
    falando = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _vez = -1;
    midia
      ..parar()
      ..telaAcesa(false);
    super.dispose();
  }
}
