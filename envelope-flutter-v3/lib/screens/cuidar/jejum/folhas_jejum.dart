import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_dias.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';
import 'avisos_jejum.dart';
import 'folhas_dia.dart';
import 'navegacao.dart';
import 'pergunta_saude.dart';

/// Folha com um horário só. [conferir] devolve a correção ou null.
Future<DateTime?> _pedirHora(
  BuildContext context, {
  required String titulo,
  required String rotulo,
  required DateTime inicial,
  required DateTime Function(TimeOfDay t) ler,
  required String? Function(DateTime d) conferir,
  String? texto,
  String botao = 'Guardar',
}) {
  var hora = inicial;
  return abrirFolha<DateTime>(context, titulo, (c, mudar) {
    final erro = conferir(hora);
    return [
      if (texto != null) Text(texto, style: NBText.corpo),
      CampoHora(rotulo: rotulo, apoio: quando(hora, DateTime.now()), hora: hora, onMudou: (t) => mudar(() => hora = ler(t))),
      ErroFolha(erro),
      BotaoLargo(botao, tipo: TipoBotao.principal, onTap: erro == null ? () => Navigator.pop(c, hora) : null),
      BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
    ];
  });
}

/// Começar: na primeira vez, a pergunta de saúde vem antes.
Future<void> comecarJejum(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final antes = ref.read(meuJejumProvider);
  if (antes == null) return;
  if (!antes.perguntouSaude && (!await perguntarSaude(context, ref) || !context.mounted)) return;
  final j = ref.read(meuJejumProvider);
  if (j == null || j.fechado) return;
  final agora = DateTime.now(), plano = j.plano;
  final t = await _pedirHora(
    context,
    titulo: 'Quando você parou de comer?',
    texto: 'Se foi agora, é só começar.',
    rotulo: 'Última refeição às',
    inicial: agora,
    ler: (t) => ultimaVez(t.hour, t.minute, DateTime.now()),
    conferir: (d) => conferirComeco(d, DateTime.now()),
    botao: 'Começar',
  );
  if (t == null) return;
  ref.read(falaJejumProvider.notifier).state = null;
  if (await tentar(() => ref.read(jejunsProvider.notifier).comecar(t, plano))) {
    await ref.read(cuidarProvider.notifier).guardarSecao('jejum', {'proximo': null});
  }
}

Future<void> mudarInicio(BuildContext context, WidgetRef ref, RegistroJejum a) async {
  ref = ref.firme;
  final t = await _pedirHora(
    context,
    titulo: 'Quando você parou de comer?',
    rotulo: 'Última refeição às',
    inicial: a.inicio,
    ler: (t) => ultimaVez(t.hour, t.minute, DateTime.now()),
    conferir: (d) => d == a.inicio ? null : conferirComeco(d, DateTime.now()),
  );
  if (t != null && t != a.inicio) await tentar(() => ref.read(jejunsProvider.notifier).mudarInicio(a, t));
}

Future<void> mudarFim(BuildContext context, WidgetRef ref, RegistroJejum a, DateTime fim) async {
  ref = ref.firme;
  double horas(DateTime d) => (d.difference(a.inicio).inMinutes / 6).round() / 10;
  final t = await _pedirHora(
    context,
    titulo: 'Até que horas você quer ir?',
    rotulo: 'Terminar às',
    inicial: fim,
    ler: (t) => proximaVez(t.hour, t.minute, a.inicio),
    conferir: (d) => conferirMeta(horas(d)),
  );
  if (t != null && t != fim) await tentar(() => ref.read(jejunsProvider.notifier).mudarMeta(a, horas(t)));
}

Future<void> mudarProximo(BuildContext context, WidgetRef ref, DateTime atual) async {
  ref = ref.firme;
  final t = await _pedirHora(
    context,
    titulo: 'Quando quer começar o próximo?',
    rotulo: 'Última refeição às',
    inicial: atual,
    ler: (t) => proximaVez(t.hour, t.minute, DateTime.now()),
    conferir: (_) => null,
  );
  if (t != null) {
    await ref.read(cuidarProvider.notifier).guardarSecao('jejum', {'proximo': t.toUtc().toIso8601String()});
  }
}

