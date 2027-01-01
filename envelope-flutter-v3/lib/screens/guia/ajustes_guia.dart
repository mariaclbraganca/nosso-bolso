import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/guia/avisos_guia.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/extra_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/providers/vigia_guia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/folha.dart' show CampoHora;
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'afazeres_guia.dart';
import 'estudos_guia.dart';
import 'passo_agora.dart';
import 'servicos/montar_servicos.dart';

class AjustesGuia extends ConsumerWidget {
  const AjustesGuia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), deita = r.hora('deita');
    return TelaSimples('Ajustar o meu guia', filhos: [
      if (r.servicos) Atalho('casa', 'Trabalho, aula e casa', 'O que você faz e em quais dias', onTap: () => abrirTela(context, const MontarServicos(ajuste: true)))
      else Atalho('livro', 'Estudos', r.materias.isEmpty ? 'Escolher o que estudar' : 'O que estudar em cada dia', onTap: () => abrirTela(context, const EstudosTela())),
      Atalho('sino', 'Avisos e água', r.avisa ? 'Ligados. Escolha quais' : 'Desligados', onTap: () => abrirTela(context, const AvisosGuiaTela())),
      if (r.pronta) Atalho('ok', 'Afazeres no guia', r.afazeresNoGuia ? 'Um por vez, nos horários livres' : 'Só na lista', onTap: () => abrirTela(context, const AfazeresNoGuiaTela())),
      CartaoCuidar(titulo: 'Seus horários', filhos: [HorariosGuia(r)]),
      if (deita > metaDeDormir && !r.servicos)
        CartaoCuidar(titulo: 'Dormir mais cedo, aos poucos', cor: NBColors.lavandaClara, filhos: [
          Text('Hoje você se deita às ${horaDita(deita)}. Tente ${horaDita(deita - passoDoSono)} por uma semana. Se for bem, tire mais $passoDoSono minutos.', style: NBText.corpo),
          BotaoLargo('Mudar para ${horaDita(deita - passoDoSono)}', onTap: () {
            final h = r.comHora('deita', deita - passoDoSono), antes = r.comHora('deita', deita);
            if (h == null) return;
            ref.guardarRotina({'horas': h});
            final c = ref.read(cuidarProvider.notifier);
            avisar('Certo. Todo o fim da noite andou $passoDoSono minutos.', desfazer: () => c.guardarSecao('rotina', {'horas': antes}));
          }),
        ]),
      if (!r.servicos) CartaoCuidar(filhos: [
        Chave('Bicicleta no sábado', 'No lugar do exercício, um passeio leve', ligada: r.bicicletaNoSabado, onMudou: (v) => ref.guardarRotina({'bike_sab': v})),
        Chave('Trabalho fora de casa', 'De segunda a sexta', ligada: r.fora, onMudou: (v) => ref.guardarRotina({'fora': v})),
      ]),
    ]);
  }
}

/// Os horários da pessoa, cada um com um toque.
class HorariosGuia extends ConsumerWidget {
  const HorariosGuia(this.r, {super.key});
  final Rotina r;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final k in r.ordem)
          CampoHora(rotulo: nomeDaHora[k]!, hora: DateTime(2000, 1, 1, 0, r.hora(k) % 1440), onMudou: (t) {
            final h = r.comHora(k, t.hour * 60 + t.minute);
            h == null ? avisar('Este horário encosta no outro. Mude o outro primeiro.') : ref.guardarRotina({'horas': h});
          }),
      ]);
}

/// Cada mascote avisa sobre o que ele cuida; dá para desligar um por um.
class AvisosGuiaTela extends ConsumerWidget {
  const AvisosGuiaTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), e = ref.watch(guiaProvider), pausa = ref.watch(extraProvider).valueOrNull?.titulo ?? '';
    final l = e == null ? const <AvisoGuia>[] : avisosDoDia(r, e.dia, e.passos);
    return TelaSimples('Avisos do meu guia', filhos: [
      GuiaFala(UnicornType.happy, l.isEmpty ? 'Nenhum aviso. Você abre o guia quando quiser.' : 'São ${l.length} no dia. Desligue o que cansar.',
          mais: 'Cada mascote avisa sobre o que ele cuida. Assim você sabe do que se trata só de olhar o rosto. O som é curto e igual para todos.'),
      CartaoCuidar(filhos: [Chave('Avisar na hora de cada coisa', 'Cada mascote avisa sobre o que ele cuida', ligada: r.avisa, onMudou: ref.ligarAvisosDoGuia)]),
      if (r.avisa) ...[
        CartaoCuidar(titulo: 'Sobre o que avisar', filhos: [
          Fichas({for (final t in tiposDeAviso.entries) if (t.key != 'reuniao' && (r.servicos ? !const {'chegada', 'conta', 'estudo'}.contains(t.key) : !const {'foco', 'casa'}.contains(t.key)) && (t.key != 'pausa' || pausa.isNotEmpty)) t.key: t.key == 'pausa' ? pausa : t.value},
              marcadas: [for (final k in tiposDeAviso.keys) if (!r.desligados.contains(k)) k],
              onTap: (k) => ref.guardarRotina({'off': r.desligados.contains(k) ? [for (final x in r.desligados) if (x != k) x] : [...r.desligados, k]})),
        ]),
        CartaoCuidar(titulo: 'Água', filhos: [
          Fichas(const {'60': 'A cada 1 hora', '90': 'A cada 1 hora e meia', '120': 'A cada 2 horas'}, marcadas: ['${r.agua}'], onTap: (k) => ref.guardarRotina({'agua': int.parse(k)})),
          const SizedBox(height: 8),
          Text('Para 2 horas antes de dormir. Se um médico limitou a sua água, vale o que o médico disse.', style: apoio),
        ]),
        if (l.isNotEmpty)
          CartaoCuidar(titulo: 'Como fica o dia', filhos: [
            for (final (i, a) in l.indexed) Linha('${horaDita(a.minuto)}  ${a.titulo}', traco: i > 0, texto: a.texto, inicio: RostoGuia(a.quem, tamanho: 38)),
          ]),
      ],
    ]);
  }
}
