import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/exercicio/escolha_treino.dart' show jeitosDeChegar;
import '../../core/guia/avisos_guia.dart' show passoDaVespera;
import '../../core/providers/extra_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../core/services/avisos_viver_service.dart';
import '../../core/services/mascote_aviso.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/exercicios/pagina_extra.dart';
import '../cuidar/exercicios/ultrax.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../mente/calma.dart';
import '../mente/preocupacao.dart';
import '../reuniao/inicio_reuniao.dart';
import '../sheets/comum.dart' show avisar;
import 'afazeres_guia.dart';
import 'passo_afazer.dart';
import 'passo_comida.dart';
import 'passo_estudo.dart';
import 'servicos/passo_servicos.dart';

/// O mascote responsável, do tamanho pedido.
class RostoGuia extends StatelessWidget {
  const RostoGuia(this.quem, {super.key, this.tamanho = 92});
  final String quem;
  final double tamanho;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: quem == 'ultrax' ? Ultrax(tamanho: tamanho) : UnicornWidget(type: UnicornType.values.byName(quem), size: tamanho, mood: UnicornMood.wave),
      );
}

String _minuscula(String t) => t.isEmpty || t.startsWith(RegExp('[A-Z][A-Z]')) ? t : '${t[0].toLowerCase()}${t.substring(1)}';

/// Uma coisa só, com o que fazer e o botão de "fiz".
class PassoAgora extends ConsumerWidget {
  const PassoAgora(this.e, this.p, {super.key});
  final EstadoGuia e;
  final PassoGuia p;

  void _fez(WidgetRef ref) {
    final volta = p.refeicao ? ref.comi(p.chave) : ref.mudarGuia((d) => d.terminar(p.chave, 'fez'));
    avisar('Feito.', desfazer: volta);
  }

  void _hojeNao(WidgetRef ref, [String fala = 'Tudo bem. Vamos para o próximo.']) => avisar(fala, desfazer: ref.mudarGuia((d) => d.terminar(p.chave, 'nao')));

  void _adiar(WidgetRef ref) {
    if (!cabeAdiar(p, e.r, e.dia, e.minuto)) return _hojeNao(ref, p.inicio < 1020 ? 'Agora não cabem mais 15 minutos. Vamos para o próximo.' : 'Hoje ficou tarde. Fica para outro dia, para proteger seu sono.');
    int blocos(EstadoGuia x) => x.passos.where((y) => y.estudo).length;
    final antes = blocos(e), volta = ref.mudarGuia((d) => d.atrasar(p.chave, quantoAdiar(p, e.minuto))), novo = ref.read(guiaProvider)!, a = novo.agora;
    avisar(
        blocos(novo) < antes
            ? 'Certo. O último bloco de estudo fica para outro dia, para proteger seu sono.'
            : a == null || a.chave == p.chave
                ? 'Certo. Volto em 15 minutos.'
                : 'Certo. Enquanto isso: ${_minuscula(a.titulo)}.',
        desfazer: volta);
  }

