import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/avisos_viver_service.dart';
import '../services/mascote_aviso.dart';
import '../services/cuidar_api_service.dart';
import '../services/paginas_celular.dart';
import 'usuarios_provider.dart';

/// Página que o servidor liberou para esta conta. Quase sempre não há nenhuma.
class PaginaExtra {
  const PaginaExtra(this.dono, this._c);
  final String dono;
  final Map<String, dynamic> _c;
  String get titulo => '${_c['titulo'] ?? ''}';
  String get sub => '${_c['sub'] ?? ''}';
  List<String> get arquivos => [for (final a in (_c['arquivos'] as List?) ?? const []) if (RegExp(r'^[a-z0-9_-]{1,40}\.(mp4|ogg|webp)$').hasMatch('$a')) '$a'];
}

final extraProvider = FutureProvider<PaginaExtra?>((ref) async {
  final dono = ref.watch(perfilUsuarioLogadoProvider.select((p) => p.valueOrNull?['id'] as String?)) ?? '';
  if (dono.isEmpty || kIsWeb) return null; // depende do celular
  final celular = ref.watch(paginasCelularProvider);
  Map<String, dynamic> c;
  try {
    c = await ref.watch(cuidarApiProvider).extra();
    if (c['pagina'] != null) await celular.guardar(dono, c);
  } catch (e) {
    debugPrint('[Extra] $e');
    c = await celular.guardada(dono);
  }
  return '${c['titulo'] ?? ''}'.isEmpty ? null : PaginaExtra(dono, c);
});

/// Baixa só o que falta, quatro por vez, dizendo quantos já chegaram.
Future<void> prepararPagina(CuidarApi api, PaginasCelular celular, PaginaExtra p, void Function(int prontos, int total) andou) async {
  final falta = await celular.faltam(p.dono, p.arquivos), total = p.arquivos.length;
  var prontos = total - falta.length;
  andou(prontos, total);
  Future<void> baixar() async {
    while (falta.isNotEmpty) {
      final nome = falta.removeLast();
      await celular.guardarArquivo(p.dono, nome, await api.arquivoExtra(nome));
      andou(++prontos, total);
    }
  }

  await Future.wait([for (var i = 0; i < 4; i++) baixar()], eagerError: true);
}

/// Até três lembretes por dia. [titulo] vem do banco e é tudo o que aparece.
void lembrarPausas(Iterable<int> horas, String titulo) {
  const numeros = [AvisosViver.pausa, 7727, 7728];
  final l = horas.where((h) => h >= 0 && h < 24).take(3).toList(), agora = DateTime.now();
  for (final (i, n) in numeros.indexed) {
    if (i >= l.length) {
      AvisosViver.desmarcar(n);
      continue;
    }
    final hoje = DateTime(agora.year, agora.month, agora.day, l[i]);
    AvisosViver.marcar(n, Mascote.ultrax, hoje.isAfter(agora) ? hoje : hoje.add(const Duration(days: 1)), 'Está na hora', titulo, abre: 'exercicios', todoDia: true, discreto: true);
  }
}
