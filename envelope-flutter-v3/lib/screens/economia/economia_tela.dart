import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/casa_provider.dart';
import '../../core/providers/economia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../compras/despensa_screen.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../meta_gasto/meta_escolher.dart';
import '../sheets/comum.dart' show avisar, mensagemErro;
import 'preco_tela.dart';

/// Economia no mercado. Fica em Finanças: em Alimentação não aparece dinheiro.
class EconomiaTela extends StatelessWidget {
  const EconomiaTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Economia no mercado', filhos: [
        const GuiaFala(UnicornType.astrix, 'Eu lembro dos preços que vocês já pagaram. O que você quer fazer?',
            mais: 'Aqui você faz uma destas coisas. Vai ao mercado? Olhe primeiro o que vai acabar. Está na frente da prateleira? Compare o preço. Quer saber se está economizando? Toque no terceiro botão.'),
        BotaoGrande('Ver o que vai acabar', 'Para comprar só o que precisa', icone: 'relogio', onTap: () => abrirTela(context, const OQueAcabaTela())),
        BotaoGrande('Saber se o preço está bom', 'Quando estiver no mercado', icone: 'etiqueta', onTap: () => abrirTela(context, const QualProdutoTela())),
        BotaoGrande('Ver quanto economizamos', 'Resumo deste mês', icone: 'cofre', onTap: () => abrirTela(context, const QuantoEconomizamosTela())),
        BotaoGrande('Abrir a lista do mercado', 'O que já está para comprar', icone: 'lista', onTap: () => abrirTela(context, const DespensaScreen())),
      ]);
}

class OQueAcabaTela extends ConsumerWidget {
  const OQueAcabaTela({super.key});

  Future<void> _levar(WidgetRef ref, Acaba a) async {
    try {
      await ref.read(casaProvider.notifier).marcar({a.chave: {'levar': !a.levar}});
      avisar(a.levar ? '${a.nome} saiu da lista do mercado.' : '${a.nome} está na lista do mercado.');
    } catch (e) {
      avisar('Não consegui salvar. ${mensagemErro(e)}', erro: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = ref.watch(casaProvider).valueOrNull;
    if (casa == null) return const TelaSimples('O que vai acabar', filhos: [SizedBox(height: 240, child: UnicornCarregando(texto: 'Olhando a despensa…'))]);
    final l = oQueAcaba(casa, DateTime.now());
    return TelaSimples('O que vai acabar', filhos: [
      GuiaFala(UnicornType.astrix, l.isEmpty ? 'Ainda estou aprendendo quanto cada alimento dura aí. Preciso de dois cupons com o mesmo produto.' : 'Toque no que quiser levar para a lista do mercado.',
          mais: 'Eu olho a data da última compra e quanto tempo o alimento costuma durar na sua casa. O que acaba primeiro fica em cima. Toque em “Pôr na lista” para não esquecer.'),
      if (l.isNotEmpty)
        CartaoCuidar(filhos: [
          for (final (i, a) in l.indexed)
            Linha(a.nome, texto: quandoAcaba(a.dias), traco: i > 0, fim: TextButton(onPressed: () => _levar(ref, a), child: Text(a.levar ? 'Tirar da lista' : 'Pôr na lista'))),
        ]),
      const Nota('Os dias vêm do que a sua casa costuma gastar. Se um alimento acabar antes, toque em “Acabou” na Despensa e eu aprendo.'),
      BotaoLargo('Ver a lista do mercado', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const DespensaScreen())),
      BotaoLargo('Saber se o preço está bom', onTap: () => abrirTela(context, const QualProdutoTela())),
    ]);
  }
}

class QuantoEconomizamosTela extends ConsumerWidget {
  const QuantoEconomizamosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Quanto economizamos', filhos: [
        ComPrecos((p) {
          if (p.mes.isEmpty) {
            return const [GuiaFala(UnicornType.astrix, 'Neste mês ainda não há compra que eu possa comparar. Leia os cupons do mercado e eu faço a conta.')];
          }
          final menos = p.economia >= 0;
          return [
            const GuiaFala(UnicornType.astrix, 'Compare o que vocês pagaram com o preço de costume.',
                mais: 'Eu comparo o preço que vocês pagaram neste mês com o preço que costumam pagar. “Menos” quer dizer que saiu mais barato. “Mais” quer dizer que saiu mais caro.'),
            CartaoCuidar(cor: menos ? NBColors.verdeClaro : NBColors.ambarClaro, filhos: [
              Text(menos ? 'Economia no mês, até agora' : 'As compras do mês saíram mais caras', style: NBText.corpo),
              Text(brl(p.economia.abs()), style: NBText.saldo.copyWith(fontSize: 36)),
              if (!menos) Text('Preço sobe, e isso não é culpa de vocês.', style: apoio),
            ]),
            CartaoCuidar(filhos: [
              for (final (i, t) in p.mes.indexed)
                Linha(t.nome,
                    texto: 'Pagaram ${brl(t.pagou)}. O costume é ${brl(t.costume)}.',
                    traco: i > 0,
                    fim: Text('${t.pagou > t.costume ? 'Mais' : 'Menos'}\n${brl((t.pagou - t.costume).abs())}',
                        textAlign: TextAlign.end, style: forte.copyWith(color: t.pagou > t.costume ? NBColors.estouro : NBColors.verde))),
            ]),
            const Nota('Mostro também o que saiu mais caro, para a conta ser verdadeira. Só entram compras com cupom lido.'),
          ];
        }),
        BotaoLargo('Usar isso em uma meta de gasto', onTap: () => abrirTela(context, const EscolherGastoTela())),
      ]);
}