  /// O que abre a parte do app que faz isto; null quando não há.
  (String, VoidCallback)? _abre(BuildContext context, WidgetRef ref) => (e.r.servicos ? abreServico(context, ref, e, p) : null) ?? switch (p.chave) {
        _ when p.chave == 'mexer' && semAula(e) => null,
        'soneca' || 'chegou' => ('Começar os ${p.minutos} minutos', () {
            final fim = DateTime.now().add(Duration(minutes: p.minutos));
            AvisosViver.marcar(AvisosViver.descanso, Mascote.rabbit, fim, 'Acabaram os ${p.minutos} minutos', 'Beba água e vá com calma.', abre: 'guia', forte: true);
            avisar('Pode fechar os olhos. Eu chamo você às ${horaDita(fim.hour * 60 + fim.minute)}.', desfazer: () => AvisosViver.desmarcar(AvisosViver.descanso));
          }),
        'mexer' || 'bike' => ('Abrir o exercício', () => abrirDestino(Destino.exercicios)),
        'conta' => ('Ver as contas', () => abrirDestino(Destino.contas)),
        'reuniao' => ('Abrir a reunião', () => abrirTela(context, const InicioReuniao())),
        'cabeca' => ('Contar ao Rabbit', () => abrirTela(context, const TirarPreocupacao())),
        'luz' => ('Respirar comigo por 1 minuto', () => abrirTela(context, const RespirarTela())),
        'p3' => ('Abrir o ${p.titulo}', () {
            final x = ref.read(extraProvider).valueOrNull;
            if (x != null) abrirTela(context, PaginaExtraTela(x));
          }),
        _ => null,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (p.afazer.isNotEmpty) return PassoAfazer(e, p);
    final vespera = e.r.afazeresNoGuia && passoDaVespera.contains(p.chave), abre = _abre(context, ref), prato = e.pratos[p.chave == 'cozinha' ? 'alm' : p.chave], so5 = e.d.so5 == p.chave, cedo = p.inicio > e.minuto + 5;
    return CartaoCuidar(filhos: [
      Text(cedo ? 'A próxima coisa, às ${horaDita(p.inicio)}' : 'Agora, ${horaDita(p.inicio)}', textAlign: TextAlign.center, style: apoio),
      const SizedBox(height: 8),
      Center(child: RostoGuia(p.quem)),
      Semantics(liveRegion: true, child: Text(p.titulo, textAlign: TextAlign.center, style: NBText.tituloTela.copyWith(fontSize: 25))),
      const SizedBox(height: 4),
      Text(so5 ? 'Só 5 minutos. Depois você decide se continua.' : p.texto, textAlign: TextAlign.center, style: NBText.corpo),
      if (p.minutos > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text(so5 ? '5 minutos' : duracaoDita(p.minutos), textAlign: TextAlign.center, style: forte)),
      if (prato != null) PassoComida(e, p.chave == 'cozinha' ? 'alm' : p.chave, prato),
      if (e.r.servicos) PassoServicos(e, p),
      if (p.estudo) PassoEstudo(p.chave, key: ValueKey(p.chave), leve: e.d.leve),
      if (p.chave == 'mexer') ...[
        const SizedBox(height: 14),
        Text('Como você está agora?', style: forte),
        Fichas(jeitosDeChegar, marcadas: [e.d.como], onTap: (k) => ref.mudarGuia((d) => d.mudar('como', d.como == k ? '' : k))),
        if (!e.r.servicos && e.x.podeBicicleta && p.titulo != 'Bicicleta') LinkCuidar(e.d.bike ? 'Hoje sem bicicleta' : 'Quero pedalar também', onTap: () => ref.mudarGuia((d) => d.mudar('bike', !d.bike))),
      ],
      const SizedBox(height: 6),
      if (vespera) BotaoLargo('Anotar o dia de amanhã', tipo: TipoBotao.principal, onTap: () => anotarAmanha(context, ref, e, p)),
      if (abre != null) BotaoLargo(abre.$1, tipo: vespera ? TipoBotao.contorno : TipoBotao.principal, onTap: abre.$2),
      if (p.chave != 'como') BotaoLargo(rotulosDoFim[p.chave] ?? (p.refeicao ? 'Comi' : 'Fiz'), tipo: abre == null && !vespera ? TipoBotao.principal : TipoBotao.contorno, onTap: () => _fez(ref)),
      if (custaComecar.contains(p.chave) && !so5) BotaoLargo('Não consigo começar', onTap: () => avisar('Começar é a parte mais difícil. Só 5 minutos.', desfazer: ref.mudarGuia((d) => d.mudar('so5', p.chave)))),
      if (!const ['deitar', 'sair', 'volta', 'reuniao', 'servico', 'venda', 'aula', 'como'].contains(p.chave)) BotaoLargo('Daqui a 15 minutos', onTap: () => _adiar(ref)),
      if (p.chave != 'como') LinkCuidar('Hoje não', onTap: () => _hojeNao(ref)),
    ]);
  }
}
