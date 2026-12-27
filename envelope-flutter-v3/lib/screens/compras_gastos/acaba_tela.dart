import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/compras_gastos_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar, mensagemErro;
import 'incluir_produto.dart';

/// Guarda, avisa e deixa desfazer.
Future<bool> guardarProduto(WidgetRef ref, Produto antes, Produto novo, String texto) async {
  final n = ref.read(reposicaoProvider.notifier);
  try {
    await n.guardar(novo);
    avisar(texto, desfazer: () => n.guardar(antes));
    return true;
  } catch (e) {
    avisar('Não consegui salvar. ${mensagemErro(e)}', erro: true);
    return false;
  }
}

String _dm(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
String dias(int n) => n == 1 ? '1 dia' : '$n dias';

class AcabaTela extends ConsumerStatefulWidget {
  const AcabaTela({super.key});

  @override
  ConsumerState<AcabaTela> createState() => _AcabaTelaState();
}

class _AcabaTelaState extends ConsumerState<AcabaTela> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => mounted ? ref.read(reposicaoProvider.notifier).atualizar() : null);
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(reposicaoProvider), todos = estado.valueOrNull, hoje = DateTime.now();
    if (todos == null) {
      return TelaSimples('O que acaba e a gente repõe', filhos: [
        if (estado.hasError) ...[
          const GuiaFala(UnicornType.astrix, 'Não consegui ver as compras agora. Confira a internet.'),
          BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () => ref.invalidate(reposicaoProvider)),
        ] else
          const SizedBox(height: 240, child: UnicornCarregando(texto: 'Olhando os cupons…')),
      ]);
    }
    final l = [for (final p in todos) if (!p.semNoticia(hoje)) p]..sort((a, b) => a.restam(hoje)!.compareTo(b.restam(hoje)!));
    final duvida = todos.where((p) => p.perguntar(hoje)).firstOrNull, resto = [for (final p in todos) if (p.semNoticia(hoje) && p != duvida) p];
    final logo = l.where((p) => p.restam(hoje)! <= 7 && !p.naLista).firstOrNull, r = logo?.restam(hoje) ?? 0;
    return TelaSimples('O que acaba e a gente repõe', filhos: [
      GuiaFala(
          UnicornType.astrix,
          logo != null
              ? '${logo.nome} ${r > 0 ? 'acaba em uns ${dias(r)}' : 'já deve ter acabado'}. Quer pôr na lista?'
              : l.isEmpty
                  ? 'Ainda estou aprendendo quanto cada coisa dura aí. Leia os cupons ou inclua um produto.'
                  : 'Nada acaba nesta semana.',
          mais: 'Eu olho a quantidade e os dias entre uma compra e outra. O preço sozinho engana: o mesmo produto pode ter subido. A barra vai diminuindo até acabar.'),
      if (duvida != null) PerguntaDura(duvida, key: ValueKey(duvida.chave)),
      for (final p in l) _Cartao(p, hoje),
      if (resto.isNotEmpty)
        CartaoCuidar(titulo: 'Ainda não sei quando acaba', filhos: [
          Text('Compraram de novo sem cupom? Toque em “Comprei”. Assim eu aprendo quanto dura.', style: apoio),
          for (final p in resto)
            Linha(p.nome, texto: 'Última compra que eu vi: há ${dias(p.ha(hoje))}', fim: TextButton(onPressed: () => guardarProduto(ref, p, p.comprei(hoje), '${p.nome}: anotei a compra de hoje.'), child: const Text('Comprei'))),
        ]),
      BotaoLargo('Incluir um produto', onTap: () => abrirTela(context, const IncluirProdutoTela())),
      const Nota('Só vejo as compras com cupom lido. Comida continua na Despensa.'),
    ]);
  }
}

class _Cartao extends ConsumerWidget {
  const _Cartao(this.p, this.hoje);
  final Produto p;
  final DateTime hoje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = p.restam(hoje)!, u = p.ultima!, ha = p.ha(hoje), n = p.compras.length;
    final compra = [if (p.quantia.isNotEmpty) p.quantia, if (u.valor > 0) 'por ${brl(u.valor)}'].join(' '), quando = ha == 0 ? 'hoje' : 'há ${dias(ha)}';
    void vai(Produto novo, String texto) => guardarProduto(ref, p, novo, texto);
    return CartaoCuidar(titulo: p.nome, filhos: [
      Text(r > 0 ? 'Acaba perto de ${_dm(hoje.add(Duration(days: r)))}' : 'Já deve ter acabado', style: forte),
      const SizedBox(height: 8),
      Semantics(
        label: 'Restam ${dias(r.clamp(0, 9999))} de ${p.dura}',
        child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: (r / p.dura!).clamp(0, 1).toDouble(), minHeight: 12, color: r <= 7 ? NBColors.ambar : NBColors.verde, backgroundColor: NBColors.linha)),
      ),
      const SizedBox(height: 8),
      Text(
          '${compra.isEmpty ? 'Comprado $quando' : '$compra, $quando'}. Dura uns ${dias(p.dura!)}. ${p.dito != null && p.dito! > 0 ? 'Foi o que vocês me disseram.' : 'Aprendi com $n compras.'}',
          style: apoio),
      Wrap(spacing: 8, runSpacing: 8, children: [
        const SizedBox(width: double.infinity),
        if (r > 0) Ficha('Já acabou', onTap: () => vai(p.acabou(hoje), ha > 0 ? 'Aprendi: dura ${dias(ha)}. Já está na lista.' : 'Já está na lista do mercado.')) else Ficha('Comprei', onTap: () => vai(p.comprei(hoje), 'Anotei a compra de hoje.')),
        Ficha('Ainda tem', onTap: () => vai(p.aindaTem(hoje), 'Certo. Contei mais 7 dias.')),
        Ficha(p.naLista ? 'Está na lista' : 'Pôr na lista', marcada: p.naLista, onTap: () => vai(p.lista(!p.naLista, hoje), p.naLista ? 'Saiu da lista do mercado.' : 'Está na lista do mercado.')),
      ]),
      LinkCuidar('Não acompanhar este produto', onTap: () => vai(p.semAcompanhar(hoje), '${p.nome} saiu daqui.')),
    ]);
  }
}
