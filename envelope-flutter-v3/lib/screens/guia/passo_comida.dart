import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/alimentos.dart' show junta;
import '../../core/cuidar/plano_alimentar/em_casa.dart';
import '../../core/cuidar/plano_alimentar/trocas.dart';
import '../../core/providers/guia_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/alimentacao/navegacao.dart' show TelaComida, telaComidaProvider;
import '../cuidar/alimentacao/plano/linha_plano.dart' show medidaNoPlano;
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;

/// O que comer, quanto e como fazer. Tudo do plano alimentar da pessoa.
class PassoComida extends ConsumerWidget {
  const PassoComida(this.e, this.k, this.prato, {super.key});
  final EstadoGuia e;
  final String k;
  final PratoGuia prato;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (prato.semPlano) {
      return BotaoLargo('Fazer o meu plano alimentar', onTap: () {
        final c = ProviderScope.containerOf(context, listen: false); // esta tela fecha antes de a outra abrir
        abrirDestino(Destino.alimentacao);
        c.read(telaComidaProvider.notifier).state = TelaComida.planoInicio;
      });
    }
    final m = e.plano!, r = prato.receita, casa = m.m.casa.situacao;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (k == 'jantar') ...[
          Text('Quem faz o jantar hoje?', style: forte),
          Fichas(const {'pronto': 'Já está pronto', 'eu': 'Eu vou fazer'}, marcadas: [e.d.jantar], onTap: (v) => ref.mudarGuia((d) => d.mudar('jantar', d.jantar == v ? '' : v))),
        ],
        if (!prato.perguntar) ...[
          if (k == 'jantar') const SizedBox(height: 12),
          Text('Do seu plano alimentar', style: apoio),
          for (final (i, x) in prato.linhas.indexed)
            Linha(trocas[x.comida]!.nome,
                traco: i > 0,
                texto: '${m.rascunho ? 'a quantidade quem diz é o profissional' : medidaNoPlano(m, x.comida, x.porcoes)}${!prato.vemPronto && emCasa(x.comida, casa) == EmCasa.acabou ? '. Acabou em casa' : ''}'),
          if (prato.vemPronto) Text('Se não tiver algum item, sirva o que tem. Está tudo bem.', style: apoio),
          if (r != null) ...[
            const SizedBox(height: 12),
            Text('Como fazer: ${r.nome}', style: forte),
            Text('${r.minutos} minutos. Use as quantidades de cima.', style: apoio),
            if (foraDoPlano(r, prato.linhas) case final x when x.isNotEmpty) Text('Ela usa ${junta(x)} no lugar de algo do plano.', style: apoio),
            const SizedBox(height: 4),
            for (final (i, t) in r.passos.indexed) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${i + 1}. $t', style: NBText.corpo)),
            if (prato.receitas.length > 1)
              BotaoLargo('Não tenho isso. Mostrar outra', onTap: () {
                final volta = ref.mudarGuia((d) => d.trocar(k, 1)), novo = ref.read(guiaProvider)!.pratos[k]?.receita;
                avisar(novo == null ? 'Troquei.' : 'Troquei por: ${novo.nome[0].toLowerCase()}${novo.nome.substring(1)}.', desfazer: volta);
              }),
          ],
        ],
      ]),
    );
  }
}
