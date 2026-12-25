import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../futuro/simulacao.dart';
import '../futuro/simulacoes_guardadas.dart';
import '../plano/fatura_cartao.dart' show somarMeses;
import 'plano_mensal_provider.dart' show mesDeHoje;

/// Simulações guardadas no celular. As da versão antiga são trazidas uma vez,
/// e o que estava gravado lá continua como estava.
class SimulacoesNotifier extends AsyncNotifier<List<Simulacao>> {
  static const chave = 'simulacoes_v2';
  static const chaveAntiga = 'simulacoes_gastos_v1';

  @override
  Future<List<Simulacao>> build() async {
    final p = await SharedPreferences.getInstance();
    if (p.containsKey(chave)) return lerSimulacoes(p.getString(chave));
    final antigas = migrarSimulacoesAntigas(p.getString(chaveAntiga), somarMeses(mesDeHoje(), 1));
    if (antigas.isNotEmpty) await _gravar(antigas);
    return antigas;
  }

  Future<void> _gravar(List<Simulacao> l) async =>
      (await SharedPreferences.getInstance()).setString(chave, jsonEncode([for (final s in l) s.paraMapa()]));

  Future<void> _trocar(List<Simulacao> l) {
    state = AsyncData(l);
    return _gravar(l);
  }

  /// Inclui ou atualiza (inclusive para desfazer uma exclusão, no lugar certo).
  Future<void> salvar(Simulacao s, {int? posicao}) async {
    final l = [...await future];
    final i = l.indexWhere((x) => x.id == s.id);
    if (i >= 0) {
      l[i] = s;
    } else {
      l.insert((posicao ?? l.length).clamp(0, l.length), s);
    }
    await _trocar(l);
  }

  /// Devolve a posição em que estava, para o Desfazer.
  Future<int> excluir(String id) async {
    final l = [...await future];
    final i = l.indexWhere((x) => x.id == id);
    if (i >= 0) l.removeAt(i);
    await _trocar(l);
    return i;
  }
}

final simulacoesProvider = AsyncNotifierProvider<SimulacoesNotifier, List<Simulacao>>(SimulacoesNotifier.new);
