import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../jejum/folhas_jejum.dart' show guardarEncerramento;
import '../pecas/pecas.dart';
import 'navegacao.dart';
import 'refeicoes_hoje.dart' show confirmar;

/// Guarda a refeição. Em jejum, pergunta antes: comer encerra o jejum.
Future<void> guardarPrato(BuildContext context, WidgetRef ref, Prato p) async {
  ref = ref.firme;
  final m = ref.read(minhaComidaProvider), jejum = ref.read(jejumAtivoProvider);
  if (m == null || p.itens.isEmpty) return;
  if (jejum != null && p.indice == null) {
    final passou = horasMinutos(DateTime.now().difference(jejum.inicio));
    final sim = await confirmar(context, 'Você está em jejum', 'Se já comeu, encerro o jejum e guardo as $passou que você fez. Elas contam.', 'Encerrar e guardar');
    if (!sim || !await guardarEncerramento(ref, jejum, jejum.inicio, DateTime.now(), 'ok')) return;
  }
  final agora = DateTime.now(), nova = p.indice == null, dia = nova ? agora : p.dia ?? agora;
  // A lista vem do dia em que vai ser guardada, nunca do que está na tela:
  // depois da meia-noite, a tela ainda pode estar com as refeições de ontem.
  final l = [for (final r in m.refeicoesDe(dia)) r.json];
  if (!nova && p.indice! >= l.length) return ref.irComida(TelaComida.hoje);
  final antiga = nova ? null : l[p.indice!];
  var foto = p.foto;
  if (foto != null && foto != antiga?['foto']) {
    final aparelho = ref.read(aparelhoProvider), temporaria = foto;
    try {
      foto = m.guardaFotos ? await aparelho.guardarFoto(temporaria) : null;
    } catch (_) {
      foto = null; // sem espaço: a refeição vale mais que a foto
    }
    aparelho.apagar(temporaria);
  }
  final registro = {
    'q': p.qual, 't': p.titulo, ...guardarItens(p.itens), 'quem': p.quem,
    // Refeição de outra hora fica sem horário: melhor vazio do que errado.
    'h': antiga?['h'] ?? (p.hora.isNotEmpty && p.qual == refeicaoDaHora(int.parse(p.hora.split(':').first)) ? p.hora : p.qual == refeicaoDaHora(agora.hour) ? horaTexto(agora) : ''),
    if (p.pesados.any(p.itens.containsKey)) 'b': [for (final k in p.pesados) if (p.itens.containsKey(k)) k],
    if (foto != null) 'foto': foto,
  };
  nova ? l.add(registro) : l[p.indice!] = registro;
  ref.read(pratoProvider.notifier).state = null;
  ref.read(trocaIdeiaProvider.notifier).state = 0;
  ref.irComida(TelaComida.hoje);
  ref.read(avisoComidaProvider.notifier).state = (
    texto: !nova
        ? 'Pronto, ajustei.'
        : p.itens.keys.any((k) => alimentos[k] is AlimentoProprio)
            ? 'Guardei com o nome que você escreveu.${p.aprendeu == null ? '' : ' Da próxima vez, já sei o peso do seu ${p.aprendeu}.'}'
            : reagir(p.itens, fezForca: m.fezForca),
    acabou: [if (nova && !p.doCupom) for (final k in p.itens.keys) ...m.casa.doPrato(baseDe(k))].take(8).toList(),
  );
  final cuidar = ref.read(cuidarProvider.notifier), api = ref.read(cuidarApiProvider), receitas = ref.read(receitasProvider.notifier);
  await cuidar.guardarDia(dia, {'refeicoes': l});
  if (nova && p.com.isNotEmpty) {
    await tentar(() => api.convidarMesa({'chave': 'mesa-${agora.microsecondsSinceEpoch}', 'para': p.com, 'data': chaveDia(agora), 'refeicao': registro..remove('foto')}));
  }
  final r = nova && p.receita != null ? (ref.read(receitasProvider).valueOrNull ?? const []).where((x) => x['chave'] == p.receita).firstOrNull : null;
  if (r != null) await tentar(() => receitas.guardar(p.receita!, {...r, 'feita': ((r['feita'] as num?)?.round() ?? 0) + 1}));
}

Future<void> apagarRefeicao(BuildContext context, WidgetRef ref, Prato p) async {
  ref = ref.firme;
  if (!await confirmar(context, 'Apagar esta refeição?', null, 'Apagar')) return;
  final m = ref.read(minhaComidaProvider);
  if (m == null) return;
  final dia = p.dia ?? DateTime.now();
  final l = [for (final (k, r) in m.refeicoesDe(dia).indexed) if (k != p.indice) r.json];
  ref.read(aparelhoProvider).apagar(p.foto);
  ref.read(pratoProvider.notifier).state = null;
  ref.irComida(TelaComida.hoje);
  await ref.read(cuidarProvider.notifier).guardarDia(dia, {'refeicoes': l});
}

/// Entra no dia em que comeram, com a mesma hora de quem convidou.
Future<void> aceitarConvite(WidgetRef ref, Mapa convite, Itens itens) async {
  final d = DateTime.tryParse('${convite['data']}'), m = ref.read(minhaComidaProvider);
  if (d == null || m == null) return;
  final r = (convite['refeicao'] as Map).cast<String, dynamic>();
  final cuidar = ref.read(cuidarProvider.notifier);
  await tentar(() => ref.read(casaProvider.notifier).responder('${convite['id']}'));
  await cuidar.guardarDia(d, {'refeicoes': [for (final x in m.refeicoesDe(d)) x.json, {'q': r['q'], 't': r['t'], 'h': r['h'], ...guardarItens(itens), 'quem': 'dois'}]});
}

Future<void> recusarConvite(WidgetRef ref, Mapa convite) => tentar(() => ref.read(casaProvider.notifier).responder('${convite['id']}'));

/// Muda só o que veio em [campos] nas escolhas de Alimentação.
Future<void> mudarComida(WidgetRef ref, Mapa campos) => ref.read(cuidarProvider.notifier).guardarSecao('alimentacao', campos);
