import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/repetir_exames.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../core/providers/plano_alimentar_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../shell/abas_modulos.dart';
import '../jejum/navegacao.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/guia_fala.dart';
import '../pecas/raposa_tela.dart';
import 'ideia_comida.dart';
import 'navegacao.dart';
import 'plano/atalho_plano.dart';
import 'prato_dia.dart';
import 'refeicoes_hoje.dart';
import 'total_dia.dart';

/// A raposa: a frase do momento, do que importa mais para o que importa menos.
GuiaFala falaDaComida(MinhaComida m, String? aviso, Duration? jejum) {
  if (aviso != null) return raposaNa('hoje', texto: aviso, humor: UnicornMood.celebrate);
  if (jejum != null) return raposaNa('hoje', texto: 'Em jejum há ${horasMinutos(jejum)}. Quando for comer, eu te ajudo a começar leve.');
  if (m.fezForca) return raposaNa('hoje', texto: 'Você fez força hoje! Bora alimentar esse corpo.', humor: UnicornMood.celebrate);
  if (m.hoje.isEmpty) return raposaNa('hoje');
  final falta = [Grupo.fruta, Grupo.verde, Grupo.feijao, Grupo.proteina, Grupo.graos].where((g) => !m.gruposHoje.contains(g)).firstOrNull;
  return switch (falta) {
    Grupo.fruta => raposaNa('hoje', texto: 'Que tal uma fruta mais tarde? Seu dia ainda não teve nenhuma.'),
    Grupo.verde => raposaNa('hoje', texto: 'Uma verdura na próxima refeição deixa o prato mais colorido.'),
    Grupo.feijao => raposaNa('hoje', texto: 'Um feijãozinho hoje cairia bem.'),
    Grupo.proteina => raposaNa('hoje', texto: 'Algo como ovo, frango ou feijão completa bem o seu dia.'),
    Grupo.graos => raposaNa('hoje', texto: 'Falta algo que sustente: arroz, pão ou batata.'),
    null => raposaNa('hoje', texto: 'Seu dia teve de tudo. Que beleza de prato!', humor: UnicornMood.celebrate),
  };
}

/// Continuar a anamnese ou ver os exames.
class AtalhoExames extends ConsumerWidget {
  const AtalhoExames(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meio = m.eu.meio, x = m.exames, n = x.alvos.length;
    if (meio != null) {
      final faltam = 10 - meio;
      return Atalho('eu', 'Continuar de onde parou', '${faltam == 1 ? 'Falta 1 pergunta' : 'Faltam $faltam perguntas'} para a sugestão ficar com a sua cara', onTap: () {
        ref.read(perguntaProvider.notifier).state = (n: meio, so: false, fim: false);
        ref.irComida(TelaComida.perguntas);
      });
    }
    final e = x.ultimo, meses = m.lembreteExame;
    if (e != null && meses != null && !m.agora.isBefore(DateTime(e.data.year, e.data.month + meses))) {
      return Atalho('exame', 'Hora de repetir o exame?', 'O último foi em ${mesLongo(e.data)}. Quem decide é o médico; eu só lembro.', onTap: () => ref.irComida(TelaComida.exames));
    }
    final hora = meses == null ? m.repetir.naHora : const <Repetir>[];
    if (hora.isNotEmpty) {
      return Atalho('exame', 'Hora de repetir exame', '${junta([for (final x in hora) x.nome])}. Veja o motivo e fale com o médico.', onTap: () => ref.irComida(TelaComida.exameRepetir));
    }
    return Atalho(
        'exame',
        e == null ? 'Tem exame de sangue?' : 'Meus exames',
        e == null
            ? 'Abra o PDF e eu uso nas suas sugestões'
            : '${x.pausa.isNotEmpty ? 'Sugestões pelos exames em pausa' : n == 0 ? 'Nada para ajustar pela comida' : n == 1 ? 'Um ponto guiando as suas ideias' : '$n pontos guiando as suas ideias'} · ${mesLongo(e.data)}',
        onTap: () => ref.irComida(TelaComida.exames));
  }
}

class HojeComida extends ConsumerWidget {
  const HojeComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = ref.watch(meuJejumProvider), aviso = ref.watch(avisoComidaProvider);
    final ml = j?.agua(m.agora) ?? 0, meta = j?.metaAgua ?? 2000;
    void jejum(TelaJejum t) {
      ref.irJejum(t);
      ref.read(abaAlimentacaoProvider.notifier).state = 2;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida('Alimentação',
          onVoltar: () => Navigator.of(context).maybePop(),
          fim: Stack(alignment: Alignment.center, children: [
            SizedBox.square(dimension: 54, child: CircularProgressIndicator(value: (ml / meta).clamp(0, 1), strokeWidth: 4, color: CorCuidar.agua, backgroundColor: CorCuidar.aguaClara)),
            BotaoRedondo('garrafa', dica: 'Água: $ml de $meta ml', tamanho: 46, frente: CorCuidar.aguaFunda, onTap: () => jejum(TelaJejum.agua)),
          ])),
      PratoDoDia(m),
      TotalDoDia(m),
      if (j?.ativo == null)
        falaDaComida(m, aviso?.texto, null)
      else
        RelogioVivo(builder: (_, agora) => falaDaComida(m, aviso?.texto, agora.difference(j!.ativo!.inicio))),
      if (aviso != null && aviso.acabou.isNotEmpty) _Acabou(aviso.acabou),
      for (final c in m.casa.mesa) ConviteMesa(m, c),
      RefeicoesDeHoje(m),
      if (j != null && !j.fechado)
        RelogioVivo(builder: (_, agora) {
          final e = j.em(agora), ativo = j.ativo != null;
          return Atalho(
              ativo ? e.etapa.icone : 'ampulheta',
              ativo ? 'Em jejum há ${horasMinutos(e.passou)}' : 'Jejum: agora é hora de comer',
              ativo ? 'Seu plano vai até ${quando(j.ativo!.inicio.add(Duration(hours: (j.ativo!.meta ?? j.plano).round())), agora).toLowerCase()}' : 'Comece quando quiser',
              onTap: () => jejum(TelaJejum.jejum));
        }),
      AtalhoExames(m),
      IdeiaComida(m),
      if (ref.watch(meuPlanoProvider)?.pronto == true) const AtalhoPlano(),
      if (m.diaDeForca && !m.emJejum)
        Text('Hoje é dia de força em Exercícios. Coma pelo menos uma hora antes.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

class _Acabou extends ConsumerWidget {
  const _Acabou(this.itens);
  final List<String> itens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aviso = ref.read(avisoComidaProvider.notifier), casa = ref.watch(casaProvider).valueOrNull ?? const Casa({});
    return CartaoCuidar(titulo: 'Acabou algum destes?', filhos: [
      Text('Um toque e vai para a lista do mercado.', style: apoio),
      Fichas({for (final d in itens) d: casa.nome(d)}, marcadas: const [], onTap: (d) {
        aviso.state = (texto: 'Anotado: ${casa.nome(d)} foi para a lista do mercado.', acabou: [for (final x in itens) if (x != d) x]);
        tentar(() => ref.read(casaProvider.notifier).marcar({d: {'tem': false}}));
      }),
      LinkCuidar('Ainda tem tudo', onTap: () => aviso.state = null),
    ]);
  }
}
