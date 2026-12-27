import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/desafios.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/folha.dart' show abrirFolha;
import '../pecas/tela_simples.dart';
import 'desafios_tela.dart';
import 'foto_desafio.dart' show FotoMural;

/// A foto de um post, baixada uma vez por abertura do mural.
final fotoDoMuralProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, chave) async => Uint8List.fromList(await ref.watch(cuidarApiProvider).fotoDoMural(chave)));

/// O que a casa quis mostrar. Sem contagem e sem lista de quem fez mais.
class MuralTela extends ConsumerWidget {
  const MuralTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ref.watch(muralProvider), posts = l.valueOrNull ?? const [];
    return TelaSimples('Mural da família', filhos: [
      GuiaFala(UnicornType.sweet, posts.isEmpty ? 'Ainda está vazio. A primeira foto pode ser sua.' : 'Olha o que a casa anda conquistando.', humor: UnicornMood.love,
          mais: 'Não tem contagem de curtidas nem lista de quem fez mais. Tem só um carinho, que chega para a pessoa. Quem pôs a foto pode tirar quando quiser.'),
      BotaoLargo('Escolher um desafio', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const DesafiosTela())),
      const SizedBox(height: 14),
      if (l.isLoading && !l.hasValue) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (l.hasError && !l.hasValue)
        CartaoCuidar(filhos: [
          Text('Não consegui abrir o mural agora.', style: NBText.corpo),
          BotaoLargo('Tentar de novo', onTap: () => ref.invalidate(muralProvider)),
        ]),
      for (final p in posts) _Post(p, key: ValueKey(p['chave'])),
      const Nota('Só quem é da casa vê. Cada foto some do mural depois de 30 dias. A sua continua com você.'),
    ]);
  }
}

class _Post extends ConsumerWidget {
  const _Post(this.p, {super.key});
  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meu = p['meu'] == true, chave = '${p['chave']}', em = DateTime.tryParse('${p['em']}')?.toLocal() ?? DateTime.now(), meuCarinho = p['carinho'] as int?;
    final nome = nomeNoMural('${p['desafio']}'), recebidos = [for (final c in (p['carinhos'] as List?) ?? const []) (c as Map)];
    return CartaoCuidar(titulo: meu ? 'Você' : '${p['nome']}', filhos: [
      Text('${quandoFoi(em, DateTime.now())}. $nome', style: apoio),
      const SizedBox(height: 10),
      if (p['foto'] == true)
        ref.watch(fotoDoMuralProvider(chave)).when(
              data: (b) => FotoMural(b, nome: 'Foto de $nome'),
              loading: () => const SizedBox(height: 160, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => LinkCuidar('A foto não abriu. Tentar de novo', onTap: () => ref.invalidate(fotoDoMuralProvider(chave))),
            ),
      const SizedBox(height: 10),
      Text('${p['texto']}', style: NBText.corpo.copyWith(fontSize: 19)),
      if (meu) ...[
        for (final c in recebidos)
          if (c['f'] case final int f when f >= 0 && f < carinhos.length) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${c['nome']}: ${carinhos[f]}', style: forte.copyWith(color: NBColors.verde))),
        BotaoLargo('Tirar do mural', onTap: () => _tirar(context, ref, chave)),
      ] else
        Fichas({for (final (i, t) in carinhos.indexed) '$i': t}, marcadas: ['$meuCarinho'], onTap: (k) async {
          final novo = '$meuCarinho' == k ? null : int.parse(k);
          if (await tentar(() => ref.mandarCarinho(chave, novo)) && novo != null) avisar('Enviado para ${p['nome']}.');
        }),
    ]);
  }

  /// A foto sai do servidor: por isso pergunta antes, em vez de desfazer.
  Future<void> _tirar(BuildContext context, WidgetRef ref, String chave) async {
    final sim = await abrirFolha<bool>(context, 'Tirar do mural?', (c, _) => [
          Text('Some do mural de todos. A sua foto continua com você.', style: NBText.corpo),
          BotaoLargo('Tirar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, true)),
          BotaoLargo('Deixar no mural', onTap: () => Navigator.pop(c)),
        ]);
    if (sim == true && await tentar(() => ref.tirarDoMural(chave))) avisar('Saiu do mural de todos.');
  }
}