void _abrirResumo(WidgetRef ref, RegistroJejum a, {String como = 'ok'}) {
  ref.read(encerramentoProvider.notifier).state = (inicio: a.inicio, fim: DateTime.now(), como: como);
  ref.irJejum(TelaJejum.resumo);
}

/// Antes da hora, pergunta; na hora, vai direto ao resumo.
Future<void> encerrarJejum(BuildContext context, WidgetRef ref, {bool direto = false}) async {
  ref = ref.firme;
  final j = ref.read(meuJejumProvider), a = j?.ativo;
  if (j == null || a == null) return;
  final m = j.em(DateTime.now());
  if (direto || m.chegou) return _abrirResumo(ref, a);
  final sim = await abrirFolha<bool>(context, 'Encerrar agora?', (c, _) => [
        Text('Faltam ${horasMinutos(m.falta)} para o que você planejou. Se o corpo pediu, pode parar: também conta.', style: NBText.corpo),
        BotaoLargo('Continuar em jejum', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
        BotaoLargo('Encerrar agora', onTap: () => Navigator.pop(c, true)),
      ]);
  if (sim == true) _abrirResumo(ref, a);
}

Future<void> naoMeSintoBem(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final a = ref.read(jejumAtivoProvider);
  final sim = await abrirFolha<bool>(context, 'Pare por hoje', (c, _) => [
        Text('Encerre o jejum e coma algo com calma. Sente ou deite até melhorar.', style: NBText.corpo),
        const SizedBox(height: 8),
        Text('Desmaio, confusão ou dor no peito: ligue 192.', style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
        BotaoLargo('Encerrar e comer', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  if (sim == true && a != null) await guardarEncerramento(ref, a, a.inicio, DateTime.now(), 'fraco');
}

/// Guarda o jejum e prepara o próximo. Devolve se deu certo.
Future<bool> guardarEncerramento(WidgetRef ref, RegistroJejum a, DateTime ini, DateTime fim, String como) async {
  final jejuns = ref.read(jejunsProvider.notifier), cuidar = ref.read(cuidarProvider.notifier);
  final fala = ref.read(falaJejumProvider.notifier), aberto = ref.read(encerramentoProvider.notifier);
  final proximo = planoDepoisDeCansar(a.meta?.round() ?? planoInicial), cansou = como == 'fraco';
  if (!await tentar(() => jejuns.encerrar(a, ini, fim, como: como))) return false;
  aberto.state = null;
  fala.state = cansou
      ? 'Anotei. Coma algo com calma agora. Já deixei o próximo em $proximo horas.'
      : 'Jejum guardado! Comece por algo leve e coma sem pressa.';
  await cuidar.guardarSecao('jejum', {'proximo': null, if (cansou) 'plano': proximo});
  return true;
}

Future<void> descartarJejum(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final a = ref.read(jejumAtivoProvider);
  if (a == null) return;
  final sim = await abrirFolha<bool>(context, 'Descartar este jejum?', (c, _) => [
        Text('Ele não entra no histórico. Os outros dias ficam como estão.', style: NBText.corpo),
        BotaoLargo('Descartar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  if (sim != true) return;
  ref.irJejum(TelaJejum.jejum);
  ref.read(encerramentoProvider.notifier).state = null;
  await tentar(() => ref.read(jejunsProvider.notifier).descartar(a));
}

Future<void> maisOpcoes(BuildContext context, WidgetRef ref) {
  final ativo = ref.read(jejumAtivoProvider) != null;
  return abrirFolha(context, 'Mais opções', (c, _) => [
        for (final (icone, nome, acao) in [
          ('mais', 'Adicionar registro', () => escolherDia(context, ref)),
          ('sino', 'Avisos', () => abrirAvisos(context)),
          if (ativo) ('refaz', 'Recomeçar do zero', () => descartarJejum(context, ref)),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 54,
            leading: Icone(icone, cor: NBColors.verde),
            title: Text(nome, style: NBText.rotulo.copyWith(fontSize: 16)),
            onTap: () {
              Navigator.pop(c);
              acao();
            },
          ),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
}
