import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/plano/cupom_foto.dart';
import '../../core/utils/moeda.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';

/// A pessoa confere loja, dia e total lidos na foto antes de guardar.
class ConferirCupom extends StatefulWidget {
  const ConferirCupom({super.key, required this.lido, required this.guardando, required this.onGuardar, required this.onVoltar});
  final CupomLido lido;
  final bool guardando;
  final void Function(String loja, DateTime data, double total) onGuardar;
  final VoidCallback onVoltar;

  @override
  State<ConferirCupom> createState() => _ConferirCupomState();
}

class _ConferirCupomState extends State<ConferirCupom> {
  late final _loja = TextEditingController(text: widget.lido.loja);
  late final _total = TextEditingController(text: widget.lido.total > 0 ? brl(widget.lido.total).replaceAll(RegExp(r'[^\d,.]'), '') : '');
  late DateTime _data = widget.lido.data ?? DateTime.now();
  late bool _semData = widget.lido.data == null;

  @override
  void dispose() {
    _loja.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _mudarData() async {
    final hoje = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _data, firstDate: DateTime(hoje.year - 1, hoje.month, hoje.day), lastDate: hoje);
    if (d != null && mounted) {
      setState(() {
        _data = d;
        _semData = false;
      });
    }
  }

  void _guardar() {
    final total = parseMoeda(_total.text);
    if (total <= 0) return avisar('Escreva o total que está no papel.', erro: true);
    widget.onGuardar(_loja.text, _data, total);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lido, aviso = l.aviso(parseMoeda(_total.text), brl);
    return CascaSheet(
      filhos: [
        const TopoSheet(titulo: 'Confira o cupom', subtitulo: 'Compare o total com o papel. O resto você pode corrigir aqui.'),
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _total, rotulo: 'TOTAL NO PAPEL', onChanged: (_) => setState(() {})),
        if (aviso != null)
          Container(
            margin: const EdgeInsets.only(top: NBSpacing.m),
            padding: const EdgeInsets.all(NBSpacing.m),
            decoration: BoxDecoration(color: NBColors.reservaClaro, borderRadius: BorderRadius.circular(12)),
            child: Text(aviso, style: NBText.corpo),
          ),
        const SizedBox(height: NBSpacing.l),
        TextField(controller: _loja, decoration: const InputDecoration(labelText: 'Loja', floatingLabelBehavior: FloatingLabelBehavior.always)),
        const SizedBox(height: NBSpacing.m),
        Row(children: [
          Expanded(child: Text(_semData ? 'Não achei o dia. Vou usar hoje.' : 'Dia da compra: ${DateFormat('dd/MM/yyyy').format(_data)}', style: NBText.corpo)),
          TextButton(onPressed: _mudarData, child: const Text('Mudar')),
        ]),
        const SizedBox(height: NBSpacing.s),
        Text(l.itens.length == 1 ? '1 ITEM LIDO' : '${l.itens.length} ITENS LIDOS', style: NBText.eyebrow),
        for (final i in l.itens)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text('${i['nome_padronizado'] ?? i['nome_original']}', style: NBText.corpo)),
              const SizedBox(width: NBSpacing.s),
              Text(brl(i['valor_total_item'] as double), style: NBText.legenda),
            ]),
          ),
        const SizedBox(height: NBSpacing.s),
        TextButton(onPressed: widget.guardando ? null : widget.onVoltar, child: const Text('Voltar para as fotos')),
      ],
      botao: BotaoPrincipal(rotulo: 'Guardar compra', carregando: widget.guardando, onPressed: _guardar),
    );
  }
}
