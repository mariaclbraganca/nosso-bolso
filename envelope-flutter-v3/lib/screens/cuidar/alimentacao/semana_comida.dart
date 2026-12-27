import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../jejum/hoje_jejum.dart' show BarraProgresso;
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';
import 'plano/atalho_plano.dart';

const _metas = {'fruta': (Grupo.fruta, 'Uma fruta por dia'), 'verde': (Grupo.verde, 'Verdura ou legume todo dia'), 'feijao': (Grupo.feijao, 'Feijão na maioria dos dias')};

class SemanaComida extends ConsumerWidget {
  const SemanaComida(this.m, {super.key});
  final MinhaComida m;

  void _trocar(BuildContext context, WidgetRef ref) => abrirFolha(context, 'O que você quer trazer mais?', (c, _) => [
        for (final e in _metas.entries)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Opcao(e.value.$2, marcada: m.meta == e.key, onTap: () {
              Navigator.pop(c);
              mudarComida(ref, {'meta': e.key});
            }),
          ),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (grupo, nome) = _metas[m.meta]!;
    final n = m.diasCom(grupo), j = ref.watch(meuJejumProvider);
    final jejuns = j == null || j.fechado ? null : j.dias(m.agora).where((d) => d.registro != null).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Sua semana'),
      FalaCuidar.raposa(n >= 5 ? 'Olha que semana bonita. Isso é você cuidando de você.' : 'Eu olho a semana, não um prato só. Um dia diferente não muda nada.', humor: UnicornMood.love),
      const SizedBox(height: 10),
      const AtalhoPlano(),
      CartaoCuidar(titulo: 'Uma coisa por vez', filhos: [
        Text(nome, style: grande),
        const SizedBox(height: 8),
        BarraProgresso(n / 7, NBColors.verde),
        const SizedBox(height: 6),
        Text('$n de 7 dias. Conta o que entrou, nunca o que faltou.', style: apoio),
        BotaoLargo('Trocar', onTap: () => _trocar(context, ref)),
      ]),
      CartaoCuidar(titulo: 'O que apareceu no prato', filhos: [_Grade(m)]),
      CartaoCuidar(titulo: 'À mesa, juntos', filhos: [
        Text(m.juntos == 0 ? 'Nenhuma registrada ainda' : '${m.juntos} ${m.juntos == 1 ? 'refeição' : 'refeições'} nesta semana', style: grande),
        Text('Comer acompanhado, com calma e sem tela também é se alimentar bem.', style: apoio),
      ]),
      CartaoCuidar(titulo: 'Com o resto do seu cuidado', filhos: [
        Linha('Exercícios', traco: false, texto: m.fezForca ? 'Você treinou força hoje. A comida ajuda a recuperar.' : 'Nos dias de força, a ideia do dia leva proteína.'),
        if (jejuns != null) Linha('Jejum', texto: jejuns == 0 ? 'Nenhum nesta semana, e tudo bem.' : '$jejuns ${jejuns == 1 ? 'jejum' : 'jejuns'} na semana. O próximo prato já considera isso.'),
        if (j != null) Linha('Água', texto: '${j.agua(m.agora)} ml hoje, de ${j.metaAgua}'),
      ]),
    ]);
  }
}

class _Grade extends StatelessWidget {
  const _Grade(this.m);
  final MinhaComida m;

  @override
  Widget build(BuildContext context) {
    final porDia = [for (final d in m.semana) m.gruposDoDia(d)];
    return Column(children: [
      Row(children: [
        const SizedBox(width: 30),
        for (final (n, d) in m.semana.indexed)
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(n == 6 ? 'Hoje' : semanaCurta[diaDaSemana(d)], style: apoio.copyWith(fontWeight: n == 6 ? FontWeight.w700 : null)),
            ),
          ),
      ]),
      for (final g in Grupo.values)
        Semantics(
          label: '${g.nome}: ${porDia.where((x) => x.contains(g)).length} de 7 dias',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(left: 30), child: Text(g.nome, style: apoio)),
              Row(children: [
                SizedBox(width: 30, child: Align(alignment: Alignment.centerLeft, child: Icone(g.icone, tamanho: 22, cor: NBColors.verdeProfundo))),
                for (final x in porDia)
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: x.contains(g) ? NBColors.verde : NBColors.afundado),
                        child: x.contains(g) ? const Icone('ok', tamanho: 16, cor: Colors.white) : null,
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
    ]);
  }
}
