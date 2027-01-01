import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/plano_mes.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/api_service.dart';
import '../sheets/comum.dart';
import 'lancar_campos.dart';

/// Só grava cartao_id de cartão cadastrado (o "Nubank" padrão não existe na tabela).
String? cartaoParaGravar(String forma, String? cartaoId) => forma == 'credito' && cartaoId != Cartao.padrao.id ? cartaoId : null;

/// Lança uma compra digitada. A folha completa e a tela de uma pergunta por
/// vez gravam por aqui, para as duas fazerem exatamente a mesma coisa.
Future<void> gravarCompraNova(WidgetRef ref, {required double total, int parcelas = 1, required String forma, required String envelopeId, String descricao = '', String? cartaoId}) async {
  final p = perfilOuErro(ref), n = forma == 'credito' ? parcelas : 1, cartao = cartaoParaGravar(forma, cartaoId);
  final criada = await ApiService.post('/transacoes/', {
    'valor': primeiraParcela(total, n),
    'tipo': 'despesa',
    'envelope_id': envelopeId,
    'usuario_id': p['id'],
    'familia_id': p['familia_id'],
    'descricao': n > 1 ? '${descricao.isEmpty ? 'Compra parcelada' : descricao} · 1/$n' : (descricao.isEmpty ? null : descricao),
    'forma_pagamento': forma,
    if (cartao != null) 'cartao_id': cartao,
    // Parcelada: o servidor grava as parcelas 2..n junto (tudo ou nada).
    if (n > 1) ...{'parcelas': n, 'valor_parcela': valorParcela(total, n), 'mes_fatura_parcela2': mesSegundaParcela(ref, cartaoId)},
    if (n > 1) 'descricao_parcelada': descricao.isEmpty ? 'Compra parcelada' : descricao,
  });
  await gravarCartaoSeFaltou(criada, cartao, p['familia_id']);
  if (n > 1) ref.invalidate(compromissosCartaoProvider);
  ref.invalidate(transacoesStreamProvider);
  ref.invalidate(comprasPendentesProvider); // o servidor tira a pendência desta compra
}
