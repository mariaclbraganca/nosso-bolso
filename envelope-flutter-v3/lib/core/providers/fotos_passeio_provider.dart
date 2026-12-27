import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/drive_fotos.dart';
import 'usuarios_provider.dart';

typedef FotoPasseio = ({String caminho, bool noDrive});
typedef EstadoFotos = ({List<FotoPasseio> fotos, bool drive, String pasta});

final driveProvider = Provider<DriveFotos>((_) => DriveFotos());

/// Onde as fotos ficam no celular; os testes trocam por uma pasta deles.
final pastaDasFotosProvider = Provider<Future<Directory> Function()>((_) => getApplicationDocumentsDirectory);

/// As fotos dos passeios: sempre neste celular e, se a pessoa ligar, também no
/// Google Drive dela. O que não foi fica na fila.
class FotosPasseio extends AsyncNotifier<EstadoFotos> {
  Future<String?>? _mandando;
  String get _eu => ref.read(perfilUsuarioLogadoProvider).valueOrNull?['id'] as String? ?? 'eu';
  Future<Directory> _pasta() async => Directory('${(await ref.read(pastaDasFotosProvider)()).path}/passeios/$_eu').create(recursive: true);
  static String _nome(String caminho) => caminho.split(RegExp(r'[\\/]')).last;

  @override
  Future<EstadoFotos> build() async {
    ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id']));
    // O que foi apagado e não voltou some de vez na próxima abertura.
    await for (final f in (await _pasta()).list()) {
      if (f.path.endsWith('.fora')) await f.delete();
    }
    return _ler();
  }

  Future<EstadoFotos> _ler() async {
    final p = await SharedPreferences.getInstance(), foram = p.getStringList('drive_foram_$_eu') ?? const [];
    final l = [await for (final f in (await _pasta()).list()) if (f.path.endsWith('.jpg')) f.path]..sort((a, b) => b.compareTo(a));
    return (fotos: [for (final c in l) (caminho: c, noDrive: foram.contains(_nome(c)))], drive: p.getBool('drive_ligado_$_eu') ?? false, pasta: p.getString('drive_pasta_$_eu') ?? '');
  }

  Future<String> guardar(Uint8List foto) async {
    final h = DateTime.now(), d = [h.year, h.month, h.day, h.hour, h.minute, h.second].map((x) => x.toString().padLeft(2, '0')).join('-');
    final f = await File('${(await _pasta()).path}/passeio-$d-${h.millisecond.toString().padLeft(3, '0')}.jpg').writeAsBytes(foto, flush: true);
    state = AsyncData(await _ler());
    return f.path;
  }

  /// null = tudo certo; senão, o que dizer à pessoa.
  Future<String?> ligar(bool sim) async {
    final p = await SharedPreferences.getInstance();
    if (sim) {
      try {
        final d = ref.read(driveProvider), k = await d.chave(perguntar: true);
        await p.setString('drive_pasta_$_eu', await d.acharPasta(k));
      } on ErroDrive catch (e) {
        return e.texto;
      }
    }
    await p.setBool('drive_ligado_$_eu', sim);
    state = AsyncData(await _ler());
    return sim ? mandarPendentes() : null;
  }

  Future<String?> mandarPendentes() => _mandando ??= _mandar().whenComplete(() => _mandando = null);

  Future<String?> _mandar() async {
    final e = await _ler(), faltam = [for (final f in e.fotos) if (!f.noDrive) f.caminho];
    if (!e.drive || faltam.isEmpty) return null;
    final p = await SharedPreferences.getInstance(), dono = _eu;
    try {
      final d = ref.read(driveProvider), k = await d.chave(), pasta = await d.acharPasta(k);
      await p.setString('drive_pasta_$dono', pasta);
      for (final c in faltam) {
        await d.mandar(k, pasta, _nome(c), await File(c).readAsBytes());
        await p.setStringList('drive_foram_$dono', [...?p.getStringList('drive_foram_$dono'), _nome(c)]);
      }
      return null;
    } on ErroDrive catch (e) {
      return e.texto;
    } finally {
      state = AsyncData(await _ler());
    }
  }

  /// Sai da lista na hora; devolve como desfazer. O arquivo só some depois.
  Future<Future<void> Function()> apagar(String caminho) async {
    final f = await File(caminho).rename('$caminho.fora');
    state = AsyncData(await _ler());
    Future.delayed(const Duration(seconds: 20), () async => await f.exists() ? f.delete() : null);
    return () async {
      if (await f.exists()) await f.rename(caminho);
      state = AsyncData(await _ler());
    };
  }
}

final fotosPasseioProvider = AsyncNotifierProvider<FotosPasseio, EstadoFotos>(FotosPasseio.new);
