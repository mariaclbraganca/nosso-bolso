import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/providers/ref_firme.dart';
import '../../ui/theme/nb_theme.dart';
import '../afazeres/vespera_tela.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;

/// Guardar um tempo para os afazeres, ou deixar só na lista.
class AfazeresNoGuiaTela extends ConsumerWidget {
  const AfazeresNoGuiaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(guiaProvider)?.r ?? const Rotina({}), sim = r.afazeresNoGuia, h = ref.watch(vesperaProvider) ?? 0;
    return TelaSimples('Afazeres no guia', filhos: [
      Text('O guia pode guardar um tempo para os seus afazeres.', style: NBText.corpo),
      const SizedBox(height: 12),
      Resposta('Sim, um por vez', texto: 'Nos horários livres, no máximo $maximoNoGuia por dia', marcada: sim, onTap: () => ref.guardarRotina({'afazeres': true})),
      Resposta('Não, só na lista', texto: 'O guia segue sem eles', marcada: !sim, onTap: () => ref.guardarRotina({'afazeres': false})),
      const SizedBox(height: 6),
      CartaoCuidar(titulo: 'Aviso da noite', filhos: [
        Text(
            r.vesperaNoGuia
                ? 'A pergunta sobre amanhã vem às ${horaDita(r.hora('deita') - 60)}, junto com o passo da noite: um aviso só.${h == 0 ? '' : ' O das ${horaDita(h * 60)} não toca.'}'
                : h == 0 ? 'O aviso sobre amanhã está desligado.' : 'A pergunta sobre amanhã vem às ${horaDita(h * 60)}.',
            style: NBText.corpo),
      ]),
    ]);
  }
}

/// O último passo da noite também pergunta como vai ser amanhã.
/// A tela pode ficar aberta até o passo seguinte: por isso o ref firme.
void anotarAmanha(BuildContext context, WidgetRef ref, EstadoGuia e, PassoGuia p) {
  final r = ref.firme;
  abrirTela(context, VesperaTela(dia: DateTime(e.dia.year, e.dia.month, e.dia.day + 1), aoTerminar: () => avisar('Pronto. Boa noite!', desfazer: r.mudarGuia((d) => d.terminar(p.chave, 'fez')))));
}

/// Chamaram para um serviço: o que aconteceu com os afazeres.
class ServicoDoDia extends ConsumerWidget {
  const ServicoDoDia(this.e, {super.key});
  final EstadoGuia e;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = e.d, n = e.foraDoGuia.length;
    if (!e.r.servicos || !d.saiDeCasa || e.minuto >= d.termina || !e.r.afazeresNoGuia || e.afazeres.isEmpty) return const SizedBox.shrink();
    return CartaoCuidar(titulo: 'Serviço das ${horaDita(d.comeca)} às ${horaDita(d.termina)}', cor: NBColors.ambarClaro, filhos: [
      Text('Os afazeres ficaram fora desse horário.${n == 0 ? '' : n == 1 ? ' Um não coube e continua na lista, sem cobrar.' : ' $n não couberam e continuam na lista, sem cobrar.'}', style: NBText.corpo),
      BotaoLargo('Desfazer o serviço', onTap: () => avisar('O serviço saiu do dia.', desfazer: ref.mudarGuia((x) => x.comServico('livre')))),
    ]);
  }
}
