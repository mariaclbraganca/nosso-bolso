import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Marca o caminho do passeio com o próprio Android (PasseioServico.kt).
/// Os pontos ficam em um arquivo deste celular e nunca vão para a internet.
class CaminhoCelular {
  const CaminhoCelular();
  static const _canal = MethodChannel('com.nossabolso/passeio');

  Future<T?> _chamar<T>(String m, [Map<String, dynamic>? a]) async {
    try {
      return await _canal.invokeMethod<T>(m, a);
    } catch (_) {
      return null; // celular sem localização: o passeio segue só pelo tempo
    }
  }

  /// "sim", "nao" (sem permissão) ou "desligado".
  Future<String> pedir() async => await _chamar<String>('pedir') ?? 'nao';
  Future<bool> marcar({bool novo = false}) async => await _chamar<bool>('marcar', {'novo': novo}) ?? false;
  Future<void> parar() => _chamar<bool>('parar');
  Future<String> ler() async => await _chamar<String>('ler') ?? '';
  Future<void> apagar() => _chamar<bool>('apagar');
}

final caminhoCelularProvider = Provider<CaminhoCelular>((_) => const CaminhoCelular());

/// O último caminho marcado neste celular.
final caminhoTextoProvider = FutureProvider.autoDispose<String>((ref) => ref.watch(caminhoCelularProvider).ler());
