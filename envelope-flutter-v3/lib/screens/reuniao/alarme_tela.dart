import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/reuniao_provider.dart';
import '../../core/providers/ref_firme.dart';
import '../../core/services/alarme_reuniao.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'inicio_reuniao.dart';

/// O que aparece quando o alarme toca: três botões e nada mais.
class AlarmeReuniaoTela extends StatefulWidget {
  const AlarmeReuniaoTela({super.key});

  @override
  State<AlarmeReuniaoTela> createState() => _AlarmeReuniaoTelaState();
}

class _AlarmeReuniaoTelaState extends State<AlarmeReuniaoTela> {
  @override
  void initState() {
    super.initState();
    AlarmeReuniao.silenciar();
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Hora da reunião da família', fundo: NBColors.verdeClaro, filhos: [
        const SizedBox(height: 12),
        const Center(child: UnicornWidget(type: UnicornType.happy, size: 170, mood: UnicornMood.celebrate)),
        const SizedBox(height: 12),
        Text('O relatório já está pronto.', textAlign: TextAlign.center, style: grande),
        const SizedBox(height: 8),
        BotaoLargo('Abrir a reunião', tipo: TipoBotao.principal, onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const InicioReuniao()))),
        BotaoLargo('Lembrar em 10 minutos', onTap: () {
          AlarmeReuniao.emDezMinutos();
          avisar('Toca de novo em 10 minutos, só neste celular.');
          Navigator.pop(context);
        }),
        BotaoLargo('Hoje não vai dar', onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const RemarcarReuniao()))),
      ]);
}

class RemarcarReuniao extends ConsumerWidget {
  const RemarcarReuniao({super.key});

  Future<void> _escolhe(BuildContext context, WidgetRef ref, DateTime? em) async {
    final firme = ref.firme, agora = firme.read(relogioReuniaoProvider), n = firme.read(reuniaoProvider.notifier);
    Navigator.pop(context);
    if (!await tentar(() => n.remarcar(domingoDaTroca(agora), em))) return;
    final r = firme.read(reuniaoProvider).valueOrNull;
    if (r != null) await AlarmeReuniao.combinar(r.hora, r.mudou);
    avisar(em == null ? 'Tudo certo. Até o próximo domingo.' : 'Combinado: ${diaFalado(em, agora).toLowerCase()}, às ${em.hour}h. Os outros celulares trocam quando o aplicativo for aberto neles.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.watch(relogioReuniaoProvider), h = (ref.watch(reuniaoProvider).valueOrNull ?? const Reuniao({})).hora;
    return TelaSimples('Hoje não vai dar', filhos: [
      const GuiaFala(UnicornType.sweet, 'Sem problema. Quer deixar para outro dia?', humor: UnicornMood.love),
      for (var i = 1; i <= 2; i++)
        if (somaDias(soDia(agora), i) case final d)
          Resposta('${i == 1 ? 'Amanhã' : nomeDoDia(d)}, às ${h}h', onTap: () => _escolhe(context, ref, DateTime(d.year, d.month, d.day, h))),
      Resposta('Pular esta semana', onTap: () => _escolhe(context, ref, null)),
      Text('O relatório continua guardado.', style: apoio),
    ]);
  }
}
