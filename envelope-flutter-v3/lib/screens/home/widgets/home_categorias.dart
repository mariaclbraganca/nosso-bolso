import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/grupos_categorias.dart';
import '../../../core/providers/mes_provider.dart';
import '../../../core/providers/transacoes_provider.dart';
import '../../../core/providers/va_categoria.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/sheet_envelope.dart';
import '../../sheets/sheet_envelope_detalhe.dart';
import 'home_anel_categoria.dart';
import 'home_cartao_saldo.dart' show nomeMes;

/// Categorias do mês no Início: as do plano em anéis, as que tiveram gasto sem
/// valor separado logo abaixo, e as outras atrás de um toque.
class HomeCategorias extends ConsumerStatefulWidget {
  const HomeCategorias({super.key, required this.envelopes});
  final List<Map<String, dynamic>> envelopes;

  @override
  ConsumerState<HomeCategorias> createState() => _HomeCategoriasState();
}

class _HomeCategoriasState extends ConsumerState<HomeCategorias> {
  bool _todas = false;

  void _abrir(Map<String, dynamic> e) => abrirDetalheEnvelope(context, e['id'] as String);
  void _editar(Map<String, dynamic> e) => abrirEnvelope(context, envelope: e);

  @override
  Widget build(BuildContext context) {
    final g = GruposCategorias(widget.envelopes, ref.watch(gastosPorEnvelopeNoMesProvider));
    final mes = nomeMes(ref.watch(mesAtualProvider)), n = g.outras.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Titulo('No plano de $mes', g.noPlano.isEmpty ? 'Nenhuma categoria tem valor separado neste mês.' : 'Quanto ainda dá para gastar em cada uma.'),
      if (g.noPlano.isNotEmpty) CartaoNB(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6), child: _aneis(g)),
      if (g.foraDoPlano.isNotEmpty) ...[
        const SizedBox(height: NBSpacing.l),
        _Titulo('Fora do plano', 'Gasto sem valor separado: ${brl(g.totalFora)}.'),
        _linhas([
          for (final e in g.foraDoPlano)
            LinhaDaCategoria(env: e, legenda: 'gasto em $mes', valor: g.gastoDe(e), onTap: () => _abrir(e), onLongPress: () => _editar(e)),
        ]),
      ],
      if (n > 0) ...[
        const SizedBox(height: NBSpacing.s),
        TextButton(
          onPressed: () => setState(() => _todas = !_todas),
          child: Text(
            _todas ? 'Esconder as que não têm valor nem gasto' : (n == 1 ? 'Ver a outra categoria, sem valor e sem gasto' : 'Ver as outras $n categorias, sem valor e sem gasto'),
            textAlign: TextAlign.center,
          ),
        ),
        if (_todas)
          _linhas([
            for (final e in g.outras) LinhaDaCategoria(env: e, legenda: 'sem valor separado', onTap: () => _abrir(e), onLongPress: () => _editar(e)),
          ]),
      ],
    ]);
  }

  Widget _aneis(GruposCategorias g) => LayoutBuilder(builder: (context, c) {
        // Letra grande pede menos colunas, para nenhum nome quebrar no meio.
        final letra = MediaQuery.textScalerOf(context).scale(10) / 10;
        final colunas = (c.maxWidth / (104 * letra)).floor().clamp(1, 5);
        return Wrap(children: [
          for (final e in g.noPlano)
            SizedBox(
              width: (c.maxWidth / colunas).floorToDouble(),
              child: Consumer(builder: (_, ref, __) {
                final va = categoriaComVa(ref, e, g.gastoDe(e));
                return AnelDaCategoria(env: va.env, gasto: va.gasto, onTap: () => _abrir(e), onLongPress: () => _editar(e));
              }),
            ),
        ]);
      });

  Widget _linhas(List<Widget> itens) => CartaoNB(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (final (i, w) in itens.indexed) ...[if (i > 0) const Divider(height: 1, indent: 14, endIndent: 14, color: NBColors.linha), w],
        ]),
      );
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.titulo, this.texto);
  final String titulo, texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.s),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
          Text(texto, style: NBText.legenda),
        ]),
      );
}
