import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/providers/futuro_provider.dart';
import '../../core/providers/plano_mensal_provider.dart' show mesDeHoje, orcadoGravadoProvider;
import '../../core/providers/sincronia_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import 'futuro/meses_tab.dart';
import 'futuro/parcelas_tab.dart';
import 'futuro/simulacoes_tab.dart';

enum _AbaFuturo { meses, parcelas, simulacoes }

/// Futuro: quanto sobra ou falta nos próximos meses, as parcelas e quando
/// terminam, e as simulações "e se".
class FuturoScreen extends ConsumerStatefulWidget {
  const FuturoScreen({super.key, this.embutido = false});

  /// Dentro de Planejar: sem barra de título própria.
  final bool embutido;

  @override
  ConsumerState<FuturoScreen> createState() => _FuturoScreenState();
}

class _FuturoScreenState extends ConsumerState<FuturoScreen> {
  var _aba = _AbaFuturo.meses;

  void _tentar() {
    ref.invalidate(orcadoGravadoProvider(somarMeses(mesDeHoje(), 1)));
    relerTudo(ref.invalidate);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embutido ? null : AppBar(title: const Text('Futuro')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela, vertical: 8),
            child: Segmentado<_AbaFuturo>(
              opcoes: const {_AbaFuturo.meses: 'Próximos meses', _AbaFuturo.parcelas: 'Parcelas', _AbaFuturo.simulacoes: 'Simulações'},
              valor: _aba,
              onChanged: (a) => setState(() => _aba = a),
            ),
          ),
          Expanded(
            child: ref.watch(simuladorProvider).when(
                  skipLoadingOnReload: true,
                  loading: () => const UnicornCarregando(texto: 'Olhando os próximos meses…'),
                  error: (_, __) => UnicornErro(mensagem: 'Não consegui olhar os próximos meses agora.', onTentar: _tentar),
                  data: (sim) => switch (_aba) {
                    _AbaFuturo.meses => MesesTab(base: sim.base),
                    _AbaFuturo.parcelas => ParcelasTab(base: sim.base),
                    _AbaFuturo.simulacoes => SimulacoesTab(sim: sim),
                  },
                ),
          ),
        ]),
      );
}
