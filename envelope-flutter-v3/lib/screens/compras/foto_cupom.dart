import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cupom_foto.dart';
import '../../core/providers/compras_gastos_provider.dart' show reposicaoProvider;
import '../../core/providers/compras_provider.dart';
import '../../core/services/aparelho_cuidar.dart';
import '../../core/services/api_service.dart';
import '../../core/services/cupom_foto_service.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../lancar/sheet_compra.dart';
import '../sheets/comum.dart';
import 'conferir_cupom.dart';
import 'nfce_fluxo.dart';

const _maxFotos = 5;

/// Lê o cupom de papel por foto. Também é a saída quando a nota não aparece
/// no site da Receita: [motivo] diz o que houve e [qrUrl] guarda o endereço.
class FotoCupomSheet extends ConsumerStatefulWidget {
  const FotoCupomSheet({super.key, this.motivo, this.qrUrl, this.compraIdVinculo});
  final String? motivo, qrUrl, compraIdVinculo;

  @override
  ConsumerState<FotoCupomSheet> createState() => _FotoCupomSheetState();
}

class _FotoCupomSheetState extends ConsumerState<FotoCupomSheet> {
  final _fotos = <({String caminho, String tipo, Uint8List bytes})>[];
  String _espera = '';
  bool _falhou = false;
  CupomLido? _lido;

  Future<void> _fotografar({bool galeria = false}) async {
    final aparelho = ref.read(aparelhoProvider);
    try {
      final f = await aparelho.fotografar(galeria: galeria, largura: 2000);
      if (f == null || !mounted) return;
      final bytes = await f.readAsBytes();
      if (mounted) setState(() => _fotos.add((caminho: f.path, tipo: tipoDaFoto(f.path), bytes: bytes)));
    } catch (_) {
      avisar('Não consegui abrir a câmera. Veja se o app tem permissão.', erro: true);
    }
  }

  Future<void> _ler() async {
    setState(() {
      _espera = 'Lendo o cupom. Pode levar até um minuto…';
      _falhou = false;
    });
    final lido = await ref.read(cupomFotoProvider).ler([for (final f in _fotos) (tipo: f.tipo, bytes: f.bytes)]);
    if (!mounted) return;
    setState(() {
      _espera = '';
      _lido = lido;
      _falhou = lido == null;
    });
  }

  Future<void> _tentarCodigo() async {
    final ok = await processarNota(ref, widget.qrUrl!, compraIdVinculo: widget.compraIdVinculo, oferecerFoto: false, onEtapa: (e) {
      if (mounted) setState(() => _espera = e);
    });
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _guardar(String loja, DateTime data, double total) async {
    final lido = _lido!;
    setState(() => _espera = 'Guardando a compra…');
    try {
      await ApiService.post(
        '/api/v1/compras/salvar_extraido',
        montarBodyIngestao(
          familiaId: perfilOuErro(ref)['familia_id'] as String,
          qrUrl: widget.qrUrl ?? '',
          extraido: lido.extraido(loja: loja, data: data, total: total),
          compraIdVinculo: widget.compraIdVinculo,
          forma: lido.forma,
        ),
      );
      ref.invalidate(comprasPendentesProvider);
      ref.invalidate(reposicaoProvider);
      for (final f in _fotos) {
        ref.read(aparelhoProvider).apagar(f.caminho);
      }
      avisar(widget.compraIdVinculo == null ? 'Cupom lido. Escolha a categoria para confirmar.' : 'Os itens do cupom entraram na compra.');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      avisar(mensagemErro(e), erro: true);
      if (mounted) setState(() => _espera = '');
    }
  }

  void _digitar() {
    final nav = Navigator.of(context)..pop();
    abrirSheet(nav.context, const SheetCompra());
  }

  @override
  Widget build(BuildContext context) {
    if (_lido != null) {
      return ConferirCupom(
        lido: _lido!,
        guardando: _espera.isNotEmpty,
        onGuardar: _guardar,
        onVoltar: () => setState(() => _lido = null),
      );
    }
    final esperando = _espera.isNotEmpty, vazio = _fotos.isEmpty;
    return CascaSheet(
      filhos: [
        TopoSheet(
          titulo: 'Foto do cupom',
          subtitulo: vazio ? 'Papel esticado, em lugar claro. Cupom comprido? Tire em partes, de cima para baixo.' : 'O cupom inteiro aparece nas fotos? Se faltou, tire outra parte.',
        ),
        const SizedBox(height: NBSpacing.l),
        if (widget.motivo != null && vazio) _Recado('${widget.motivo} A foto do papel resolve.'),
        if (_falhou) const _Recado('Não consegui ler. Tente uma foto mais de perto, sem sombra. Suas fotos continuam aqui.'),
        if (!vazio)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < _fotos.length; i++) _Miniatura(numero: i + 1, bytes: _fotos[i].bytes, onTirar: esperando ? null : () => setState(() => _fotos.removeAt(i))),
          ]),
        const SizedBox(height: NBSpacing.m),
        if (esperando)
          Row(children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
            const SizedBox(width: NBSpacing.m),
            Expanded(child: Text(_espera, style: NBText.corpo)),
          ])
        else ...[
          if (!vazio && _fotos.length < _maxFotos) BotaoSecundario(rotulo: 'Tirar outra parte', onPressed: _fotografar),
          if (_fotos.length < _maxFotos) TextButton(onPressed: () => _fotografar(galeria: true), child: const Text('Escolher da galeria')),
          if (widget.qrUrl != null && vazio) TextButton(onPressed: _tentarCodigo, child: const Text('Tentar pelo código de novo')),
          if (widget.compraIdVinculo == null && (vazio || _falhou)) TextButton(onPressed: _digitar, child: const Text('Digitar a compra')),
        ],
      ],
      botao: BotaoPrincipal(
        rotulo: vazio ? 'Tirar foto' : 'Ler o cupom',
        carregando: esperando,
        onPressed: vazio ? _fotografar : _ler,
      ),
    );
  }
}

class _Recado extends StatelessWidget {
  const _Recado(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: NBSpacing.m),
        padding: const EdgeInsets.all(NBSpacing.m),
        decoration: BoxDecoration(color: NBColors.reservaClaro, borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: NBText.corpo),
      );
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.numero, required this.bytes, required this.onTirar});
  final int numero;
  final Uint8List bytes;
  final VoidCallback? onTirar;

  @override
  Widget build(BuildContext context) => Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(bytes, width: 88, height: 120, fit: BoxFit.cover, cacheWidth: 264, errorBuilder: (_, __, ___) => const SizedBox(width: 88, height: 120, child: Icon(Icons.receipt_long_outlined))),
        ),
        Text('Parte $numero', style: NBText.legenda),
        TextButton(onPressed: onTirar, child: const Text('Apagar')),
      ]);
}
