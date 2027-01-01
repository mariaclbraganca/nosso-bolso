import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/falas.dart';
import '../../core/plano/plano_mes.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../core/providers/cartoes_provider.dart';
import '../../core/providers/envelopes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/transacoes_provider.dart';
import '../../ui/components/nb_components.dart' show abrirSheet;
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../compras/foto_cupom.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../economia/teclado_valor.dart';
import '../sheets/comum.dart' show avisar, mensagemErro;
import 'escolha_vezes.dart';
import 'gravar_compra.dart';
import 'mesma_compra.dart';
import 'sheet_compra.dart';

enum _Passo { valor, categoria, forma, cartao, conferir }

const _formas = {'pix': 'Pix ou débito', 'credito': 'Crédito', 'va': 'Vale-alimentação'};

class DespesaPassos extends ConsumerStatefulWidget {
  const DespesaPassos({super.key, this.envelopeInicial});
  final String? envelopeInicial;

  @override
  ConsumerState<DespesaPassos> createState() => _DespesaPassosState();
}

class _DespesaPassosState extends ConsumerState<DespesaPassos> {
  final _descricao = TextEditingController();
  late String? _env = widget.envelopeInicial;
  var _p = _Passo.valor, _centavos = 0, _parcelas = 1, _salvando = false, _mudando = false;
  String? _forma, _cartao;

  @override
  void dispose() {
    _descricao.dispose();
    super.dispose();
  }

  double get _total => _centavos / 100;
  List<Cartao> get _cartoes => ref.read(cartoesProvider).valueOrNull ?? const [Cartao.padrao];

  void _ir(_Passo p) => setState(() => _p = p);

  /// A próxima pergunta que ainda falta; quem veio de "Mudar" volta a conferir.
  void _seguir(_Passo de) {
    if (_mudando && !(de == _Passo.forma && _forma == 'credito' && _cartoes.length > 1)) {
      _mudando = false;
      return _ir(_Passo.conferir);
    }
    _ir(switch (de) {
      _Passo.valor => _env == null ? _Passo.categoria : _Passo.forma,
      _Passo.categoria => _Passo.forma,
      _Passo.forma when _forma == 'credito' && _cartoes.length > 1 => _Passo.cartao,
      _ => _Passo.conferir,
    });
  }

  void _voltar() {
    if (_mudando) {
      _mudando = false;
      return _ir(_Passo.conferir);
    }
    _ir(switch (_p) {
      _Passo.conferir => _forma == 'credito' && _cartoes.length > 1 ? _Passo.cartao : _Passo.forma,
      _Passo.cartao => _Passo.forma,
      _Passo.forma => widget.envelopeInicial == null ? _Passo.categoria : _Passo.valor,
      _ => _Passo.valor,
    });
  }

  void _mudar(_Passo p) {
    _mudando = true;
    _ir(p);
  }

  void _trocarPor(Widget folha) {
    final nav = Navigator.of(context)..pop();
    abrirSheet(nav.context, folha);
  }

