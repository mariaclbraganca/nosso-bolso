import 'package:flutter/material.dart';
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../core/plano/plano_mensal.dart' show semAcento;
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart';

String textoDoValor(double v) => v == 0 ? '' : v.abs().toStringAsFixed(2).replaceAll('.', ',');

/// Nome, data, o que já tem guardado e o que muda na renda ou nas contas.
/// Fecha devolvendo a simulação (quem abriu é que grava).
class SheetSimulacao extends StatefulWidget {
  const SheetSimulacao({super.key, required this.sim, required this.simulacao, this.nova = false});
  final Simulador sim;
  final Simulacao simulacao;
  final bool nova;

  @override
  State<SheetSimulacao> createState() => _SheetSimulacaoState();
}

class _SheetSimulacaoState extends State<SheetSimulacao> {
  Simulacao get s => widget.simulacao;
  late final _nome = TextEditingController(text: s.nome);
  late final _tem = TextEditingController(text: textoDoValor(s.jaTem));
  late final _renda = TextEditingController(text: textoDoValor(s.mudancaRenda));
  late var _diminui = s.mudancaRenda < 0;
  late var _quando = widget.sim.quando(s);
  late final _saem = {for (final n in s.contasQueSaem) semAcento(n)};

  @override
  void dispose() {
    for (final c in [_nome, _tem, _renda]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar() {
    final nome = _nome.text.trim(), contas = widget.sim.base.contasFixas;
    if (nome.isEmpty) return avisar('Diga o que é.', erro: true);
    final renda = parseMoeda(_renda.text).abs();
    Navigator.pop(
      context,
      s.copyWith(
        nome: nome,
        quando: widget.sim.base.mes(_quando),
        jaTem: parseMoeda(_tem.text),
        mudancaRenda: _diminui ? -renda : renda,
        contasQueSaem: [for (final c in contas) if (_saem.contains(semAcento(c.nome))) c.nome],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.sim.base, primeiro = _quando < 1 ? _quando : 1, ultimo = _quando > 60 ? _quando : 60;
    final reais = [ReaisInputFormatter()];
    const teclado = TextInputType.numberWithOptions(decimal: true);
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: widget.nova ? 'Nova simulação' : 'Editar simulação'),
        const SizedBox(height: NBSpacing.l),
        TextField(
          controller: _nome,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'O que é', hintText: 'Ex.: Reforma, casamento, trocar de emprego', counterText: ''),
        ),
        const SizedBox(height: NBSpacing.l),
        DropdownButtonFormField<int>(
          initialValue: _quando,
          isExpanded: true,
          menuMaxHeight: 360,
          decoration: const InputDecoration(labelText: 'Para quando'),
          items: [for (var k = primeiro; k <= ultimo; k++) DropdownMenuItem(value: k, child: Text(b.nomeInicio(k)))],
          onChanged: (k) => setState(() => _quando = k ?? _quando),
        ),
        const SizedBox(height: NBSpacing.l),
        TextField(
          controller: _tem,
          keyboardType: teclado,
          inputFormatters: reais,
          decoration: const InputDecoration(
            labelText: 'Já temos para isso',
            prefixText: 'R\$ ',
            hintText: '0,00',
            helperText: 'Dinheiro guardado ou o valor de algo que vão vender. Pode deixar vazio.',
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: NBSpacing.s),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          initiallyExpanded: s.tipo == 'mudar' || s.mudancaRenda != 0 || s.contasQueSaem.isNotEmpty,
          title: Text('Muda a renda ou alguma conta?', style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
          childrenPadding: const EdgeInsets.only(top: NBSpacing.s),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _renda,
              keyboardType: teclado,
              inputFormatters: reais,
              decoration: const InputDecoration(labelText: 'Mudança na renda por mês', prefixText: 'R\$ ', hintText: '0,00'),
            ),
            const SizedBox(height: NBSpacing.s),
            Wrap(spacing: 8, children: [
              ChipNB(rotulo: 'Aumenta', selecionado: !_diminui, onTap: () => setState(() => _diminui = false)),
              ChipNB(rotulo: 'Diminui', selecionado: _diminui, onTap: () => setState(() => _diminui = true)),
            ]),
            if (b.contasFixas.isNotEmpty) ...[
              const SizedBox(height: NBSpacing.l),
              const Rotulo('Contas que deixam de existir'),
              for (final c in b.contasFixas)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  value: _saem.contains(semAcento(c.nome)),
                  onChanged: (v) => setState(() => v == true ? _saem.add(semAcento(c.nome)) : _saem.remove(semAcento(c.nome))),
                  title: Text('${c.nome} · ${brl(c.valor)}', style: NBText.corpo),
                ),
            ],
          ],
        ),
      ],
      botao: BotaoPrincipal(rotulo: widget.nova ? 'Montar os custos' : 'Salvar', onPressed: _salvar),
    );
  }
}
