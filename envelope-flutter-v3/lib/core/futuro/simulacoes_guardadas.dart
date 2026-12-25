/// Leitura das simulações guardadas no celular.
library;

import 'dart:convert';
import 'simulacao.dart';

/// Lê as simulações guardadas; o que estiver estragado é ignorado, não derruba.
List<Simulacao> lerSimulacoes(String? texto) {
  if (texto == null) return [];
  try {
    final r = <Simulacao>[];
    for (final m in jsonDecode(texto) as List) {
      try {
        r.add(Simulacao.deMapa((m as Map).cast<String, dynamic>()));
      } catch (_) {/* uma ruim não apaga as outras */}
    }
    return r;
  } catch (_) {
    return [];
  }
}

/// Simulações da versão antiga (renda e gastos por mês): os gastos viram
/// custos mensais, para nada do que a pessoa montou se perder.
List<Simulacao> migrarSimulacoesAntigas(String? texto, String quando) {
  if (texto == null) return [];
  try {
    return [
      for (final m in jsonDecode(texto) as List)
        Simulacao(
          id: novoId(),
          tipo: 'outro',
          nome: (m as Map)['nome'] as String? ?? 'Simulação',
          quando: quando,
          custos: [
            for (final i in (m['itens'] as List? ?? const []))
              CustoSimulado(id: novoId(), emoji: '🔁', nome: (i as Map)['nome'] as String? ?? 'Gasto', por: PorCusto.mes, valor: lerNumero(i['valor'])),
          ],
        ),
    ];
  } catch (_) {
    return [];
  }
}
