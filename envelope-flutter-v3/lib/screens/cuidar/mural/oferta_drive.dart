import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/fotos_passeio_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/tela_simples.dart';

/// Depois da primeira foto, pergunta uma vez se ela vai também para o Drive.
class OfertaDrive extends ConsumerStatefulWidget {
  const OfertaDrive({super.key});

  @override
  ConsumerState<OfertaDrive> createState() => _OfertaDriveState();
}

class _OfertaDriveState extends ConsumerState<OfertaDrive> {
  var _indo = false;

  Future<void> _ligar() async {
    setState(() => _indo = true);
    final erro = await ref.read(fotosPasseioProvider.notifier).ligar(true);
    if (mounted) setState(() => _indo = false);
    avisar(erro ?? 'Ligado. As fotos estão no Google Drive.', erro: erro != null);
  }

  @override
  Widget build(BuildContext context) {
    final ofertar = ref.watch(fotosPasseioProvider.select((e) => e.valueOrNull?.ofertar ?? false));
    if (!ofertar && !_indo) return const SizedBox.shrink();
    return CartaoCuidar(titulo: 'Guardar também no seu Google Drive?', cor: NBColors.verdeClaro, filhos: [
      Text('Assim você não perde as fotos se trocar de celular. Ninguém da casa abre a sua pasta.', style: NBText.corpo),
      if (_indo)
        const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
      else ...[
        BotaoLargo('Sim, guardar no Google Drive', onTap: _ligar),
        BotaoLargo('Agora não', onTap: () async {
          await ref.read(fotosPasseioProvider.notifier).agoraNao();
          avisar('Tudo bem. Dá para ligar depois em Exercícios, Fotos dos passeios.');
        }),
      ],
    ]);
  }
}
