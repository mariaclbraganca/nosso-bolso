import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/usuarios_provider.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../widgets/linha_plano.dart' show textoDoValor;

/// Incluir ou editar uma receita do plano: de quem é e se é certa.
class SheetReceitaPlano extends ConsumerStatefulWidget {
  const SheetReceitaPlano({super.key, required this.mes, this.receita});
  final String mes;
  final Map<String, dynamic>? receita;

  @override
  ConsumerState<SheetReceitaPlano> createState() => _SheetReceitaPlanoState();
}

class _SheetReceitaPlanoState extends ConsumerState<SheetReceitaPlano> {
  late final _r = widget.receita;
  late final _nome = TextEditingController(text: _r?['nome'] as String? ?? '');
  late final _campoDoValor = _r?['recebido'] == true && _r?['valor_recebido'] != null ? 'valor_recebido' : 'valor';
  late final _valor = TextEditingController(text: textoDoValor(((_r?[_campoDoValor] as num?) ?? 0).toDouble()));
  late String _quem = (_r?['quem'] as String?)?.trim() ?? '';
  late bool _certa = (_r?['tipo'] ?? 'dinheiro') == 'dinheiro';
  late bool _repetir = _r?['recorrente'] as bool? ?? true;
  bool _salvando = false;

  /// Vale e receita que já caiu não mudam de tipo aqui.
  bool get _trocaTipo => _r == null || (_r['tipo'] != 'vale' && _r['recebido'] != true && _r['do_mes_anterior'] != true);

  @override
  void dispose() {
    _nome.dispose();
    _valor.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final nome = _nome.text.trim(), v = parseMoeda(_valor.text), r = _r;
    if (nome.isEmpty || v <= 0) return avisar('Informe o nome e o valor.', erro: true);
    setState(() => _salvando = true);
    final a = PlanoAcoes(context, widget.mes);
    final dados = {
      'nome': nome,
      _campoDoValor: v,
      'quem': _quem.isEmpty ? null : _quem,
      'recorrente': _repetir,
      if (_trocaTipo) 'tipo': _certa ? 'dinheiro' : 'eventual',
      if (_trocaTipo && _certa && r?['tipo'] == 'eventual') 'dia': null, // sem dia, continua neste mês
    };
    final ok = r == null ? await a.criarReceita(dados) : await a.editarReceita(r, dados);
    if (!mounted) return;
    setState(() => _salvando = false);
    if (!ok) return;
    Navigator.pop(context);
    avisar(r == null ? '$nome entrou em ${nomeMes(widget.mes)}.' : '$nome atualizada.');
  }

  @override
  Widget build(BuildContext context) {
    final pessoas = {
      for (final u in ref.watch(listaUsuariosProvider).valueOrNull ?? const <Map<String, dynamic>>[])
        (u['nome'] as String? ?? '').split(' ').first,
      _quem,
    }.where((n) => n.isNotEmpty);
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: _r == null ? 'Incluir receita em ${nomeMes(widget.mes)}' : 'Editar receita'),
        const SizedBox(height: NBSpacing.l),
        TextField(controller: _nome, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Nome')),
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _valor, rotulo: 'VALOR'),
        const SizedBox(height: NBSpacing.l),
        const Rotulo('De quem'),
        Wrap(spacing: NBSpacing.s, runSpacing: NBSpacing.s, children: [
          ChipNB(rotulo: 'Da família', selecionado: _quem.isEmpty, onTap: () => setState(() => _quem = '')),
          for (final p in pessoas) ChipNB(rotulo: p, selecionado: _quem == p, onTap: () => setState(() => _quem = p)),
        ]),
        if (_trocaTipo) ...[
          const SizedBox(height: NBSpacing.l),
          Segmentado<bool>(opcoes: const {true: 'Renda certa', false: 'Incerta'}, valor: _certa, onChanged: (v) => setState(() => _certa = v)),
          const SizedBox(height: 4),
          Text(_certa ? 'Já conta no plano.' : 'Só conta quando cair na conta.', style: NBText.legenda),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _repetir,
          onChanged: (v) => setState(() => _repetir = v),
          title: Text('Repetir todo mês', style: NBText.corpo),
        ),
      ],
      botao: BotaoPrincipal(rotulo: _r == null ? 'Incluir' : 'Salvar', carregando: _salvando, onPressed: _salvar),
    );
  }
}
