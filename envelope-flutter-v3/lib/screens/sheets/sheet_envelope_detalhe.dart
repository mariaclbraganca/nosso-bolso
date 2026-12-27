import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/va_categoria.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import 'comum.dart';
import '../lancar/lancar.dart';
import '../planejar/sheets/sheet_orcado_categoria.dart';
import '../meta_gasto/meta_escolher.dart';
import 'sheet_envelope.dart';
import 'sheet_remanejar.dart';

part 'sheet_envelope_conteudo.dart';
part 'sheet_acao.dart';


/// Lançamentos de um envelope, mais recentes primeiro, sem os da lixeira.
final transacoesDoEnvelopeProvider =
    StreamProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, envelopeId) {
  return supabase
      .from('transacoes')
      .stream(primaryKey: ['id'])
      .eq('envelope_id', envelopeId)
      .order('created_at', ascending: false)
      .map((rows) => rows.where((t) => t['deleted_at'] == null).toList());
});

Future<void> abrirDetalheEnvelope(BuildContext context, String envelopeId) =>
    abrirSheet(context, SheetEnvelopeDetalhe(envelopeId: envelopeId));
