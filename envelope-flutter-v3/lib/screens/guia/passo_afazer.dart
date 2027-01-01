import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart' show somaDias;
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/providers/ref_firme.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../afazeres/acoes.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'passo_agora.dart';

/// Um afazer no horário livre. Marcar aqui marca na lista: é uma baixa só.
class PassoAfazer extends ConsumerWidget {
  const PassoAfazer(this.e, this.p, {super.key});
  final EstadoGuia e;
  final PassoGuia p;

  void _adiar(WidgetRef ref) {
    if (cabeAdiarAfazer(e.r, e.dia, e.base, p, e.minuto)) {
      return avisar('Certo. Volto em 15 minutos.', desfazer: ref.mudarGuia((d) => d.atrasar(p.chave, quantoAdiar(p, e.minuto))));
    }
    final volta = ref.mudarGuia((d) => d.terminar(p.chave, 'nao')), outro = ref.read(guiaProvider)!.passos.where((x) => x.afazer == p.afazer).firstOrNull;
    avisar(outro == null ? 'Hoje não cabe mais. Ele continua na lista, sem cobrar.' : 'Agora não cabem mais 15 minutos. Ele volta às ${horaDita(outro.inicio)}.', desfazer: volta);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = e.afazeres.where((y) => y.chave == p.afazer).firstOrNull, so5 = e.d.so5 == p.chave, cedo = p.inicio > e.minuto + 5;
    if (x == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: NBSpacing.m),
      child: CartaoNB(
        padding: const EdgeInsets.all(16),
        raio: 20,
        borda: NBColors.verde,
        larguraBorda: 2,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(cedo ? 'A próxima coisa, às ${horaDita(p.inicio)}' : 'Agora, ${horaDita(p.inicio)}', textAlign: TextAlign.center, style: apoio),
          const SizedBox(height: 8),
          Center(child: RostoGuia(p.quem)),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: NBColors.verdeClaro, borderRadius: BorderRadius.circular(20)),
              child: Text('Dos seus afazeres', style: apoio.copyWith(color: NBColors.verdeProfundo, fontWeight: FontWeight.w700)),
            ),
          ),
          Semantics(liveRegion: true, child: Text(p.titulo, textAlign: TextAlign.center, style: NBText.tituloTela.copyWith(fontSize: 25))),
          const SizedBox(height: 4),
          Text(so5 ? 'Só 5 minutos. Depois você decide se continua.' : p.texto, textAlign: TextAlign.center, style: NBText.corpo),
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(so5 ? '5 minutos' : 'Guardei ${p.minutos} minutos', textAlign: TextAlign.center, style: forte)),
          const SizedBox(height: 6),
          BotaoLargo('Fiz', tipo: TipoBotao.principal, onTap: () => ref.fezAfazer(p, x)),
          if (!so5) BotaoLargo('Não consigo começar', onTap: () => avisar('Começar é a parte mais difícil. Só 5 minutos.', desfazer: ref.mudarGuia((d) => d.mudar('so5', p.chave)))),
          BotaoLargo('Daqui a 15 minutos', onTap: () => _adiar(ref)),
          if (e.afazeres.length > 1)
            BotaoLargo('Trocar por outro afazer', onTap: () => avisar('Certo. Ele vai para o fim da fila de hoje.', desfazer: ref.mudarGuia((d) => paraOFimDaFila(d, x.chave, e.afazeres)))),
          LinkCuidar('Fica para amanhã', onTap: () => ref.levarPara(x, somaDias(e.dia, 1), junto: ref.fechaEspaco(p, 'nao'))),
        ]),
      ),
    );
  }
}

extension BaixaNoGuia on WidgetRef {
  /// O espaço acabou e o afazer saiu da lista. Desfazer volta os dois.
  Future<void> fezAfazer(PassoGuia p, Afazer x) =>
      darBaixa(x, fala: 'Feito! Já saiu da sua lista também.', junto: fechaEspaco(p, 'fez'));

  /// Devolve como reabrir só este espaço: o que a pessoa marcou depois continua.
  void Function() fechaEspaco(PassoGuia p, String como) {
    final r = firme;
    mudarGuia((d) => d.terminar(p.chave, como));
    return () => r.mudarGuia((d) => d.voltar(p.chave));
  }
}
