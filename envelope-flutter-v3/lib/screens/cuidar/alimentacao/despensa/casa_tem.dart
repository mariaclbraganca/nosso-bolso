import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../pecas/icone.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../navegacao.dart';
import 'acoes_despensa.dart';
import 'guia.dart';

/// Os alimentos da casa em grupos que abrem. Um toque troca tem e acabou.
class CasaTem extends ConsumerStatefulWidget {
  const CasaTem(this.m, {super.key});
  final MinhaComida m;

  @override
  ConsumerState<CasaTem> createState() => _CasaTemState();
}

class _CasaTemState extends ConsumerState<CasaTem> {
  String _aberto = '';
  var _tirando = false;

  @override
  Widget build(BuildContext context) {
    final casa = widget.m.casa, tem = casa.situacao, falta = casa.faltando.length;
    // Sem nenhum cupom ainda, mostra o básico para a pessoa marcar.
    final grupos = casa.lista.isEmpty ? {for (final g in gruposComida.keys) if (g != 'novo') g: [for (final e in comidas.entries) if (e.value.grupo == g) e.key]} : casa.porGrupo;
    final duvida = grupos[_aberto]?.any((k) => tem.containsKey(k) && tem[k] == null) == true;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('O que tem em casa'),
      GuiaRaposa(_tirando
          ? 'Toque no alimento que vocês não usam. Ele some da lista.'
          : _aberto.isEmpty
              ? 'Toque em um grupo para ver os alimentos.'
              : 'Verde é o que tem. Branco é o que não tem. Toque no alimento para trocar.${duvida ? ' Se tiver “ainda tem?”, eu não sei: me conte.' : ''}'),
      BotaoGrande('Ver a lista do mercado', falta == 0 ? 'Nada para comprar' : '$falta para comprar', icone: 'cesta', onTap: () => ref.irComida(TelaComida.mercado)),
      CartaoCuidar(filhos: [
        for (final e in grupos.entries) ...[
          _Grupo(gruposComida[e.key]!, e.value.where((k) => tem[k] == true).length, aberto: _aberto == e.key, onTap: () => setState(() => _aberto = _aberto == e.key ? '' : e.key)),
          if (_aberto == e.key)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in e.value)
                  _tirando
                      ? Ficha('Tirar ${casa.nome(k)}', onTap: () => marcarAlimentos(ref, {k: {'fora': true}}, '${casa.nome(k)} saiu da lista de vocês.'))
                      : Ficha(tem.containsKey(k) && tem[k] == null ? '${casa.nome(k)}: ainda tem?' : casa.nome(k), marcada: tem[k] == true, onTap: () => marcarUm(ref, casa, k, tem[k] != true)),
              ]),
            ),
        ],
        if (casa.lista.isNotEmpty)
          LinkCuidar(_tirando ? 'Parar de tirar' : 'Tirar alimentos que não usamos',
              onTap: () => setState(() {
                    _tirando = !_tirando;
                    if (_tirando && _aberto.isEmpty) _aberto = grupos.keys.first;
                  })),
      ]),
    ]);
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo(this.nome, this.quantos, {required this.aberto, required this.onTap});
  final String nome;
  final int quantos;
  final bool aberto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        expanded: aberto,
        child: Linha(nome,
            traco: false, texto: quantos == 0 ? 'nenhum em casa' : '$quantos em casa', onTap: onTap, fim: RotatedBox(quarterTurns: aberto ? 1 : 0, child: const Icone('vai', cor: NBColors.tintaSuave))),
      );
}