  Future<void> _registrar() async {
    if (_salvando) return;
    final envs = ref.read(envelopesViseisProvider), forma = _forma!, va = envs.where(ehEnvelopeVa).firstOrNull;
    final env = forma == 'va' ? (va?['id'] as String?) : _env;
    if (env == null) return _mudar(_Passo.categoria);
    final n = forma == 'credito' ? _parcelas : 1, mes = primeiraParcela(_total, n);
    final fala = falaDaCompra(l: ref.read(limiteMesProvider).valueOrNull, envelope: envs.where((e) => e['id'] == env).firstOrNull, valor: mes, forma: forma);
    setState(() => _salvando = true);
    try {
      final r = await conferirRepetida(context, ref, valor: _total, dia: DateTime.now(), descricao: _descricao.text.trim());
      if (!mounted || r == RespostaCompra.jaLancada) return mounted ? Navigator.pop(context, true) : null;
      if (r == RespostaCompra.conferir) return setState(() => _salvando = false);
      await gravarCompraNova(ref, total: _total, parcelas: n, forma: forma, envelopeId: env, descricao: _descricao.text.trim(), cartaoId: _cartao);
      HapticFeedback.mediumImpact();
      avisar(n > 1 ? 'Compra em ${n}x registrada: ${brl(mes)} neste mês.' : 'Despesa de ${brl(_total)} registrada.');
      if (!mounted) return;
      falar(ref, fala);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _salvando = false);
      avisar('Não consegui registrar. ${mensagemErro(e)}', erro: true);
    }
  }

  /// As categorias, com as mais usadas do mês em cima.
  List<Map<String, dynamic>> get _categorias {
    final gastos = ref.watch(gastosPorEnvelopeNoMesProvider);
    return [for (final e in ref.watch(envelopesViseisProvider)) if (!ehReserva(e) && !ehEnvelopeVa(e)) e]
      ..sort((a, b) {
        final d = (gastos[b['id']] ?? 0).compareTo(gastos[a['id']] ?? 0);
        return d != 0 ? d : '${a['nome_envelope']}'.compareTo('${b['nome_envelope']}');
      });
  }

  String _nome(String? id) => '${ref.read(envelopesViseisProvider).where((e) => e['id'] == id).firstOrNull?['nome_envelope'] ?? 'Escolher'}';

  @override
  Widget build(BuildContext context) {
    // Carregados desde o começo: cartões, a fala do fim e a pergunta da compra repetida.
    ref..watch(cartoesProvider)..watch(limiteMesProvider)..watch(transacoesStreamProvider);
    return TelaSimples('Registrar uma despesa',
      passo: (const [1, 2, 3, 3, 4][_p.index], 4),
      onVoltar: _p == _Passo.valor && !_mudando ? null : _voltar,
      filhos: switch (_p) {
        _Passo.valor => [
            Text('Quanto você gastou?', style: grande.copyWith(fontSize: 23)),
            const SizedBox(height: 10),
            TecladoValor(centavos: _centavos, rotulo: 'Pronto', onMudar: (v) => setState(() => _centavos = v), onVer: () => _centavos == 0 ? avisar('Digite o valor primeiro.') : _seguir(_Passo.valor)),
            BotaoLargo('Tirar foto do cupom', onTap: () => _trocarPor(const FotoCupomSheet())),
            LinkCuidar('Quero tudo em uma tela só', onTap: () {
              ref.mudarAjuda('passos_lancar', false);
              _trocarPor(SheetCompra(envelopeInicial: widget.envelopeInicial));
            }),
          ],
        _Passo.categoria => [
            Text('Com o que você gastou ${brl(_total)}?', style: grande.copyWith(fontSize: 23)),
            const SizedBox(height: 10),
            for (final e in _categorias)
              Resposta('${e['emoji'] ?? ''} ${e['nome_envelope']}'.trim(), marcada: _env == e['id'], onTap: () {
                _env = '${e['id']}';
                _seguir(_Passo.categoria);
              }),
            LinkCuidar('Nenhuma destas', onTap: () => _trocarPor(const SheetCompra())),
          ],
        _Passo.forma => [
            Text('Como você pagou?', style: grande.copyWith(fontSize: 23)),
            const SizedBox(height: 10),
            for (final f in _formas.entries)
              if (f.key != 'va' || ref.watch(envelopesViseisProvider).any(ehEnvelopeVa))
                Resposta(f.value, texto: f.key == 'credito' ? 'Vai para a fatura do cartão' : f.key == 'pix' ? 'Sai do saldo agora' : '', marcada: _forma == f.key, onTap: () {
                  _forma = f.key;
                  _seguir(_Passo.forma);
                }),
          ],
        _Passo.cartao => [
            Text('Qual cartão você usou?', style: grande.copyWith(fontSize: 23)),
            const SizedBox(height: 10),
            for (final c in _cartoes)
              Resposta(c.nome, marcada: _cartao == c.id, onTap: () {
                _cartao = c.id;
                _seguir(_Passo.cartao);
              }),
          ],
        _Passo.conferir => _conferir(),
      });
  }

  List<Widget> _conferir() {
    final credito = _forma == 'credito', cartao = _cartoes.where((c) => c.id == _cartao).firstOrNull;
    Widget linha(String a, String b, _Passo p) => Container(
          decoration: BoxDecoration(border: p == _Passo.valor ? null : const Border(top: BorderSide(color: NBColors.linha))),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a, style: apoio), Text(b, style: forte.copyWith(fontSize: 17))])),
            TextButton(onPressed: () => _mudar(p), child: const Text('Mudar')),
          ]),
        );
    return [
      const GuiaFala(UnicornType.astrix, 'Confira. Se estiver certo, toque em “Registrar”.'),
      CartaoCuidar(filhos: [
        linha('Valor', brl(_total), _Passo.valor),
        if (_forma != 'va') linha('Gasto com', _nome(_env), _Passo.categoria),
        linha('Pago com', '${_formas[_forma]}${cartao != null && _forma == 'credito' ? ', ${cartao.nome}' : ''}', _Passo.forma),
        if (credito) EscolhaVezes(_parcelas, total: _total, onMudou: (n) => setState(() => _parcelas = n)),
      ]),
      CampoGrande(_descricao, pergunta: 'O que foi? (se quiser)', exemplo: 'Exemplo: remédio da farmácia', limite: 80, foco: false),
      BotaoLargo(_salvando ? 'Registrando…' : 'Registrar', tipo: TipoBotao.principal, onTap: _registrar),
    ];
  }
}
