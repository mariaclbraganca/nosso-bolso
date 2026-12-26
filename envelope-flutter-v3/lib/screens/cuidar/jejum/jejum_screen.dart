import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../shell/abas_modulos.dart';
import '../pecas/pecas.dart';
import 'agua_jejum.dart';
import 'avisos_jejum.dart';
import 'cartoes_leitura.dart';
import 'corpo_jejum.dart';
import 'hoje_jejum.dart';
import 'meu_jejum.dart';
import 'navegacao.dart';
import 'pergunta_saude.dart';
import 'planos_jejum.dart';
import 'resumo_jejum.dart';
import 'tela_jejum.dart';

/// O módulo Jejum inteiro: quatro abas e as telas de dentro.
class JejumScreen extends ConsumerWidget {
  const JejumScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(avisosJejumProvider);
    final j = ref.watch(meuJejumProvider), e = ref.watch(encerramentoProvider);
    var t = ref.watch(telaJejumProvider);
    if (t == TelaJejum.resumo && (e == null || j?.ativo == null)) t = TelaJejum.jejum;
    final fechado = j?.fechado == true, dentro = !fechado && t.index > TelaJejum.meu.index;
    void sair() => ref.read(abaAlimentacaoProvider.notifier).state = 0;

    final Widget corpo;
    if (j == null) {
      final erro = ref.watch(jejumLinhasProvider).hasError || ref.watch(cuidarProvider).hasError;
      corpo = Center(child: erro ? const _SemConexao() : const CircularProgressIndicator());
    } else if (fechado) {
      corpo = const JejumFechado();
    } else if (t == TelaJejum.agua) {
      corpo = AguaJejum(j);
    } else {
      corpo = SingleChildScrollView(
        key: PageStorageKey(t),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: switch (t) {
              TelaJejum.hoje => HojeJejum(j),
              TelaJejum.aprender => const AprenderJejum(),
              TelaJejum.meu => AbaMeuJejum(j),
              TelaJejum.corpo => CorpoJejum(j),
              TelaJejum.planos => PlanosJejum(j),
              TelaJejum.resumo => ResumoJejum(j, e!),
              _ => TelaPrincipalJejum(j),
            },
          ),
        ),
      );
    }
    final cheia = t == TelaJejum.agua && j != null && !fechado;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) dentro ? ref.irJejum(TelaJejum.jejum) : sair();
      },
      child: Scaffold(
        backgroundColor: CorCuidar.neutro,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: _fundo(t, j?.ativo != null)),
          child: SizedBox.expand(child: cheia ? corpo : SafeArea(bottom: false, child: corpo)),
        ),
        bottomNavigationBar: fechado || t == TelaJejum.agua || t == TelaJejum.resumo ? null : const BarraJejum(),
      ),
    );
  }

  static LinearGradient _fundo(TelaJejum t, bool emJejum) {
    final cores = switch (t) {
      TelaJejum.jejum => [emJejum ? const Color(0xFFFDEBE2) : const Color(0xFFFFF3D3), const Color(0xFFF4F2F5)],
      TelaJejum.resumo => const [Color(0xFFFDEBE2), Color(0xFFF4F2F5)],
      TelaJejum.meu => const [Color(0xFFFBF3C6), Color(0xFFDDF0E8)],
      _ => const [CorCuidar.neutro, CorCuidar.neutro],
    };
    return LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cores, stops: const [0, .6]);
  }
}

class _SemConexao extends ConsumerWidget {
  const _SemConexao();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Não consegui abrir seu jejum agora. Confira a internet.', textAlign: TextAlign.center, style: NBText.corpo),
          BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () {
            ref.invalidate(jejumLinhasProvider);
            ref.invalidate(cuidarProvider);
          }),
          BotaoLargo('Voltar para Alimentação', onTap: () => ref.read(abaAlimentacaoProvider.notifier).state = 0),
        ]),
      );
}
