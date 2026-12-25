import 'package:flutter/material.dart';
import '../../../core/futuro/custos.dart';
import '../../../core/futuro/simulacao.dart';
import '../../../core/futuro/simulador.dart';
import '../../../core/utils/moeda.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart';
import 'campos_custo.dart';
import 'simulacao_acoes.dart' show textoParcelas;

/// [custo] null = tirar da simulação.
typedef RespostaCusto = ({CustoSimulado? custo});

/// Um custo: como contar, quando e como paga. A conta aparece enquanto digita.
class SheetCusto extends StatefulWidget {
  const SheetCusto({super.key, required this.sim, required this.simulacao, required this.custo, required this.novo});
  final Simulador sim;
  final Simulacao simulacao;
  final CustoSimulado custo;
  final bool novo;

  @override
  State<SheetCusto> createState() => _SheetCustoState();
}

class _SheetCustoState extends State<SheetCusto> {
  CustoSimulado get c => widget.custo;
  static String _t(num v) => v == 0 ? '' : numeroBr(v.toDouble());
  late final _nome = TextEditingController(text: c.nome);
  late final _valor = TextEditingController(text: c.por.percentual ? _t(c.valor) : _reais(c.valor));
  late final _km = TextEditingController(text: _t(c.km));
  late final _kml = TextEditingController(text: _t(c.kmPorLitro));
  late final _duracao = TextEditingController(text: _t(c.duracao));
  late final _entrada = TextEditingController(text: _reais(c.entrada));
  late final _parcelas = TextEditingController(text: _t(c.parcelas));
  late final _juros = TextEditingController(text: _t(c.jurosMes));
  late var _por = c.por;
  late var _pagamento = c.pagamento;
  late var _antes = c.mesesAntes;

  List<TextEditingController> get _todos => [_nome, _valor, _km, _kml, _duracao, _entrada, _parcelas, _juros];
  static String _reais(double v) => v == 0 ? '' : v.toStringAsFixed(2).replaceAll('.', ',');
  int get _maxAntes => widget.sim.quando(widget.simulacao).clamp(0, 12);

  @override
  void initState() {
    super.initState();
    if (_antes > _maxAntes) _antes = _maxAntes;
    for (final t in _todos) {
      t.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final t in _todos) {
      t.dispose();
    }
    super.dispose();
  }

  CustoSimulado get _lido => CustoSimulado(
        id: c.id,
        emoji: c.emoji,
        nome: _nome.text.trim(),
        por: _por,
        valor: parseMoeda(_valor.text),
        mesesAntes: _antes,
        pagamento: _pagamento,
        parcelas: int.tryParse(_parcelas.text) ?? 0,
        jurosMes: parseMoeda(_juros.text),
        entrada: parseMoeda(_entrada.text),
        duracao: _por == PorCusto.mes ? int.tryParse(_duracao.text) ?? 0 : 0,
        km: int.tryParse(_km.text) ?? 0,
        kmPorLitro: parseMoeda(_kml.text),
      );

  void _salvar() {
    final x = _lido, erro = erroDoCusto(widget.simulacao.comCusto(x), x);
    if (erro != null) return avisar(erro, erro: true);
    Navigator.pop<RespostaCusto>(context, (custo: x));
  }

  void _semValor() {
    final x = _lido.copyWith(valor: 0);
    if (x.nome.isEmpty) return avisar('Diga o que é.', erro: true);
    Navigator.pop<RespostaCusto>(context, (custo: x));
  }

  String get _previa {
    final x = _lido, s = widget.simulacao.comCusto(x), v = valorDoCusto(s, x);
    if (v <= 0) return '';
    final conta = comoCalculou(s, x), parcelas = textoParcelas(s, x);
    return '${conta.isNotEmpty && _por != PorCusto.mes ? '$conta = ' : ''}${brl(v)}${_por == PorCusto.ano ? ' por mês' : ''}'
        '${parcelas.isEmpty ? '' : '. $parcelas'}';
  }

  @override
  Widget build(BuildContext context) {
    const vao = SizedBox(height: NBSpacing.l);
    final b = widget.sim.base, k = widget.sim.quando(widget.simulacao), previa = _previa;
    return CascaSheet(
      filhos: [
        TopoSheet(titulo: widget.novo ? 'Incluir custo' : 'Editar custo'),
        vao,
        TextField(
          controller: _nome,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'O que é', hintText: 'Ex.: Ingressos, frete, presente', counterText: ''),
        ),
        vao,
        EscolhaCusto<PorCusto>(
          rotulo: 'Como contar',
          valor: _por,
          opcoes: {for (final p in PorCusto.values) p: p.rotulo},
          onChanged: (p) => setState(() => _por = p),
        ),
        vao,
        CampoCusto(controller: _valor, rotulo: _por.rotuloValor, reais: !_por.percentual),
        if (_por == PorCusto.km) ...[
          vao,
          CampoCusto(controller: _km, rotulo: 'Distância total, ida e volta (km)', inteiro: true),
          vao,
          CampoCusto(controller: _kml, rotulo: 'Quantos km o carro faz por litro'),
        ],
        if (_por == PorCusto.mes) ...[
          vao,
          CampoCusto(controller: _duracao, rotulo: 'Por quantos meses', inteiro: true, ajuda: 'Vazio = sem data para acabar'),
        ],
        if (previa.isNotEmpty) PreviaCusto(previa),
        if (!_por.todoMes) ...[
          vao,
          EscolhaCusto<int>(
            rotulo: 'Quando paga',
            valor: _antes,
            opcoes: {
              for (var a = 0; a <= _maxAntes; a++)
                a: a == 0 ? 'Na data, em ${b.nome(k)}' : '${plural(a, 'mês', 'meses')} antes, em ${b.nome(k - a)}',
            },
            onChanged: (a) => setState(() => _antes = a),
          ),
          vao,
          EscolhaCusto<Pagamento>(
            rotulo: 'Forma de pagamento',
            valor: _pagamento,
            opcoes: {for (final p in Pagamento.values) p: p.rotulo},
            onChanged: (p) => setState(() => _pagamento = p),
          ),
          if (_pagamento != Pagamento.vista) ...[
            vao,
            CampoCusto(controller: _entrada, rotulo: 'Entrada', reais: true),
            vao,
            CampoCusto(controller: _parcelas, rotulo: 'Número de parcelas', inteiro: true),
            vao,
            CampoCusto(
                controller: _juros,
                rotulo: 'Juros por mês (%)',
                ajuda: 'Vazio = sem juros. Em carro e casa já vem a média do Banco Central.'),
          ],
        ],
        const SizedBox(height: NBSpacing.s),
        TextButton(onPressed: _semValor, child: const Text('Ainda não sei o valor')),
        if (!widget.novo)
          TextButton(
            onPressed: () => Navigator.pop<RespostaCusto>(context, (custo: null)),
            child: const Text('Tirar este custo', style: TextStyle(color: NBColors.estouro)),
          ),
      ],
      botao: BotaoPrincipal(rotulo: widget.novo ? 'Incluir' : 'Salvar', onPressed: _salvar),
    );
  }
}
