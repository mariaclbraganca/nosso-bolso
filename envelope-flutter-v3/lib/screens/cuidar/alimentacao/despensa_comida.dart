import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/cardapio.dart';
import '../../../core/cuidar/cardapio_textos.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../../compras/despensa_screen.dart';
import '../jejum/folhas_dia.dart' show grade3;
import '../pecas/folha.dart';
import '../pecas/icone.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'entradas_comida.dart';
import 'ideia_comida.dart';
import 'navegacao.dart';

class DespensaComida extends ConsumerWidget {
  const DespensaComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final casa = m.casa, falta = casa.faltando, prontas = m.ideias, sei = casa.itens.length + falta.length;
    final n = m.caderno.length, h = m.caderno.where((r) => quandoFazer(m.momento, r).quando == Quando.hoje).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Despensa'),
      sei == 0
          ? const FalaCuidar.raposa('Me conta o que tem aí? Com isso eu penso na próxima refeição.')
          : falta.length > 4
              ? const FalaCuidar.raposa('Está quase vazia. A lista do mercado já está pronta.')
              : FalaCuidar.raposa('Com o que tem aqui dá para fazer ${prontas.length} ${prontas.length == 1 ? 'refeição' : 'refeições'}.', humor: UnicornMood.celebrate),
      const SizedBox(height: 10),
      Atalho('livro', 'Nossas receitas', n == 0 ? 'Guarde aqui as que vocês criam' : '$n no caderno${h == 0 ? '' : ' · ${h == 1 ? 'uma dá' : '$h dão'} para fazer hoje'}',
          onTap: () => ref.irComida(TelaComida.receitas)),
      CartaoCuidar(titulo: 'O que tem em casa', filhos: [
        Text(sei == 0 ? 'Toque no que tem.' : 'Toque no que acabou ou no que chegou.', style: apoio),
        const SizedBox(height: 10),
        grade3([
          for (final e in itensDespensa.entries)
            _Item(e.value, tem: casa.tem(e.key), duvida: casa.duvida(e.key), onTap: () {
              ref.read(trocaIdeiaProvider.notifier).state = 0;
              tentar(() => ref.read(casaProvider.notifier).marcar({e.key: casa.tem(e.key) != true}));
            }),
        ], colunas: 2),
      ]),
      CartaoCuidar(titulo: 'Lista do mercado', filhos: [
        if (falta.isEmpty)
          Text('Nada faltando.', style: NBText.corpo)
        else ...[
          Text(junta([for (final d in falta) itensDespensa[d]!]), style: NBText.corpo),
          Text('Já está em Finanças, na lista do mercado.', style: apoio),
          BotaoLargo('Abrir a lista', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DespensaScreen()))),
        ],
      ]),
      CartaoCuidar(titulo: 'Encher a despensa', filhos: [
        Text('O cupom que você lê em Finanças já traz tudo para cá.', style: apoio),
        BotaoLargo('Fotografar a compra ou a geladeira', onTap: () => fotografarCompra(context, ref)),
      ]),
      CartaoCuidar(titulo: 'Dá para fazer agora', filhos: [
        if (prontas.isEmpty) Text('Por enquanto, nada só com o que está marcado em casa.', style: NBText.corpo),
        for (final (k, Receita r) in prontas.indexed)
          Linha(r.nome, traco: k > 0, texto: 'Cerca de ${r.minutos} minutos', fim: const Icone('vai', cor: NBColors.tintaSuave), onTap: () => verReceita(context, ref, m, r)),
      ]),
    ]);
  }
}

class _Item extends StatelessWidget {
  const _Item(this.nome, {required this.tem, required this.duvida, required this.onTap});
  final String nome;
  final bool? tem;
  final bool duvida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opcao(
      tem == false
          ? '$nome\nacabou'
          : duvida
              ? '$nome\nainda tem?'
              : nome,
      marcada: tem == true,
      onTap: onTap);
}

/// A foto completa o que o cupom não traz; a pessoa confere antes.
Future<void> fotografarCompra(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final f = await pedirFoto(context, ref, 'Fotografar a compra', 'A foto da geladeira ou das sacolas passa pela inteligência artificial do Google. Você confere antes de entrar.');
  if (f == null || !context.mounted) return;
  final aparelho = ref.read(aparelhoProvider), api = ref.read(cuidarApiProvider);
  final leitura = () async {
    try {
      final r = await api.lerFoto('compra', await aparelho.ler(f), tipoDaFoto(f));
      return r['leu'] == true ? {for (final k in r['itens'] as List) '$k'} : <String>{};
    } catch (_) {
      return <String>{};
    } finally {
      aparelho.apagar(f);
    }
  }();
  Set<String>? achei;
  final sim = await abrirFolha<Set<String>>(context, 'O que chegou?', (c, mudar) {
    if (achei == null) {
      leitura.then((v) {
        if (c.mounted) mudar(() => achei = v);
      });
      return [Text('Olhando a foto...', style: NBText.corpo), const SizedBox(height: 14), const LinearProgressIndicator(color: NBColors.verde)];
    }
    final a = achei!;
    return [
      Text(a.isEmpty ? 'Não reconheci nada nesta foto. Marque você mesmo.' : 'Confira e ajuste antes de entrar.', style: NBText.corpo),
      Fichas(itensDespensa, marcadas: a, onTap: (k) => mudar(() => a.contains(k) ? a.remove(k) : a.add(k))),
      BotaoLargo('Pôr na despensa', tipo: TipoBotao.principal, onTap: a.isEmpty ? null : () => Navigator.pop(c, a)),
      BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
    ];
  });
  if (sim == null) return;
  if (await tentar(() => ref.read(casaProvider.notifier).marcar({for (final k in sim) k: true}))) avisar('Despensa atualizada.');
}
