import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/extra_provider.dart';
import '../../core/services/paginas_celular.dart';
import '../../core/providers/casa_provider.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/jejum_provider.dart';
import '../../core/providers/saude_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/aparelho_cuidar.dart';
import '../../core/services/cuidar_api_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';

/// Saúde é só da pessoa; aqui ela pode apagar tudo.
class PrivacidadeSaude extends ConsumerWidget {
  const PrivacidadeSaude({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Sua saúde é só sua', style: NBText.rotulo),
          const SizedBox(height: 4),
          Text('Refeições, jejum, exames, respostas e treinos não aparecem para ninguém da família. Finanças são sempre da família.', style: NBText.legenda),
          TextButton(
            onPressed: () => _apagar(context, ref),
            child: const Text('Apagar meus dados de saúde', style: TextStyle(color: NBColors.estouro)),
          ),
        ]),
      );

  Future<void> _apagar(BuildContext context, WidgetRef ref) async {
    final sim = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apagar seus dados de saúde?'),
        content: const Text('Somem suas respostas, refeições, água, jejuns, exames, peso e treinos. As receitas da família e as finanças ficam. Não dá para desfazer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Voltar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apagar tudo', style: TextStyle(color: NBColors.estouro))),
        ],
      ),
    );
    if (sim != true) return;
    final eu = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['id'] as String? ?? '';
    try {
      await ref.read(cuidarApiProvider).apagarMeusDados();
    } catch (e) {
      return avisar('Não consegui apagar tudo agora. Tente de novo. ${mensagemErro(e)}', erro: true);
    }
    // Some também a cópia deste celular, com o que ainda ia ser enviado.
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith('cuidar_') && k.endsWith(eu)).toList()) {
      await p.remove(k);
    }
    await ref.read(aparelhoProvider).apagarFotos();
    await ref.read(paginasCelularProvider).apagar(eu);
    lembrarPausas(const [], '');
    for (final x in <ProviderOrFamily>[cuidarProvider, examesProvider, casaProvider, jejumLinhasProvider, historicoPesoProvider, extraProvider]) {
      ref.invalidate(x);
    }
    avisar('Pronto. Seus dados de saúde foram apagados.');
  }
}
