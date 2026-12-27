import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/plano/origem_orcamento.dart';
import '../../../core/plano/plano_mensal.dart';
import '../../../core/providers/plano_mensal_provider.dart' show mesDeHoje;
import '../../../core/providers/plano_provider.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../../sheets/widgets/origem_do_valor.dart';
import '../categoria_no_mes.dart';
import '../plano_acoes.dart';

/// Inclui no mês uma categoria que já existe ou uma nova.
class SheetIncluirCategoria extends ConsumerStatefulWidget {
  const SheetIncluirCategoria({super.key, required this.plano, this.nome = '', this.valor = 0});
  final PlanoMensal plano;

  /// Já preenchidos quando a ideia vem de outra tela. A pessoa confere e inclui.
  final String nome;
  final double valor;

  @override
  ConsumerState<SheetIncluirCategoria> createState() => _SheetIncluirCategoriaState();
}

class _SheetIncluirCategoriaState extends ConsumerState<SheetIncluirCategoria> {
  late final _nome = TextEditingController(text: widget.nome), _valor = TextEditingController(text: widget.valor > 0 ? widget.valor.toStringAsFixed(0) : '');
  late CategoriaPlano? _cat = widget.plano.livres.where((c) => widget.nome.isEmpty || c.nome == widget.nome).firstOrNull;
  bool _todos = false, _salvando = false;
  late FonteOrcamento? _fonte = _fontes().where((f) => f.id == null).firstOrNull;

  /// Mês em andamento: o valor precisa sair de algum lugar.
  bool get _agora => widget.plano.mes == mesDeHoje();

  List<FonteOrcamento> _fontes() {
    final l = _agora ? limiteDeHoje(ref.read(limiteMesProvider).valueOrNull) : null;
    return l == null ? const [] : fontesDoMes(l, exceto: _cat?.id);
  }

  @override
  void dispose() {
    _nome.dispose();
    _valor.dispose();
    super.dispose();
  }

  Future<void> _incluir() async {
    final v = parseMoeda(_valor.text), nome = _cat?.nome ?? _nome.text.trim(), p = widget.plano;
    if (nome.isEmpty) return avisar('Dê um nome à categoria.', erro: true);
    if (v <= 0) return avisar('Informe quanto separar para ela.', erro: true);
    if (_cat == null && [...p.categorias, ...p.livres].any((c) => c.nome.toLowerCase() == nome.toLowerCase())) {
      return avisar('Já existe a categoria $nome. Escolha ela na lista.', erro: true);
    }
    setState(() => _salvando = true);
    final a = PlanoAcoes(context, p.mes);
    final fonte = _fontes().where((f) => _fonte != null && f.id == _fonte!.id).firstOrNull;
    final efeito = EfeitoCategoriaNova(limiteDeHoje(ref.read(limiteMesProvider).valueOrNull), v, fonte);
    final ok = _agora
        ? await a.tentar(() => incluirNoMesDeHoje(a.c,
            envelopeId: _cat?.id, nome: nome, valor: v, todosOsMeses: _todos, efeito: efeito))
        : _cat != null
        ? await a.incluirExistente(_cat!, v, todosOsMeses: _todos)
        : await a.criarCategoria(nome, v, todosOsMeses: _todos);
    if (!mounted) return;
    setState(() => _salvando = false);
    if (!ok) return;
    Navigator.pop(context);
    avisar('$nome entrou em ${nomeMes(p.mes)}.');
  }

  @override
  Widget build(BuildContext context) {
    final mes = nomeMes(widget.plano.mes);
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: 'Incluir categoria em $mes'),
        const SizedBox(height: NBSpacing.l),
        DropdownButtonFormField<CategoriaPlano?>(
          initialValue: _cat,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Categoria'),
          items: [
            for (final c in widget.plano.livres) DropdownMenuItem(value: c, child: Text('${c.emoji} ${c.nome}', overflow: TextOverflow.ellipsis)),
            const DropdownMenuItem(value: null, child: Text('+ Criar categoria nova')),
          ],
          onChanged: (c) => setState(() => _cat = c),
        ),
        if (_cat == null) ...[
          const SizedBox(height: NBSpacing.l),
          TextField(controller: _nome, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Nome')),
        ],
        const SizedBox(height: NBSpacing.l),
        CampoValor(controller: _valor, rotulo: _agora ? 'ESTIMATIVA DO MÊS' : 'ORÇADO', onChanged: (_) => setState(() {})),
        if (_agora)
          OrigemDoValor(valor: parseMoeda(_valor.text), fonte: _fonte, exceto: _cat?.id, onFonte: (f) => setState(() => _fonte = f)),
        const SizedBox(height: NBSpacing.l),
        Segmentado<bool>(opcoes: {false: 'Só em $mes', true: 'Todos os meses'}, valor: _todos, onChanged: (v) => setState(() => _todos = v)),
      ],
      botao: BotaoPrincipal(rotulo: 'Incluir', carregando: _salvando, onPressed: _incluir),
    );
  }
}
