import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/plano/contas_lista.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../widgets/linha_plano.dart' show textoDoValor;

/// Incluir ou editar uma conta do mês.
class SheetContaPlano extends StatefulWidget {
  const SheetContaPlano({super.key, required this.mes, this.conta});
  final String mes;
  final Map<String, dynamic>? conta;

  @override
  State<SheetContaPlano> createState() => _SheetContaPlanoState();
}

class _SheetContaPlanoState extends State<SheetContaPlano> {
  late final _c = widget.conta;
  late final _nome = TextEditingController(text: _c?['nome'] as String? ?? '');
  late final _valor = TextEditingController(text: textoDoValor(((_c?['valor'] as num?) ?? 0).toDouble()));
  late final _dia = TextEditingController(text: _c == null || diaDaConta(_c) == 99 ? '' : '${diaDaConta(_c)}');
  late bool _repetir = _c?['recorrente'] as bool? ?? true;
  bool _salvando = false;

  @override
  void dispose() {
    for (final t in [_nome, _valor, _dia]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final nome = _nome.text.trim(), v = parseMoeda(_valor.text), dia = int.tryParse(_dia.text) ?? 0;
    if (nome.isEmpty || v <= 0) return avisar('Informe o nome e o valor.', erro: true);
    if (dia < 1 || dia > 31) return avisar('Informe o dia do vencimento, de 1 a 31.', erro: true);
    setState(() => _salvando = true);
    final a = PlanoAcoes(context, widget.mes), c = _c;
    final bool ok;
    if (c == null) {
      ok = await a.criarConta({'nome': nome, 'valor': v, 'dia_vencimento': dia, 'recorrente': _repetir});
    } else {
      ok = await a.editarConta(c, {
        'nome': nome,
        if ((v - (c['valor'] as num)).abs() > 0.004) 'valor': v,
        'recorrente': _repetir,
        if (c['origem'] == 'fixo') 'dia_vencimento': dia else 'vencimento': dataNoMes(widget.mes, dia),
      });
    }
    if (!mounted) return;
    setState(() => _salvando = false);
    if (!ok) return;
    Navigator.pop(context);
    avisar(c == null ? '$nome entrou nas contas de ${nomeMes(widget.mes)}.' : '$nome atualizada.');
  }

  @override
  Widget build(BuildContext context) => CascaSheet(
        filhos: [
          TopoSheet(titulo: _c == null ? 'Incluir conta em ${nomeMes(widget.mes)}' : 'Editar conta'),
          const SizedBox(height: NBSpacing.l),
          TextField(controller: _nome, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Nome')),
          const SizedBox(height: NBSpacing.l),
          CampoValor(controller: _valor, rotulo: 'VALOR'),
          const SizedBox(height: NBSpacing.l),
          TextField(
            controller: _dia,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
            decoration: const InputDecoration(labelText: 'Vence dia'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _repetir,
            onChanged: (v) => setState(() => _repetir = v),
            title: Text('Repetir todo mês', style: NBText.corpo),
          ),
        ],
        botao: BotaoPrincipal(rotulo: _c == null ? 'Incluir' : 'Salvar', carregando: _salvando, onPressed: _salvar),
      );
}
