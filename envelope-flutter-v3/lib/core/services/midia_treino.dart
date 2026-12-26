import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _raiz = 'assets/exercicios';
String figuraDoMovimento(String nome) => '$_raiz/figura/$nome.webp';
String closeDoMovimento(String nome) => '$_raiz/close/$nome.webp';

/// Um clipe pronto para aparecer na tela.
class VideoAberto {
  VideoAberto(this._canal, this.id, this.proporcao);
  final MethodChannel _canal;
  final int id;
  final double proporcao;

  /// Onde o clipe está, de 0 a 1.
  final posicao = ValueNotifier<double>(0);

  /// Chegou ao fim do trecho; depois ele repete sozinho.
  VoidCallback? aoPassar;

  Future<void> _chamar(String m, [Map<String, Object> mais = const {}]) async {
    try {
      await _canal.invokeMethod<void>(m, {'id': id, ...mais});
    } on PlatformException {/* o vídeo já fechou */}
  }

  Future<void> tocar({double de = 0, double ate = 1, double ritmo = 1}) => _chamar('tocarVideo', {'de': de, 'ate': ate, 'ritmo': ritmo});
  Future<void> pausar() => _chamar('pausarVideo');
  Future<void> continuar() => _chamar('continuarVideo');
}

/// Voz, música e vídeos das aulas, tocados pelo próprio Android de dentro do
/// app. Se algo falhar, o treino segue em silêncio, com o texto e a figura.
class MidiaTreino {
  static const _canal = MethodChannel('com.nossabolso/midia');
  static bool get _tem => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  Map<String, String>? _falas;
  int _vez = 0;
  Completer<bool>? _fala;
  final _videos = <int, VideoAberto>{};

  MidiaTreino() {
    if (_tem) _canal.setMethodCallHandler(_aviso);
  }

  Future<void> _aviso(MethodCall c) async {
    final m = (c.arguments as Map).cast<String, Object?>();
    if (c.method == 'vozFim') {
      if (m['id'] == _vez) _terminar(m['ok'] == true);
      return;
    }
    final v = _videos[m['id']];
    if (c.method == 'videoPos') v?.posicao.value = (m['pos'] as num).toDouble();
    if (c.method == 'videoVolta') v?.aoPassar?.call();
  }

  void _terminar(bool ok) {
    final f = _fala;
    _fala = null;
    if (f != null && !f.isCompleted) f.complete(ok);
  }

  Future<void> _mandar(String m, [Object? dados]) async {
    if (!_tem) return;
    try {
      await _canal.invokeMethod<void>(m, dados);
    } catch (e) {
      debugPrint('[Treino] $m: $e');
    }
  }

  /// Termina quando a fala acaba. false = não deu para falar ou foi calada.
  Future<bool> dizer(List<String> frases, {double ritmo = .98}) async {
    _terminar(false);
    if (!_tem || frases.isEmpty) return false;
    final id = ++_vez, espera = _fala = Completer<bool>();
    try {
      _falas ??= (jsonDecode(await rootBundle.loadString('$_raiz/falas.json')) as Map).cast<String, String>();
      if (id != _vez) return false;
      final gravadas = [for (final f in frases) if (_falas![f] case final String a) '$_raiz/fala/$a'];
      gravadas.length == frases.length
          ? await _canal.invokeMethod<void>('dizer', {'id': id, 'arquivos': gravadas})
          : await _canal.invokeMethod<void>('falar', {'id': id, 'texto': frases.join('. '), 'ritmo': ritmo});
    } catch (e) {
      debugPrint('[Treino] voz: $e');
      if (id == _vez) _terminar(false);
    }
    return espera.future;
  }

  Future<void> calar() {
    _vez++;
    _terminar(false);
    return _mandar('calar');
  }

  Future<void> segurar(bool pausa) => _mandar('segurar', pausa);

  /// 'yoga', 'calistenia' ou null para parar.
  Future<void> musica(String? qual) => _mandar('musica', qual == null ? null : '$_raiz/som/$qual.ogg');
  Future<void> telaAcesa(bool sim) => _mandar('telaAcesa', sim);
  Future<void> parar() {
    _vez++;
    _terminar(false);
    return _mandar('parar');
  }

  /// null quando não deu para abrir: fica a figura.
  Future<VideoAberto?> abrirVideo(String nome) async {
    if (!_tem) return null;
    try {
      final m = (await _canal.invokeMapMethod<String, Object?>('abrirVideo', '$_raiz/video/$nome.mp4'))!;
      final v = VideoAberto(_canal, (m['id'] as num).toInt(), (m['largura'] as num) / (m['altura'] as num));
      return _videos[v.id] = v;
    } catch (e) {
      debugPrint('[Treino] vídeo $nome: $e');
      return null;
    }
  }

  void fecharVideo(VideoAberto? v) {
    if (v == null) return;
    v.aoPassar = null;
    _videos.remove(v.id);
    _mandar('fecharVideo', {'id': v.id});
  }
}

final midiaTreinoProvider = Provider<MidiaTreino>((_) => MidiaTreino());
