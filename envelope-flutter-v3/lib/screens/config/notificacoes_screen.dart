import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/ifood_notification_service.dart';
import '../../core/services/alarme_fechamento.dart';
import '../../core/services/alarme_reuniao.dart';
import '../../core/services/aviso_pode_gastar.dart';
import '../../core/services/avisos_dinheiro.dart';
import '../../core/services/avisos_refeicao.dart';
import '../../core/services/lembrete_registro.dart';
import '../../core/services/notification_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

part 'notificacoes_secao_lembretes.dart';


/// Permissão do leitor de notificações (Nubank/iFood). O Android só concede
/// pela tela de sistema; ao voltar dela o status é conferido de novo.
final permissaoCapturaProvider = FutureProvider.autoDispose<bool>(
  (ref) => IfoodNotificationService.temPermissao(),
);

/// (notificações, alarmes exatos) — null quando o sistema não informa.
final permissoesSistemaProvider = FutureProvider.autoDispose<(bool?, bool?)>((ref) async => (
      await NotificationService.notificacoesPermitidas(),
      await NotificationService.alarmesExatosPermitidos(),
    ));

Future<void> pedirPermissoesSistema(WidgetRef ref) async {
  await NotificationService.pedirPermissoesAlarme();
  await AlarmeFechamento.agendar();
  ref.invalidate(permissoesSistemaProvider);
}

Future<void> pedirPermissaoCaptura(WidgetRef ref) async {
  await IfoodNotificationService.solicitarPermissao();
  ref.invalidate(permissaoCapturaProvider);
}

class NotificacoesScreen extends ConsumerStatefulWidget {
  const NotificacoesScreen({super.key});

  @override
  ConsumerState<NotificacoesScreen> createState() => _NotificacoesScreenState();
}

class _NotificacoesScreenState extends ConsumerState<NotificacoesScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(permissaoCapturaProvider);
      ref.invalidate(permissoesSistemaProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final captura = ref.watch(permissaoCapturaProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Notificações e captura')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, NBSpacing.s, NBSpacing.margemTela, NBSpacing.x4),
        children: [
          Text('CAPTURA AUTOMÁTICA', style: NBText.eyebrow),
          const SizedBox(height: NBSpacing.s),
          CartaoNB(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LinhaCaptura(
                  nome: 'Nubank',
                  texto: 'Compras no cartão e Pix enviados viram gastos pendentes; Pix recebido vira receita.',
                  ativo: captura,
                ),
                const Divider(indent: 16),
                _LinhaCaptura(
                  nome: 'iFood Benefícios',
                  texto: 'Compras aprovadas viram gastos pendentes para escolher a categoria.',
                  ativo: captura,
                ),
              ],
            ),
          ),
          if (captura == false) ...[
            const SizedBox(height: NBSpacing.m),
            AvisoPermissaoCaptura(onConceder: () => pedirPermissaoCaptura(ref)),
          ],
          ...secoesNotificacoes(context, ref),
        ],
      ),
    );
  }
}

/// Seções extras desta tela (permissões do sistema, lembretes).
List<Widget> secoesNotificacoes(BuildContext context, WidgetRef ref) {
  final (notif, alarme) = ref.watch(permissoesSistemaProvider).valueOrNull ?? (null, null);
  final faltando = notif == false || alarme == false;
  return [
    const SizedBox(height: NBSpacing.xl),
    Text('PERMISSÕES DO SISTEMA', style: NBText.eyebrow),
    const SizedBox(height: NBSpacing.s),
    CartaoNB(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _LinhaCaptura(
            nome: 'Notificações',
            texto: 'Lembretes, contas a vencer e avisos dos unicórnios.',
            ativo: notif,
          ),
          const Divider(indent: 16),
          _LinhaCaptura(
            nome: 'Alarmes no horário exato',
            texto: 'Necessário para o alarme das 23h30 do fechamento do dia.',
            ativo: alarme,
          ),
        ],
      ),
    ),
    if (faltando) ...[
      const SizedBox(height: NBSpacing.m),
      FilledButton(
        onPressed: () => pedirPermissoesSistema(ref),
        child: const Text('Permitir notificações e alarmes'),
      ),
    ],
    const _SecaoLembretes(),
  ];
}

/// Um lembrete que a pessoa pode ligar/desligar. [aplicar] reagenda ou cancela.
class _Lembrete {
  const _Lembrete(this.chave, this.titulo, this.quando, this.aplicar);
  final String chave;
  final String titulo;
  final String quando;
  final Future<void> Function(bool ligado) aplicar;
}

final _grupos = <(String, List<_Lembrete>)>[
  ('LEMBRETES DE SAÚDE', [
    _Lembrete('notif_cafe', 'Café da manhã', 'Às 7h30', (_) => AvisosRefeicao.agendar()),
    _Lembrete('notif_almoco', 'Almoço', 'Às 12h00', (_) => AvisosRefeicao.agendar()),
    _Lembrete('notif_lanche', 'Lanche da tarde', 'Às 15h30', (_) => AvisosRefeicao.agendar()),
    _Lembrete('notif_jantar', 'Jantar', 'Às 19h00', (_) => AvisosRefeicao.agendar()),
    _Lembrete('notif_streak', 'Marcar o que comeu', 'Às 20h se ainda não registrou nada no dia',
        (on) => on ? LembreteRegistro.agendar() : LembreteRegistro.cancelar()),
  ]),
  ('REUNIÃO DA FAMÍLIA', [
    _Lembrete(AlarmeReuniao.chave, 'Alarme da reunião', 'Aos domingos. A hora e o som ficam em Reunião da família', (_) => AlarmeReuniao.agendar()),
  ]),
  ('LEMBRETES DO DINHEIRO', [
    _Lembrete(AvisoPodeGastar.chave, 'Quanto ainda pode gastar', 'Todo dia às 11h30',
        (on) async { if (!on) await AvisoPodeGastar.cancelar(); }),
    _Lembrete('notif_fechamento_dia', 'Alarme do fechamento do dia', 'Todo dia às 23h30',
        (_) => AlarmeFechamento.agendar()),
    _Lembrete('notif_financeiro', 'Resumo semanal', 'Segunda-feira às 9h, como estão as categorias',
        (on) => on ? AvisosDinheiro.agendarResumo() : AvisosDinheiro.cancelarResumo()),
    _Lembrete('notif_contas', 'Contas a vencer', '2 dias antes de cada vencimento', (_) async {}),
    _Lembrete('notif_envelope_negativo', 'Categoria no vermelho', 'Quando uma categoria fica negativa', (_) async {}),
  ]),
];

class _SecaoLembretes extends StatefulWidget {
  const _SecaoLembretes();

  @override
  State<_SecaoLembretes> createState() => _SecaoLembretesState();
}
