import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/despensa/compra.dart';
import '../../../../core/cuidar/exames.dart' show mesLongo;
import '../../../../core/providers/ajuda_provider.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../../ui/unicorn/unicorn.dart';
import '../../pecas/folha.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../guardar_comida.dart' show mudarComida;
import '../ideia_comida.dart' show Passador;
import 'acoes_despensa.dart';
import 'comer.dart';
import 'guia.dart';

/// O que acabou e quanto comprar para os dias escolhidos.
class ListaDoMercado extends ConsumerStatefulWidget {
  const ListaDoMercado(this.m, {super.key});
  final MinhaComida m;

  @override
  ConsumerState<ListaDoMercado> createState() => _ListaDoMercadoState();
}

class _ListaDoMercadoState extends ConsumerState<ListaDoMercado> {
  var _mudando = false;

  void _dias(int n) => mudarComida(ref, {'dias_compra': n});

  void _quantidade(Compra c, int n) {
    final cozinha = ref.read(cozinhaProvider), q = {...cozinha.quantidades, c.chave: n};
    if (n == c.sugerido) q.remove(c.chave);
    ref.read(cozinhaProvider.notifier).mudar(cozinha.copia(quantidades: q));
  }

  void _comprei(Compra c, String nome) {
    marcarAlimentos(ref, {c.chave: {'tem': true, 'quanto': c.total}}, '$nome: guardado em casa.');
    _quantidade(c, c.sugerido);
  }

  @override
  Widget build(BuildContext context) {
    final casa = widget.m.casa, dias = widget.m.diasDaCompra, mudou = ref.watch(cozinhaProvider).quantidades;
    final lista = [for (final l in casa.porGrupo.values) for (final k in l) if (casa.tem(k) == false || casa.levar(k)) casa.compra(k, dias, mudou: mudou[k])];
    if (lista.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoDespensa('Lista do mercado'),
        const GuiaRaposa('Não falta nada. Está tudo em casa.', feliz: true),
        BotaoLargo('Ver o que comer agora', tipo: TipoBotao.principal, onTap: () => verOQueComer(ref)),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Lista do mercado'),
      GuiaRaposa('Esta é a compra para ${diasTexto(dias)}. O número verde é quanto comprar.'),
      CartaoCuidar(titulo: 'Comprar para quantos dias?', filhos: [
        Fichas(const {'7': '7 dias', '15': '15 dias', '30': '30 dias'}, marcadas: ['$dias'], onTap: (d) => _dias(int.parse(d))),
        const SizedBox(height: 12),
        Passador(diasTexto(dias), menos: dias > 1 ? () => _dias(dias - 1) : null, mais: dias < 60 ? () => _dias(dias + 1) : null),
        const SizedBox(height: 10),
        Text(casa.pessoas == 1 ? 'A conta é para você.' : 'A conta é para as ${casa.pessoas} pessoas da casa.', style: apoio),
      ]),
      CartaoCuidar(titulo: 'O que comprar', filhos: [
        for (final c in lista) _Item(c, casa.nome(c.chave), mudando: _mudando, onComprei: () => _comprei(c, casa.nome(c.chave)), onQuantidade: (n) => _quantidade(c, n)),
        _mudando
            ? BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () => setState(() => _mudando = false))
            : LinkCuidar('Mudar as quantidades', onTap: () => setState(() => _mudando = true)),
      ]),
    ]);
  }
}

class _Item extends ConsumerWidget {
  const _Item(this.c, this.nome, {required this.mudando, required this.onComprei, required this.onQuantidade});
  final Compra c;
  final String nome;
  final bool mudando;
  final VoidCallback onComprei;
  final ValueChanged<int> onQuantidade;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NBColors.linha))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nome, style: forte),
                Text(c.texto(c.n), style: forte.copyWith(fontSize: 19, color: NBColors.verde)),
              ]),
            ),
            const SizedBox(width: 8),
            if (mudando) ...[
              BotaoRedondo('menos', dica: 'Menos $nome', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: c.n > 1 ? () => onQuantidade(c.n - 1) : null),
              const SizedBox(width: 8),
              BotaoRedondo('mais', dica: 'Mais $nome', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => onQuantidade(c.n + 1)),
            ] else
              Ficha('Comprei', onTap: onComprei),
          ]),
          if (c.perto.isNotEmpty) Text(c.perto, style: apoio),
          Text(c.porque, style: apoio),
          if (c.aprendeu)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: () => comoSei(context, ref, c, nome), style: TextButton.styleFrom(minimumSize: const Size(48, 44), padding: EdgeInsets.zero), child: const Text('Como você sabe?')),
            ),
        ]),
      );
}

String _dia(DateTime d) => '${d.day} de ${mesLongo(d).split(' ').first}';

/// A conta às claras, e a chance de corrigir.
Future<void> comoSei(BuildContext context, WidgetRef ref, Compra c, String nome) => abrirFolha(context, 'Como eu sei quanto dura', (folha, _) {
      final r = c.ritmo;
      void ajustar(int sentido) {
        Navigator.pop(folha);
        final novo = c.ajustar(sentido), depois = Compra(c.chave, dias: c.dias, casa: c.casa, ritmo: r, corrigido: novo);
        marcarDuracao(ref, c, novo, 'Anotei: ${c.medida} dura uns ${diasTexto(depois.dura)}.');
      }

      return [
        FalaCuidar.raposa(
            c.corrigido != null
                ? 'Você me corrigiu. Agora eu conto que ${c.medida} dura uns ${diasTexto(c.dura)}.'
                : r == null
                    ? ''
                    : 'Em ${_dia(r.de)}, vocês compraram ${c.quantoVeio} de ${nome.toLowerCase()}. Em ${_dia(r.ate)}, ${r.certo ? 'acabou' : 'compraram de novo'}.',
            humor: UnicornMood.focus),
        if (r != null && c.corrigido == null) ...[
          Text('Passaram ${diasTexto(r.dias)}. Por isso, ${c.medida} dura uns ${diasTexto(c.dura)}.', style: NBText.corpo),
          if (!r.certo) Text('Compraram ${nome.toLowerCase()} sem cupom nesse tempo? Então toque em “Dura menos”.', style: apoio),
        ],
        BotaoLargo('Está certo', tipo: TipoBotao.principal, onTap: () => Navigator.pop(folha)),
        BotaoLargo('Dura menos', onTap: c.dura > 1 ? () => ajustar(-1) : null),
        BotaoLargo('Dura mais', onTap: () => ajustar(1)),
        if (c.corrigido != null && r != null)
          LinkCuidar('Voltar para a conta dos cupons', onTap: () {
            Navigator.pop(folha);
            marcarDuracao(ref, c, 0, 'Voltei para a conta dos cupons.');
          }),
      ];
    });
