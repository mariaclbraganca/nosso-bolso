import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/guia_fala.dart';
import 'navegacao.dart';

/// Hoje sem jejum: conta como cuidado, e dá para desfazer.
void descansarHoje(WidgetRef ref, DateTime hoje) {
  final cuidar = ref.read(cuidarProvider.notifier);
  cuidar.guardarDia(hoje, {'descanso': true});
  avisar('Dia de descanso marcado. Descanso também conta.', desfazer: () => cuidar.guardarDia(hoje, {'descanso': false}));
}

/// A raposa diz o que fazer agora, antes de tudo.
class GuiaJejum extends StatelessWidget {
  const GuiaJejum(this.j, this.m, this.fala, {super.key});
  final MeuJejum j;
  final MomentoJejum m;
  final String? fala;

  @override
  Widget build(BuildContext context) => GuiaFala(
        UnicornType.raposa,
        m.emJejum ? falaEmJejum(j, m.chegou) : fala ?? 'Já terminou de comer? Toque em “Começar jejum”. Se ainda vai comer, coma com calma.',
        humor: m.chegou ? UnicornMood.celebrate : m.emJejum ? UnicornMood.love : UnicornMood.wave,
        mais: m.emJejum
            ? 'Pode beber água. Se sentir tontura ou mal-estar, pare e coma. Isso não estraga nada.'
            : 'Jejum é ficar um tempo sem comer, quase todo durante o sono. Eu marco a hora em que você começou e aviso quando terminar.',
      );
}
