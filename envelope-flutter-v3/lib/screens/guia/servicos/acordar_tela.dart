import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/guia_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;

/// 15 minutos por semana, mexendo no acordar e no deitar juntos.
class AcordarTela extends ConsumerWidget {
  const AcordarTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), e = ref.watch(guiaProvider), a = r.hora('acorda'), dorme = a + 1440 - 450;
    final comeco = ((r.m['acorda_ini'] as num?)?.toInt() ?? a) < a ? a : (r.m['acorda_ini'] as num?)?.toInt() ?? a, chegou = a <= metaDeAcordar;
    void muda(int novo, String fala) {
      final h = r.comHora('acorda', novo), antes = r.comHora('acorda', a), c = ref.read(cuidarProvider.notifier);
      if (h == null) return;
      ref.guardarRotina({'horas': h, 'acorda_ini': comeco});
      avisar(fala, desfazer: () => c.guardarSecao('rotina', {'horas': antes}));
    }

    return TelaSimples('Acordar às ${horaDita(metaDeAcordar)}', filhos: [
      GuiaFala(UnicornType.rabbit, chegou ? 'Você chegou na sua meta. Agora é só manter.' : 'Todo dia no mesmo horário. A gente adianta $passoDoSono minutos por semana.',
          mais: 'O horário fixo ajuda o corpo. Mas dormir pouco todo dia tira o foco. Por isso mexemos em acordar e deitar juntos, devagar.'),
      CartaoCuidar(titulo: 'Nesta semana, acordar às', filhos: [
        Text(horaDita(a), style: NBText.saldo.copyWith(fontSize: 40)),
        Text('Para dormir 7 horas e meia, deite por volta das ${horaDita(dorme)}.', style: NBText.corpo),
        if (r.hora('deita') != dorme && r.comHora('deita', dorme) != null)
          BotaoLargo('Pôr ${horaDita(dorme)} como hora de deitar', onTap: () {
            final antes = r.comHora('deita', r.hora('deita')), c = ref.read(cuidarProvider.notifier);
            ref.guardarRotina({'horas': r.comHora('deita', dorme)});
            avisar('Certo. A sua noite mudou.', desfazer: () => c.guardarSecao('rotina', {'horas': antes}));
          }),
      ]),
      if (comeco > metaDeAcordar)
        CartaoCuidar(titulo: 'O caminho', filhos: [
          for (var m = comeco, i = 0; m >= metaDeAcordar; m -= passoDoSono, i++)
            Linha('Semana ${i + 1}: ${horaDita(m)}', traco: i > 0, texto: m == a ? 'Você está aqui' : null, fim: m > a ? const Icone('ok', cor: NBColors.verde) : null),
        ]),
      if (!chegou) BotaoLargo('Consegui nesta semana', tipo: TipoBotao.principal, onTap: () => muda(a - passoDoSono < metaDeAcordar ? metaDeAcordar : a - passoDoSono, 'Próxima semana: ${horaDita(a - passoDoSono < metaDeAcordar ? metaDeAcordar : a - passoDoSono)}.')),
      if (a < comeco) BotaoLargo('Voltar $passoDoSono minutos', onTap: () => muda(a + passoDoSono, 'Certo. Mais uma semana às ${horaDita(a + passoDoSono)}.')),
      const SizedBox(height: 14),
      if (e != null)
        CartaoCuidar(titulo: 'Dormi tarde. E agora?', cor: NBColors.ambarClaro, filhos: [
          Text('Acorde no horário mesmo assim. Eu ponho um descanso de 20 minutos depois do almoço e deixo o dia mais leve.', style: NBText.corpo),
          BotaoLargo(e.d.dormiuTarde ? 'Voltar ao dia normal' : 'Dormi tarde hoje', onTap: () => ref.mudarGuia((d) => d.mudar('dormi_tarde', !e.d.dormiuTarde).mudar('leve', !e.d.dormiuTarde))),
        ]),
      const Nota('A maioria dos adultos precisa de 7 horas de sono ou mais. Acordar cedo só dá certo se a noite acompanhar.'),
    ]);
  }
}
