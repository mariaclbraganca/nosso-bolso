import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/orcamento_mes_provider.dart';
import '../../core/providers/plano_mensal_provider.dart';
import '../../core/services/api_service.dart';
import '../sheets/comum.dart' show mensagemErro;

/// Grava o orçado só deste mês. Devolve a mensagem de erro ou null.
Future<String?> salvarOrcadoDoMes(ProviderContainer c, String mes, Map<String, double> itens) async {
  try {
    await ApiService.put('/orcamento/$mes', {
      'itens': [for (final e in itens.entries) {'envelope_id': e.key, 'valor_planejado': e.value}],
    });
    return null;
  } catch (e) {
    debugPrint('[Orçamento] $mes ${itens.length} categorias: $e');
    return mensagemErro(e);
  } finally {
    recarregarOrcado(c, mes);
  }
}

void recarregarOrcado(ProviderContainer c, String mes) {
  c.invalidate(itensOrcamentoProvider(mes)); // orçado e estimativas do mês saem dela
  c.invalidate(orcamentoMesProvider(mes));
  c.invalidate(orcadoGravadoProvider(mes));
  c.invalidate(envelopesProvider);
}
