import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Páginas liberadas pelo servidor, guardadas no celular para abrir sem internet.
/// Cada pessoa tem a própria pasta: outra conta no mesmo celular não vê nada.
class PaginasCelular {
  const PaginasCelular();

  Future<Directory> _pasta(String dono) async => Directory('${(await getApplicationSupportDirectory()).path}/paginas/$dono').create(recursive: true);

  Future<String> pasta(String dono) async => (await _pasta(dono)).path;

  Future<Map<String, dynamic>> guardada(String dono) async {
    try {
      return (jsonDecode(await File('${await pasta(dono)}/pagina.json').readAsString()) as Map).cast<String, dynamic>();
    } catch (_) {
      return {};
    }
  }

  Future<void> guardar(String dono, Map<String, dynamic> c) async {
    final p = await pasta(dono);
    await _gravar('$p/pagina.html', utf8.encode('${c['pagina'] ?? ''}'));
    await _gravar('$p/pagina.json', utf8.encode(jsonEncode({...c}..remove('pagina'))));
  }

  Future<List<String>> faltam(String dono, List<String> nomes) async {
    final p = await pasta(dono);
    return [for (final n in nomes) if (!await File('$p/$n').exists()) n];
  }

  Future<void> guardarArquivo(String dono, String nome, List<int> dados) async => _gravar('${await pasta(dono)}/$nome', dados);

  Future<void> apagar(String dono) async {
    try {
      await (await _pasta(dono)).delete(recursive: true);
    } catch (_) {/* nada guardado */}
  }

  /// Só vale com o nome certo depois de inteiro: parar no meio não estraga.
  Future<void> _gravar(String caminho, List<int> dados) async => (await File('$caminho.parte').writeAsBytes(dados, flush: true)).rename(caminho);
}

final paginasCelularProvider = Provider<PaginasCelular>((_) => const PaginasCelular());
