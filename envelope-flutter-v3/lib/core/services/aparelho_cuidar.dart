import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'caminho_service.dart';
import 'escolher_pdf.dart';

/// O que o módulo Cuidar pede ao celular: câmera, voz e arquivos.
class AparelhoCuidar {
  const AparelhoCuidar();
  static const _canal = MethodChannel('com.nossabolso/cuidar');

  /// Foto já reduzida; null se a pessoa desistiu.
  Future<XFile?> fotografar({bool galeria = false, double largura = 1280}) =>
      ImagePicker().pickImage(source: galeria ? ImageSource.gallery : ImageSource.camera, maxWidth: largura, imageQuality: 80);

  /// Abre o reconhecimento de voz do próprio Android; null se desistiu.
  Future<String?> ouvir(String convite) => _canal.invokeMethod<String>('ouvir', {'convite': convite});

  /// Escolhe um PDF e devolve o conteúdo; null se desistiu.
  Future<Uint8List?> abrirPdf() => kIsWeb ? escolherPdfNoNavegador() : _canal.invokeMethod<Uint8List>('abrirPdf');

  /// Cópia de pé, menor e sem o lugar escondido que o celular grava na foto.
  Future<Uint8List?> limparFoto(String caminho, {int lado = 1280}) => _canal.invokeMethod<Uint8List>('limparFoto', {'caminho': caminho, 'lado': lado});

  Future<Uint8List> ler(String caminho) => kIsWeb ? XFile(caminho).readAsBytes() : File(caminho).readAsBytes();

  /// Tira a foto da pasta temporária; só para quem escolheu guardar.
  Future<String> guardarFoto(String caminho) async {
    final pasta = await Directory('${(await getApplicationDocumentsDirectory()).path}/pratos').create(recursive: true);
    return (await File(caminho).copy('${pasta.path}/${DateTime.now().microsecondsSinceEpoch}.jpg')).path;
  }

  /// Fotos da evolução: só neste celular, atrás do desbloqueio dele.
  Future<Directory> _evolucao() async => Directory('${(await getApplicationDocumentsDirectory()).path}/evolucao').create(recursive: true);
  Future<void> guardarEvolucao(String caminho, int semana) async {
    await File(caminho).copy('${(await _evolucao()).path}/${DateTime.now().microsecondsSinceEpoch}-$semana.jpg');
    await apagar(caminho);
  }

  /// Da mais antiga para a mais nova.
  Future<List<String>> fotosEvolucao() async => [await for (final f in (await _evolucao()).list()) f.path]..sort();

  /// Pede a senha ou a digital do celular.
  Future<bool> desbloquear() async => await _canal.invokeMethod<bool>('desbloquear') ?? false;

  Future<void> apagar(String? caminho) async {
    if (caminho == null) return;
    try {
      await File(caminho).delete();
    } catch (_) {/* já não estava lá */}
  }

  /// Todas as fotos guardadas pelo módulo neste celular.
  Future<void> apagarFotos({List<String> pastas = const ['pratos', 'evolucao', 'passeios']}) async {
    try {
      final base = (await getApplicationDocumentsDirectory()).path;
      for (final pasta in pastas) {
        final d = Directory('$base/$pasta');
        if (await d.exists()) await d.delete(recursive: true);
      }
      if (pastas.contains('pratos')) await const CaminhoCelular().apagar();
    } catch (_) {/* nada guardado */}
  }
}

final aparelhoProvider = Provider<AparelhoCuidar>((_) => const AparelhoCuidar());

String tipoDaFoto(String caminho) {
  final c = caminho.toLowerCase();
  return c.endsWith('.png') ? 'image/png' : c.endsWith('.webp') ? 'image/webp' : 'image/jpeg';
}
