import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/exercicio/desafios.dart';
import '../../core/cuidar/exercicio/passeio.dart' show tempoDito;
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/passeio_provider.dart';
import '../../core/providers/recados_provider.dart';
import '../../core/providers/treino_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/mural/desafios_tela.dart';
import '../cuidar/mural/mural_tela.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../guia/servicos/familia_ve.dart' show estadosDaCasa;
import '../sheets/comum.dart' show avisar;

/// No Início: recados da casa, quem está trabalhando ou descansando e o
/// passeio em família que entrou no meu dia. Some quando não há nada.
class DaCasaAgora extends ConsumerStatefulWidget {
  const DaCasaAgora({super.key});

  @override
  ConsumerState<DaCasaAgora> createState() => _DaCasaAgoraState();
}

class _DaCasaAgoraState extends ConsumerState<DaCasaAgora> {
  @override
  void initState() {
    super.initState();
    void acertar() => Future.microtask(() => mounted ? PasseioFamilia.acertar(ref) : null);
    ref.listenManual(recadosProvider, (_, r) => r.hasValue ? acertar() : null, fireImmediately: true);
    ref.listenManual(cuidarProvider.select((c) => c.valueOrNull?.lido ?? false), (_, lido) => lido ? acertar() : null, fireImmediately: true);
  }

  Widget _recado(Recado r) {
    final (cor, titulo, texto, botao) = switch (r.tipo) {
      'ajuda' => (NBColors.estouroClaro, '${r.nome} precisa de ajuda', 'Ligue ou vá até lá agora.', 'Já falei com ${r.nome}'),
      'almoco' => (NBColors.ambarClaro, '${r.nome} não vai fazer o almoço hoje', 'Combinem quem cozinha ou o que vai ter.', 'Certo, já vi'),
      _ => (NBColors.ambarClaro, '${r.nome} não pode levar os cachorros hoje', 'Alguém pode fazer o segundo passeio? Responda para ${r.nome}.', 'Certo, já vi'),
    };
    return CartaoCuidar(titulo: titulo, cor: cor, filhos: [
      Text(texto, style: NBText.corpo),
      BotaoLargo(botao, onTap: () => tentar(() => ref.recadoVisto(r.id))),
    ]);
  }

  Widget _convite(Recado r) => CartaoCuidar(titulo: '${r.nome} convida você', cor: CorCuidar.aguaClara, filhos: [
        Text('Topa este desafio comigo? ${nomeNoMural('${r.dados['d']}')}.', style: NBText.corpo),
        BotaoLargo('Topo', tipo: TipoBotao.principal, onTap: () async {
          ref.escolherDesafio('${r.dados['d']}');
          abrirTela(context, const DesafiosTela());
          await tentar(() => ref.recadoVisto(r.id));
        }),
        BotaoLargo('Agora não', onTap: () => tentar(() => ref.recadoVisto(r.id))),
      ]);

  /// A novidade do mural que eu ainda não vi, dos últimos 3 dias.
  Widget? _mural(EstadoCuidar meu) {
    final visto = '${meu.secao('exercicios')['mural_visto'] ?? ''}', novo = (ref.watch(muralProvider).valueOrNull ?? const <Map<String, dynamic>>[]).where((p) => p['meu'] != true).firstOrNull;
    final em = DateTime.tryParse('${novo?['em']}');
    if (novo == null || em == null || novo['chave'] == visto || DateTime.now().difference(em).inDays >= 3) return null;
    return Atalho('gente', '${novo['nome']} pôs no mural', '${novo['texto']}', onTap: () {
      ref.read(cuidarProvider.notifier).guardarSecao('exercicios', {'mural_visto': novo['chave']});
      abrirTela(context, const MuralTela());
    });
  }

  @override
  Widget build(BuildContext context) {
    final casa = ref.watch(recadosProvider).valueOrNull ?? const DaCasa(), hoje = DateTime.now();
    final novos = [
      for (final e in ref.watch(estadoCuidarProvider).dias.entries)
        if (DateTime.tryParse(e.key) case final DateTime d when hoje.difference(d).inDays < 8)
          for (final t in (e.value['treinos'] as List?) ?? const [])
            if ((t as Map)['de'] != null && t['visto'] != true) (d, t),
    ];
    final recados = [for (final r in casa.recados) if (const {'ajuda', 'almoco', 'cachorros'}.contains(r.tipo)) r]..sort((a, b) => (a.tipo == 'ajuda' ? 0 : 1) - (b.tipo == 'ajuda' ? 0 : 1));
    final convites = ref.watch(meuTreinoProvider)?.perfil.alerta == true ? const <Recado>[] : [for (final r in casa.recados) if (r.tipo == 'desafio' && desafios.containsKey(r.dados['d'])) r], mural = _mural(ref.watch(estadoCuidarProvider));
    if (novos.isEmpty && convites.isEmpty && mural == null && recados.isEmpty && casa.estados.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Na sua casa', style: NBText.secao),
        const SizedBox(height: 8),
        if (recados.isNotEmpty) GuiaFala(UnicornType.happy, recados.length == 1 ? 'Chegou um recado para você.' : 'Chegaram ${recados.length} recados para você.'),
        for (final r in recados) _recado(r),
        for (final r in convites) _convite(r),
        if (mural != null) mural,
        for (final (d, t) in novos)
          CartaoCuidar(titulo: 'Passeio em família', filhos: [
            Text('Já contei ${tempoDito((t['min'] as num).toInt())} de ${t['p'] == 'bicicleta' ? 'bicicleta' : 'caminhada'} no seu dia. Quem anotou: ${t['de']}.', style: NBText.corpo),
            BotaoLargo('Certo', onTap: () => PasseioFamilia.certo(ref, d, '${t['id']}')),
            LinkCuidar('Eu não fui', onTap: () => avisar('Tirei do seu dia.', desfazer: PasseioFamilia.naoFui(ref, d, '${t['id']}'))),
          ]),
        if (casa.estados.isNotEmpty)
          CartaoCuidar(filhos: [
            for (final (i, e) in casa.estados.indexed) Linha(e.nome, texto: estadosDaCasa[e.estado]?.$3, traco: i > 0),
          ]),
      ]),
    );
  }
}
