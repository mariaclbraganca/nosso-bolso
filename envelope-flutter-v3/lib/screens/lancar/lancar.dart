import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/providers/mes_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../compras/foto_cupom.dart';
import '../compras/nfce_fluxo.dart';
import '../compras/widgets/compras_pendente_card.dart';
import '../compras/widgets/inserir_url_dialog.dart';
import '../compras/widgets/qr_scanner_sheet.dart';
import '../sheets/comum.dart';
import 'sheet_compra.dart';
import 'sheet_receita.dart';

export 'lancar_previa.dart';
export 'sheet_compra.dart';
export 'sheet_receita.dart';

/// Botão "+ Lançar": compra (digitada ou pela nota fiscal), compras
/// capturadas a confirmar e receita.
Future<void> abrirNovoLancamento(BuildContext context) => abrirSheet(context, const SheetNovoLancamento());

class SheetNovoLancamento extends ConsumerStatefulWidget {
  const SheetNovoLancamento({super.key});

  @override
  ConsumerState<SheetNovoLancamento> createState() => _SheetNovoLancamentoState();
}

class _SheetNovoLancamentoState extends ConsumerState<SheetNovoLancamento> {
  String _etapa = '';

  void _ir(Widget folha) {
    // A compra é gravada com a data de hoje: a prévia mostra o mês de hoje,
    // mesmo que outra tela estivesse olhando outro mês.
    if (folha is SheetCompra) ref.read(mesAtualProvider.notifier).state = DateTime.now().toIso8601String().substring(0, 7);
    final nav = Navigator.of(context);
    nav.pop();
    abrirSheet(nav.context, folha);
  }

  /// A nota vira uma compra a confirmar logo abaixo (a sheet continua aberta).
  Future<void> _processar(String url) async {
    if (_etapa.isNotEmpty) return;
    await processarNota(ref, url, onEtapa: (e) {
      if (mounted) setState(() => _etapa = e);
    });
    if (mounted) setState(() => _etapa = '');
  }

  void _escanear() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => QrScannerSheet(onCodeScanned: _processar),
      );

  Future<void> _colarLink() async {
    final url = await showDialog<String>(context: context, builder: (_) => const InserirUrlDialog());
    if (url != null) await _processar(url);
  }

  @override
  Widget build(BuildContext context) {
    final pendentes = ref.watch(comprasPendentesProvider).valueOrNull ?? const [];
    return CascaSheet(
      filhos: [
        const TopoSheet(titulo: 'Novo lançamento'),
        const SizedBox(height: NBSpacing.l),
        Row(
          children: [
            Expanded(
              child: _OpcaoLancamento(
                icone: Icons.south_rounded,
                cor: NBColors.estouro,
                fundo: NBColors.estouroClaro,
                titulo: 'Compra',
                texto: 'Cartão, Pix ou vale-alimentação',
                onTap: () => _ir(const SheetCompra()),
              ),
            ),
            const SizedBox(width: NBSpacing.m),
            Expanded(
              child: _OpcaoLancamento(
                icone: Icons.north_rounded,
                cor: NBColors.verdeProfundo,
                fundo: NBColors.verdeClaro,
                titulo: 'Receita',
                texto: 'Salário, aluguel ou trabalho de alguém da casa',
                onTap: () => _ir(const SheetReceita()),
              ),
            ),
          ],
        ),
        const SizedBox(height: NBSpacing.s),
        Wrap(spacing: 4, children: [
          TextButton.icon(
            onPressed: _escanear,
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
            label: const Text('Escanear nota fiscal'),
          ),
          TextButton.icon(
            onPressed: _etapa.isEmpty ? () => abrirSheet(context, const FotoCupomSheet()) : null,
            icon: const Icon(Icons.photo_camera_outlined, size: 20),
            label: const Text('Foto do cupom'),
          ),
          TextButton.icon(
            onPressed: _colarLink,
            icon: const Icon(Icons.link_rounded, size: 20),
            label: const Text('Link da NFC-e'),
          ),
        ]),
        if (_etapa.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
              const SizedBox(width: NBSpacing.m),
              Expanded(child: Text(_etapa, style: NBText.corpo)),
            ]),
          ),
        if (pendentes.isNotEmpty) ...[
          const SizedBox(height: NBSpacing.m),
          Text('COMPRAS A CONFIRMAR', style: NBText.eyebrow),
          Text('Chegaram pelo Nubank ou pela nota fiscal; falta escolher a categoria.', style: NBText.legenda),
          const SizedBox(height: 4),
          for (final c in pendentes) ComprasPendenteCard(compra: c),
        ],
      ],
      botao: BotaoSecundario(rotulo: 'Cancelar', onPressed: () => Navigator.pop(context)),
    );
  }
}

class _OpcaoLancamento extends StatelessWidget {
  const _OpcaoLancamento({
    required this.icone,
    required this.cor,
    required this.fundo,
    required this.titulo,
    required this.texto,
    required this.onTap,
  });
  final IconData icone;
  final Color cor;
  final Color fundo;
  final String titulo;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: NBColors.papel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: NBColors.linha),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(NBSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icone, color: cor),
                ),
                const SizedBox(height: NBSpacing.s),
                Text(titulo, style: NBText.secao),
                Text(texto, style: NBText.legenda),
              ],
            ),
          ),
        ),
      );
}
