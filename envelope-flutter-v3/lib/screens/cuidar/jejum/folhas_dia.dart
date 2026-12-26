import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_dias.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/cuidar/jejum_textos.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../shell/abas_modulos.dart';
import '../alimentacao/entradas_comida.dart' show anotar;
import '../pecas/folha.dart';
import '../pecas/pecas.dart';
import 'folhas_jejum.dart';
import 'navegacao.dart';

Widget grade3(List<Widget> filhos, {int colunas = 3}) => LayoutBuilder(
      builder: (_, b) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in filhos) SizedBox(width: (b.maxWidth - 8 * (colunas - 1)) / colunas - .01, child: f),
      ]),
    );

/// "Qual dia?": os últimos sete.
Future<void> escolherDia(BuildContext context, WidgetRef ref) {
  final hoje = DateTime.now(), dias = ref.read(meuJejumProvider)?.dias(hoje) ?? const <DiaJejum>[];
  return abrirFolha(context, 'Qual dia?', (c, _) => [
        grade3([
          for (final d in dias)
            Opcao(nomeDoDia(d.data, hoje), marcada: false, onTap: () {
              Navigator.pop(c);
              corrigirDia(context, ref, d);
            }),
        ]),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
}

const _meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

String _titulo(DateTime d, DateTime hoje) {
  final s = semanaLonga[diaDaSemana(d)];
  final nome = soDia(d) == soDia(hoje) ? 'Hoje' : '${s[0].toUpperCase()}${s.substring(1)}';
  return '$nome, ${d.day} de ${_meses[d.month - 1]}';
}

/// Corrigir ou completar um dia: horários, água ou descanso.
Future<void> corrigirDia(BuildContext context, WidgetRef ref, DiaJejum d) async {
  ref = ref.firme;
  final j = ref.read(meuJejumProvider), agora = DateTime.now(), hoje = soDia(d.data) == soDia(agora);
  if (j == null) return;
  if (hoje && j.ativo != null) return mudarInicio(context, ref, j.ativo!);
  final agua = TextEditingController(text: d.agua == null ? '' : '${d.agua}');
  DateTime? ini = d.registro?.inicio, fim = d.registro?.fim;
  final plano = d.registro?.meta ?? j.plano.toDouble();

  // O jejum pertence ao dia em que terminou; o começo é antes do fim.
  DateTime noDia(TimeOfDay t) => DateTime(d.data.year, d.data.month, d.data.day, t.hour, t.minute);
  String? conferir() {
    final a = agua.text.isEmpty ? 0 : int.tryParse(agua.text);
    if (a == null || a > 8000) return 'Confira a água: até 8000 ml.';
    if (ini == null && fim == null) return null;
    if (ini == null || fim == null) return 'Escolha os dois horários.';
    if (fim!.isAfter(DateTime.now())) return 'O fim precisa ser depois do início e até agora.';
    return conferirFim(ini!, fim!, passouReal: d.registro?.fim?.difference(d.registro!.inicio) ?? Duration.zero);
  }

  final r = await abrirFolha<String>(context, _titulo(d.data, agora), (c, mudar) {
    final erro = conferir();
    final mudou = ini != d.registro?.inicio || fim != d.registro?.fim || agua.text != (d.agua == null ? '' : '${d.agua}');
    return [
      CampoHora(
        rotulo: 'Parei de comer às',
        apoio: ini == null ? null : quando(ini!, agora),
        hora: ini,
        onMudou: (t) => mudar(() => ini = ultimaVez(t.hour, t.minute, (fim ?? somaDias(soDia(d.data), 1)).subtract(const Duration(minutes: 1)))),
      ),
      CampoHora(
        rotulo: 'Voltei a comer às',
        apoio: fim == null ? null : quando(fim!, agora),
        hora: fim,
        onMudou: (t) => mudar(() {
          fim = noDia(t);
          final i = ini;
          if (i != null) ini = ultimaVez(i.hour, i.minute, fim!.subtract(const Duration(minutes: 1)));
        }),
      ),
      LinhaCampo(
        rotulo: 'Água (ml)',
        campo: SizedBox(
          width: 112,
          child: TextField(
            controller: agua,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            onChanged: (_) => mudar(() {}),
          ),
        ),
      ),
      ErroFolha(erro),
      BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: erro == null && mudou ? () => Navigator.pop(c, 'guardar') : null),
      if (d.registro == null && !d.descanso) BotaoLargo('Foi dia de descanso', onTap: () => Navigator.pop(c, 'folga')),
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ];
  });
  final ml = int.tryParse(agua.text);
  WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 400), agua.dispose));
  final cuidar = ref.read(cuidarProvider.notifier);
  if (r == 'folga') return cuidar.guardarDia(d.data, {'descanso': true});
  if (r != 'guardar') return;
  final horario = ini != null && fim != null && (ini != d.registro?.inicio || fim != d.registro?.fim);
  if (horario && !await tentar(() => ref.read(jejunsProvider.notifier).guardarDia(ini!, fim!, plano, antigo: d.registro))) return;
  final campos = {if (ml != d.agua) 'agua_ml': ml ?? 0, if (horario && d.descanso) 'descanso': false};
  if (campos.isNotEmpty) await cuidar.guardarDia(d.data, campos);
}

