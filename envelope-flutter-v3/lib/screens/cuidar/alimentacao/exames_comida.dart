import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'exames_acoes.dart';
import 'navegacao.dart';

class SeloExame extends StatelessWidget {
  const SeloExame(this.estado, {super.key});
  final Estado estado;

  @override
  Widget build(BuildContext context) {
    final ok = estado == Estado.ok, cor = ok ? NBColors.verdeProfundo : NBColors.ambarTexto;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: ok ? NBColors.verdeClaro : NBColors.ambarClaro, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icone(estado.icone, tamanho: 16, cor: cor),
        const SizedBox(width: 6),
        Flexible(child: Text(estado.texto, style: NBText.rotulo.copyWith(fontSize: 13.5, color: cor))),
      ]),
    );
  }
}

class ExamesComida extends ConsumerWidget {
  const ExamesComida(this.m, {super.key});
  final MinhaComida m;

  Widget _bloco(WidgetRef ref, String titulo, String apoioTexto, List<String> l) => l.isEmpty
      ? const SizedBox.shrink()
      : CartaoCuidar(titulo: titulo, filhos: [
          Text(apoioTexto, style: apoio),
          const SizedBox(height: 6),
          for (final (k, x) in l.indexed)
            DecoratedBox(
              decoration: BoxDecoration(border: k == 0 ? null : const Border(top: BorderSide(color: NBColors.linha))),
              child: InkWell(
                onTap: () {
                  ref.read(marcadorProvider.notifier).state = x;
                  ref.irComida(TelaComida.exameDetalhe);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(marcadores[x]!.nome, style: forte),
                        SeloExame(m.exames.ultimo!.itens[x]!.estado),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(numero(m.exames.ultimo!.itens[x]!.valor), style: NBText.secao),
                      Text(marcadores[x]!.unidade, style: apoio),
                    ]),
                    const SizedBox(width: 6),
                    const Icone('vai', cor: NBColors.tintaSuave),
                  ]),
                ),
              ),
            ),
        ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = m.exames, e = x.ultimo;
    if (e == null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Meus exames', para: TelaComida.meu),
        const FalaCuidar.raposa('Traga o exame que você já tem. Eu leio, você confere, e a sua sugestão muda.', humor: UnicornMood.love),
        const SizedBox(height: 10),
        const EntradasExame(),
        CartaoCuidar(titulo: 'Como eu cuido disso', filhos: [
          for (final (k, (icone, t, s)) in const [
            ('escudo', 'A leitura acontece no seu celular', 'O arquivo não sai dele. Nome e documento não são guardados, só os números.'),
            ('eu', 'Só você vê', 'Ninguém da família enxerga seus exames, nem o motivo de uma sugestão.'),
            ('livro', 'Não é diagnóstico', 'Comparo com a referência do próprio laudo. Quem interpreta é o médico.'),
          ].indexed)
            Linha(t, texto: s, inicio: Quadro(icone), traco: k > 0),
        ]),
      ]);
    }
    final alvos = x.alvos, n = alvos.length, lembrete = m.lembreteExame;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida('Meus exames',
          para: TelaComida.meu, fim: BotaoRedondo('mais', dica: 'Novo exame', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => novoExame(context, ref))),
      Text('Exame de ${mesLongo(e.data)}${x.lista.length > 1 ? ' · ${x.lista.length} exames guardados' : ''}', style: apoio),
      FalaCuidar.raposa(
          x.pausa.isNotEmpty
              ? x.pausa
              : x.lista.length > 1
                  ? x.resumo
                  : n == 0
                      ? 'Nada fora do lugar que a comida precise ajudar.${x.paraMedico.isEmpty ? ' Que bom!' : ' Mas tem algo para mostrar ao médico.'}'
                      : 'Achei ${n == 1 ? 'um ponto' : '$n pontos'} em que a comida ajuda. Já estou usando nas suas ideias.',
          humor: UnicornMood.love),
      const SizedBox(height: 10),
      _bloco(ref, 'Leve ao médico', 'Aqui a comida não resolve sozinha.', x.paraMedico),
      _bloco(ref, 'A comida pode ajudar', 'Vale mostrar ao médico também.', alvos),
      _bloco(ref, 'Dentro da referência', 'Nada para mudar agora.', x.emOrdem),
      CartaoCuidar(titulo: 'Próximo passo', filhos: [
        BotaoLargo('Resumo para a consulta', tipo: TipoBotao.principal, onTap: () => resumoConsulta(context, m)),
        BotaoLargo('Quando repetir', onTap: () => quandoRepetir(context, ref, m)),
        if (lembrete != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Lembrete em ${mesLongo(DateTime(e.data.year, e.data.month + lembrete))}.', textAlign: TextAlign.center, style: apoio),
          ),
        BotaoLargo('Exames guardados', onTap: () => examesGuardados(context, ref)),
      ]),
    ]);
  }
}
