import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/contas_lista.dart';
import '../../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../../core/plano/plano_mensal.dart';
import '../../../core/providers/contas_provider.dart';
import '../../../core/providers/fixos_provider.dart';
import '../../../core/providers/plano_mensal_provider.dart';
import '../../../core/services/boleto_nubank.dart' show emissorFatura;
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../widgets/linha_plano.dart' show textoDoValor;

/// "Que conta é esta?": liga o aviso do Nubank a uma conta, ou cria uma.
class SheetBoleto extends ConsumerStatefulWidget {
  const SheetBoleto({super.key, required this.aviso, required this.mes});
  final Map<String, dynamic> aviso;
  final String mes;

  @override
  ConsumerState<SheetBoleto> createState() => _SheetBoletoState();
}

typedef _Opcao = ({String id, String nome, String vencimento});

class _SheetBoletoState extends ConsumerState<SheetBoleto> {
  late final _a = widget.aviso;
  late final bool _pago = _a['tipo'] == 'pago', _fatura = _a['emissor'] == emissorFatura;
  final _nome = TextEditingController();
  late final _valor = TextEditingController(text: textoDoValor((_a['valor'] as num).toDouble()));
  late String? _contaId = _a['conta_id'] as String?;
  late String? _data = _pago ? _a['dia'] as String : _a['vencimento'] as String?;
  bool _lembrar = true, _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    _valor.dispose();
    super.dispose();
  }

  /// Contas em aberto deste mês e do seguinte (do aviso, não da tela).
  List<_Opcao> _opcoes() {
    final base = (_a['dia'] as String).substring(0, 7);
    return [
      for (final m in [if (_pago) somarMeses(base, -1), base, somarMeses(base, 1)])
        for (final c in _contas(ref.watch(fixosDoMesProvider(m)), ref.watch(contasMesProvider(m)).valueOrNull ?? const []))
          if (c['pago'] != true)
            (
              id: c['origem'] == 'fixo' ? c['id'] as String : idMongo(c),
              nome: c['nome'] as String? ?? 'Conta',
              vencimento: c['origem'] == 'fixo' ? dataNoMes(m, diaDaConta(c) == 99 ? 1 : diaDaConta(c)) : '${c['vencimento']}'.substring(0, 10),
            ),
    ];
  }

  /// Pagamento de fatura só pode ser de uma fatura; boleto, só das outras contas.
  List<Map<String, dynamic>> _contas(List<Map<String, dynamic>> fixos, List<Map<String, dynamic>> boletos) =>
      _fatura ? juntarContas(fixos, boletos).where(ehContaDeFatura).toList() : contasDoPlano(fixos, boletos, const {});

  Future<void> _escolherData() async {
    final hoje = DateTime.parse(_a['dia'] as String);
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_data ?? '') ?? hoje,
      firstDate: hoje.subtract(const Duration(days: 60)),
      lastDate: _pago ? hoje.add(const Duration(days: 1)) : hoje.add(const Duration(days: 120)),
    );
    if (d != null) setState(() => _data = d.toIso8601String().substring(0, 10));
  }

  Future<void> _salvar() async {
    final v = parseMoeda(_valor.text), nome = _nome.text.trim();
    if ((_contaId == null && nome.isEmpty) || v <= 0 || _data == null) return avisar('Informe nome, valor e data.', erro: true);
    setState(() => _salvando = true);
    final onde = await PlanoAcoes(context, widget.mes).resolverAviso(_a, {
      if (_contaId != null) 'conta_id': _contaId else 'nome': nome,
      'valor': v,
      'data': _data,
      'lembrar': _lembrar,
    });
    if (!mounted) return;
    setState(() => _salvando = false);
    if (onde == null) return;
    ref.read(mesPlanoProvider.notifier).state = onde; // mostra onde a conta ficou
    Navigator.pop(context);
    avisar(_pago ? 'Baixa feita em ${nomeMes(onde)}: ${brl(v)}.' : 'O boleto está nas contas de ${nomeMes(onde)}: ${brl(v)}.');
  }

  @override
  Widget build(BuildContext context) {
    final opcoes = _opcoes();
    final sel = opcoes.any((o) => o.id == _contaId) ? _contaId : null;
    if (sel == null && opcoes.isNotEmpty) _contaId = null;
    String dm(String d) => '${d.substring(8, 10)}/${d.substring(5, 7)}';
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: 'Que conta é esta?', subtitulo: 'No aviso: ${_a['emissor']}'),
        const SizedBox(height: NBSpacing.l),
        DropdownButtonFormField<String?>(
          key: ValueKey('$sel-${opcoes.length}'),
          initialValue: sel,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Conta'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Conta nova')),
            for (final o in opcoes) DropdownMenuItem(value: o.id, child: Text('${o.nome} · vence ${dm(o.vencimento)}', overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (id) => setState(() {
            _contaId = id;
            if (!_pago && id != null) _data = opcoes.firstWhere((o) => o.id == id).vencimento;
          }),
        ),
        if (sel == null) ...[
          const SizedBox(height: NBSpacing.l),
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nome que você quer dar', hintText: 'Ex.: Dentista'),
          ),
        ],
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _valor, rotulo: 'VALOR'),
        const SizedBox(height: NBSpacing.l),
        OutlinedButton.icon(
          onPressed: _escolherData,
          icon: const Icon(Icons.event_rounded, size: 18),
          label: Text('${_pago ? 'Pago em' : 'Vence em'} ${_data == null ? '…' : dm(_data!)}'),
        ),
        if (!_pago)
          Text(sel == null ? 'O aviso não traz a data. Veja no boleto.' : 'O aviso não traz a data. Este é o dia de sempre desta conta.', style: NBText.legenda),
        if (!_fatura) SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _lembrar,
          onChanged: (v) => setState(() => _lembrar = v),
          title: Text('Na próxima, reconhecer sozinho', style: NBText.corpo),
        ),
      ],
      botao: BotaoPrincipal(rotulo: _pago ? 'Dar baixa' : 'Salvar conta', carregando: _salvando, onPressed: _salvar),
    );
  }
}
