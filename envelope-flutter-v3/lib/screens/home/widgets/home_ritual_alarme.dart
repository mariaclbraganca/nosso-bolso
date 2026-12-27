import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/alarme_fechamento.dart';
import '../../../core/services/notification_service.dart';
import '../../../ui/theme/nb_theme.dart';

const _kPermissaoPedida = 'alarme_fechamento_permissao';

/// Se o app foi aberto pelo alarme, vai direto às compras a confirmar (o tap
/// com o app fechado não passa pelo onDidReceiveNotificationResponse).
/// Senão, na primeira abertura explica o alarme das 23h30 e pede as
/// permissões (notificações, alarme exato, tela cheia) que ele precisa.
Future<void> prepararAlarmeFechamento(BuildContext context) async {
  if (kIsWeb) return; // alarme e notificações só existem no celular
  try {
    await _preparar(context);
  } catch (e) {
    debugPrint('[Alarme] preparo ignorado: $e'); // plugin ausente (testes, web)
  }
}

Future<void> _preparar(BuildContext context) async {
  if (await NotificationService.lancadoPeloAlarme()) {
    NotificationService.abrirFechamentoDia();
    return;
  }
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_kPermissaoPedida) == true || !context.mounted) return;
  final ativar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: NBColors.cartao,
      title: Text('Lembrete das 23h30', style: NBText.secao),
      content: Text(
        'Todo dia às 23h30 o celular toca e abre as compras do dia que ainda estão sem categoria. '
        'Leva 30 segundos.\n\n'
        'Na próxima tela, permita notificações, alarmes e tela cheia.',
        style: NBText.corpo,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Agora não')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ativar')),
      ],
    ),
  );
  // Grava a resposta antes de pedir permissões: se o pedido falhar (web,
  // permissão negada), o aviso não volta a cada abertura. Dá para ativar
  // depois em Ajustes.
  await prefs.setBool(_kPermissaoPedida, true);
  if (ativar != true) return;
  await NotificationService.pedirPermissoesAlarme();
  await AlarmeFechamento.agendar();
}
