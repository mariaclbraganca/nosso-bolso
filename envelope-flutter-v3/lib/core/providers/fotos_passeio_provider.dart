import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/drive_fotos.dart';
import 'usuarios_provider.dart';

typedef FotoPasseio = ({String caminho, bool noDrive});
typedef EstadoFotos = ({List<FotoPasseio> fotos, bool drive, String pasta, bool ofertar});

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
    if (kIsWeb) return (fotos: const <FotoPasseio>[], drive: false, pasta: '', ofertar: false);
    // O que foi apagado e não voltou some de vez na próxima abertura.
    await for (final f in (await _pasta()).list()) {
      if (f.path.endsWith('.fora')) await f.delete();
    }
    return _ler();
  }

  Future<EstadoFotos> _ler() async {
    final p = await SharedPreferences.getInstance(), foram = p.getStringList('drive_foram_$_eu') ?? const [];
    final l = [await for (final f in (await _pasta()).list()) if (f.path.endsWith('.jpg')) f.path]..sort((a, b) => b.compareTo(a));
    final drive = p.getBool('drive_ligado_$_eu') ?? false;
    return (fotos: [for (final c in l) (caminho: c, noDrive: foram.contains(_nome(c)))], drive: drive, pasta: p.getString('drive_pasta_$_eu') ?? '',
        ofertar: l.isNotEmpty && !drive && !(p.getBool('drive_respondeu_$_eu') ?? false));
  }

  /// [tipo] é o exercício do dia; vai no nome do arquivo e vira pasta no Drive.
  Future<String> guardar(Uint8List foto, {String tipo = ''}) async {
    await future; // senão a primeira leitura chega depois e esconde esta foto
    final h = DateTime.now(), d = [h.year, h.month, h.day, h.hour, h.minute, h.second].map((x) => x.toString().padLeft(2, '0')).join('-');
    final f = await File('${(await _pasta()).path}/passeio-$d-${h.millisecond.toString().padLeft(3, '0')}${tipo.isEmpty ? '' : '-$tipo'}.jpg').writeAsBytes(foto, flush: true);
    state = AsyncData(await _ler());
    return f.path;
  }

  /// Respondeu à oferta: não pergunto outra vez.
  Future<void> agoraNao() async {
    await (await SharedPreferences.getInstance()).setBool('drive_respondeu_$_eu', true);
    state = AsyncData(await _ler());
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
    await p.setBool('drive_respondeu_$_eu', true);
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
      final achadas = <String, String>{};
      Future<String> lugar(String nome) async {
        final (mes, tipo) = pastasDaFoto(nome);
        final m = achadas[mes] ??= await d.acharPasta(k, nome: mes, dentro: pasta);
        return achadas['$mes/$tipo'] ??= await d.acharPasta(k, nome: tipo, dentro: m);
      }

      for (final c in faltam) {
        await d.mandar(k, await lugar(_nome(c)), _nome(c), await File(c).readAsBytes());
        await p.setStringList('drive_foram_$dono', [...?p.getStringList('drive_foram_$dono'), _nome(c)]);
      }
      try {
        for (final MapEntry(key: id, value: nome) in (await d.soltas(k, pasta)).entries) {
          await d.mudarDePasta(k, id, de: pasta, para: await lugar(nome));
        }
      } on ErroDrive catch (_) {} // arrumar pode esperar a próxima foto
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
