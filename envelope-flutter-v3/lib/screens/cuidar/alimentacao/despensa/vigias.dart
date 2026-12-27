import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/vigia_guia_provider.dart' show guiaAvisaProvider;
import '../../../../core/cuidar/cardapio.dart';
import '../../../../core/cuidar/despensa/aviso_comer.dart';
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../core/providers/cupom_provider.dart';
import '../../../../core/services/avisos_comida_service.dart';
import '../../../../core/services/voz_raposa.dart';
import '../../../sheets/comum.dart' show avisar;
import '../navegacao.dart';

/// Cuida do que termina sozinho enquanto a pessoa está em outra tela da
/// Alimentação: o tempo do fogão e a leitura do cupom.
class VigiasDaCozinha extends ConsumerStatefulWidget {
  const VigiasDaCozinha({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<VigiasDaCozinha> createState() => _VigiasDaCozinhaState();
}

class _VigiasDaCozinhaState extends ConsumerState<VigiasDaCozinha> {
  Timer? _t;
  DateTime? _ate;

  void _vigiar(DateTime? ate) {
    if (ate == _ate) return;
    _ate = ate;
    _t?.cancel();
    if (ate == null) return;
    final falta = ate.difference(DateTime.now());
    _t = Timer(falta.isNegative ? Duration.zero : falta, () {
      if (!mounted) return;
      final texto = 'Acabou o tempo do passo ${ref.read(cozinhaProvider).tempoPasso + 1}.';
      ref.read(cozinhaProvider.notifier).tempoAcabou();
      avisar('$texto Olhe a comida.');
      if (!falta.isNegative && ref.read(minhaComidaProvider)?.ajuda('voz') == true) ref.read(vozRaposaProvider).dizer('$texto Olhe a comida.');
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _vigiar(ref.watch(cozinhaProvider.select((c) => c.tempoAte)));
    ref.listen(cupomProvider.select((c) => c.estado), (antes, agora) {
      if (antes != EstadoCupom.lendo || ref.read(telaComidaProvider) == TelaComida.cupomLendo) return;
      if (agora == EstadoCupom.pronto) avisar('Cupom lido. Falta você conferir, na Despensa.');
      if (agora == EstadoCupom.caiu) avisar('Não consegui ler o cupom. A foto está guardada na Despensa.');
    });
    return widget.child;
  }
}

/// Mantém marcado o aviso da hora de comer, para quem deixou ligado e já usa a
/// despensa. Em jejum, não chama para comer.
final avisoDeComerProvider = Provider<void>((ref) {
  final m = ref.watch(minhaComidaProvider);
  if (m == null) return;
  if (!m.eu.feita || !m.ajuda('aviso') || m.emJejum || m.casa.lista.isEmpty || ref.watch(guiaAvisaProvider)) {
    AvisosComidaService.refeicoes(const []);
    return;
  }
  final h = int.parse(m.horaDoAviso.split(':')[0]), r = escolher(m.momento, tipoDaHora(h)).firstOrNull;
  AvisosComidaService.refeicoes(avisosDeComer(m.agora, m.horaDoAviso, r, temTudo: r != null && m.momento.temTudo(r)));
});
