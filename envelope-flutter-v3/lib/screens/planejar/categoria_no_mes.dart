import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/origem_orcamento.dart';
import '../../core/providers/plano_mensal_provider.dart' show mesDeHoje;
import '../../core/services/api_service.dart';
import 'salvar_orcado.dart';

/// Inclui a categoria (nova ou existente) no mês em andamento. O servidor cria
/// e divide o orçado de uma vez: ou grava tudo, ou não muda nada.
Future<void> incluirNoMesDeHoje(
  ProviderContainer c, {
  String? envelopeId,
  required String nome,
  String emoji = '📦',
  required double valor,
  required bool todosOsMeses,
  required EfeitoCategoriaNova efeito,
}) async {
  final mes = mesDeHoje();
  try {
    await ApiService.post('/orcamento/$mes/categoria', {
      if (envelopeId != null) 'envelope_id': envelopeId,
      'nome': nome,
      'emoji': emoji,
      'valor': valor,
      'coberto': efeito.coberto,
      if (efeito.fonte?.id != null) 'de': efeito.fonte!.id,
      'todos_os_meses': todosOsMeses,
    });
  } finally {
    recarregarOrcado(c, mes);
  }
}