/// Abre o Registrar de Alimentação. Em jejum, comer encerra o jejum e guarda as horas.
Future<void> registrarRefeicao(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  if (ref.read(jejumAtivoProvider) != null) {
    final comi = await abrirFolha<bool>(context, 'Você está em jejum', (c, _) => [
          Text('Se comeu, encerro o jejum e guardo as horas que você fez.', style: NBText.corpo),
          BotaoLargo('Comi, encerrar jejum', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Foi engano', onTap: () => Navigator.pop(c)),
        ]);
    if (comi == true && context.mounted) await encerrarJejum(context, ref, direto: true);
    return;
  }
  final m = ref.read(minhaComidaProvider);
  ref.read(falaJejumProvider.notifier).state = null;
  if (m != null) anotar(ref, m);
  ref.read(abaAlimentacaoProvider.notifier).state = 0;
}

/// Três perguntas para perceber se é fome ou vontade.
Future<void> eFomeMesmo(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final ativo = ref.read(jejumAtivoProvider) != null;
  var k = 0, sim = 0;
  final encerrar = await abrirFolha<bool>(context, 'É fome mesmo?', (c, mudar) {
    void responder(int v) => mudar(() {
          k++;
          sim += v;
        });
    final vontade = sim >= 2;
    return [
      if (k < perguntasFome.length) ...[
        Text('${k + 1} de 3', style: NBText.legenda.copyWith(fontSize: 14)),
        const SizedBox(height: 4),
        Text(perguntasFome[k], style: NBText.secao),
        const SizedBox(height: 12),
        grade3([
          Opcao('Sim', marcada: false, onTap: () => responder(1)),
          Opcao('Não', marcada: false, onTap: () => responder(0)),
        ], colunas: 2),
      ] else ...[
        Text(vontade ? 'Pode ser só vontade' : 'Parece fome mesmo', style: NBText.secao),
        const SizedBox(height: 6),
        Text(
            vontade
                ? 'Beba água, mude de lugar e espere uns 15 minutos. Continuou? Coma.'
                : ativo
                    ? 'Tudo bem encerrar e comer. O que você fez já conta.'
                    : 'Coma com calma. Seu corpo está pedindo.',
            style: NBText.corpo),
        const SizedBox(height: 6),
        Text('Isto só ajuda a perceber. Na dúvida, coma.', style: NBText.legenda.copyWith(fontSize: 14)),
        if (!vontade && ativo) BotaoLargo('Encerrar jejum', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
      ],
      BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
    ];
  });
  if (encerrar == true && context.mounted) await encerrarJejum(context, ref, direto: true);
}
