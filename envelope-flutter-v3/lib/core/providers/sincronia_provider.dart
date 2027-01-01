import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeChannel;
import '../constants.dart';
import '../services/sino_familia.dart';
import 'afazeres_provider.dart' show sinalAfazeresProvider;
import 'cartoes_provider.dart';
import 'compras_provider.dart';
import 'contas_bancarias_provider.dart';
import 'contas_provider.dart';
import 'envelopes_provider.dart';
import 'fixos_provider.dart';
import 'futuro_provider.dart';
import 'metas_provider.dart';
import 'orcamento_mes_provider.dart';
import 'plano_mensal_provider.dart';
import 'plano_provider.dart';
import 'recados_provider.dart';
import 'transacoes_provider.dart';
import 'usuarios_provider.dart';

/// Dados que vêm do servidor e não têm Realtime: alguém gravou, relê.
/// Só o que está em uso é buscado; as telas mantêm o valor até o novo chegar.
void relerDados(void Function(ProviderOrFamily) invalidar) => [
      entradasMesProvider,
      compromissosCartaoProvider,
      itensOrcamentoProvider,
      estadoPlanoProvider,
      contasMesProvider,
      resumoContasProvider,
      contasAbertasProvider,
      comprasPendentesProvider,
      cartoesProvider,
      metasProvider,
      recadosProvider,
      muralProvider,
      sinalAfazeresProvider,
    ].forEach(invalidar);

/// De volta ao app: além de reler, reabre os dados ao vivo, que podem ter
/// ficado parados com o celular em repouso.
void relerTudo(void Function(ProviderOrFamily) invalidar) {
  relerDados(invalidar);
  <ProviderOrFamily>[envelopesProvider, transacoesStreamProvider, fixosStreamProvider, saldoGeralProvider, contasBancariasProvider].forEach(invalidar);
}

const _pausa = Duration(milliseconds: 700); // junta gravações seguidas num toque só
const _ausenciaMinima = Duration(seconds: 20);

/// Mantém os aparelhos da família iguais: avisa quando este grava, relê quando
/// outro grava e quando o app volta para a frente. Sem rede, nada quebra.
final sincroniaFamiliaProvider = Provider<void>((ref) {
  final fam = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String?;
  if (fam == null) return;

  Timer? enviar, reler;
  RealtimeChannel? canal;
  DateTime? saiu;
  void agendarLeitura() {
    reler?.cancel();
    reler = Timer(_pausa, () => relerDados(ref.invalidate));
  }

  try {
    canal = supabase.channel('familia:$fam').onBroadcast(event: 'mudou', callback: (_) => agendarLeitura())..subscribe();
  } catch (_) {/* sem Realtime: vale a volta ao app e o puxar para atualizar */}

  SinoFamilia.aoGravar = () {
    enviar?.cancel();
    enviar = Timer(_pausa, () {
      // Editar a compra muda as parcelas no servidor: aqui também relê.
      ref.invalidate(compromissosCartaoProvider);
      canal?.sendBroadcastMessage(event: 'mudou', payload: <String, dynamic>{}).ignore();
    });
  };

  SinoFamilia.aoCapturar = agendarLeitura; // compra do Nubank aparece sem sair da tela

  final ciclo = AppLifecycleListener(
    onHide: () => saiu = DateTime.now(),
    onShow: () {
      final desde = saiu;
      saiu = null;
      if (desde != null && DateTime.now().difference(desde) >= _ausenciaMinima) relerTudo(ref.invalidate);
    },
  );

  ref.onDispose(() {
    SinoFamilia.aoGravar = null;
    SinoFamilia.aoCapturar = null;
    enviar?.cancel();
    reler?.cancel();
    ciclo.dispose();
    final c = canal;
    if (c != null) supabase.removeChannel(c).ignore();
  });
});
