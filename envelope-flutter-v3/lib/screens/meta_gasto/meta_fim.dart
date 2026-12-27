import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../core/providers/economia_provider.dart';
import '../../core/providers/metas_provider.dart';
import '../../core/services/financeiro_ext_service.dart';
import '../../core/utils/moeda.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../planejar/salvar_orcado.dart';
import '../sheets/comum.dart' show avisar, mensagemErro;
import 'meta_escolher.dart';

/// O mês terminou: mostra o que sobrou e pergunta antes de separar.
class FimDaMetaTela extends ConsumerStatefulWidget {
  const FimDaMetaTela(this.m, {super.key});
  final MetaGasto m;

  @override
  ConsumerState<FimDaMetaTela> createState() => _FimDaMetaTelaState();
}

class _FimDaMetaTelaState extends ConsumerState<FimDaMetaTela> {
  final _valor = TextEditingController();
  late var _destino = widget.m.destino;
  var _outro = false, _indo = false;

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  String get _novo => somarMeses(widget.m.mes, 1);

  Future<void> _separar(double sobra, String nome) async {
    final v = _outro ? parseMoeda(_valor.text) : sobra;
    if (_indo) return;
    if (v <= 0 || v > sobra + .001) return avisar('Escolha um valor até ${brl(sobra)}.');
    setState(() => _indo = true);
    try {
      if (_destino.startsWith('meta:')) {
        await FinanceiroExtService.contribuirMeta(_destino.substring(5), valor: v, descricao: 'Sobra da meta de gasto');
        ref.invalidate(metasProvider);
      } else {
        final id = _destino.substring(4), antes = ref.read(guardarEmProvider(_novo)).where((e) => e.id == id).firstOrNull;
        if (antes == null) throw 'Esta categoria não existe mais.';
        final falha = await salvarOrcadoDoMes(ProviderScope.containerOf(context, listen: false), _novo, {id: antes.valor + v});
        if (falha != null) throw falha;
      }
      await _fechar(v, 'Separei ${brl(v)} em $nome.');
    } catch (e) {
      if (mounted) setState(() => _indo = false);
      avisar('Não consegui separar. ${mensagemErro(e)}', erro: true);
    }
  }

  Future<void> _fechar(double v, String dito) async {
    await ref.guardarMetaDeGasto(widget.m.fechar(v));
    if (mounted) Navigator.pop(context);
    avisar(dito);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m, todos = ref.watch(gastosDoMesProvider(m.mes)), g = todos.where((g) => g.id == m.envelopeId).firstOrNull;
    if (g == null) return const TelaSimples('O mês terminou', filhos: [GuiaFala(UnicornType.happy, 'Esta categoria não existe mais, então não há o que separar.')]);
    final sobra = g.limite - g.gasto, destinos = destinosDaMeta(ref, _novo)..remove(''), nome = destinos[_destino]?.$1;
    final passaram = todos.where((x) => x.id != g.id && x.gasto > x.limite).fold(0.0, (s, x) => s + x.gasto - x.limite);
    if (sobra <= 0) {
      return TelaSimples('O mês terminou', filhos: [
        GuiaFala(UnicornType.happy, 'O gasto foi de ${brl(g.gasto)} e não sobrou. Acontece. Quer tentar uma meta mais leve?', humor: UnicornMood.love),
        BotaoLargo('Escolher uma meta mais leve', tipo: TipoBotao.principal, onTap: () async {
          await _fechar(0, 'Certo. A meta de ${nomeMes(m.mes)} está fechada.');
          if (context.mounted) abrirTela(context, const EscolherGastoTela());
        }),
        LinkCuidar('Agora não', onTap: () => _fechar(0, 'Certo. A meta de ${nomeMes(m.mes)} está fechada.')),
      ]);
    }
    return TelaSimples('O mês terminou', filhos: [
      GuiaFala(UnicornType.sweet, '${g.gasto <= m.alvo ? 'Vocês conseguiram!' : 'Não chegou à meta, mas ainda sobrou.'} Gastaram ${brl(g.gasto)}.', humor: UnicornMood.celebrate),
      CartaoCuidar(cor: NBColors.verdeClaro, filhos: [
        Text('Sobrou do limite em ${g.nome}', style: NBText.corpo),
        Text(brl(sobra), style: NBText.saldo.copyWith(fontSize: 36)),
      ]),
      if (passaram > 0)
        CartaoCuidar(titulo: 'Antes de separar', cor: NBColors.ambarClaro, filhos: [
          Text('Outras categorias passaram do limite em ${brl(passaram)}. ${passaram >= sobra ? 'Esse dinheiro já foi usado. O melhor é não separar nada.' : 'O melhor é separar até ${brl(sobra - passaram)}.'}', style: NBText.corpo),
        ]),
      Text(nome == null ? 'Para onde vai este dinheiro?' : 'Vocês escolheram: $nome', style: grande),
      const SizedBox(height: 8),
      if (nome == null) for (final e in destinos.entries) Resposta(e.value.$1, texto: e.value.$2, onTap: () => setState(() => _destino = e.key)),
      if (nome != null) ...[
        if (_outro) CampoGrande(_valor, pergunta: 'Quanto separar?', valor: true),
        BotaoLargo(_indo ? 'Separando…' : _outro ? 'Separar este valor' : 'Separar ${brl(sobra)}', tipo: TipoBotao.principal, onTap: () => _separar(sobra, nome)),
        if (!_outro) BotaoLargo('Separar outro valor', onTap: () => setState(() => _outro = true)),
        LinkCuidar('Escolher outro lugar', onTap: () => setState(() => _destino = '')),
      ],
      LinkCuidar('Não separar nada', onTap: () => _fechar(0, 'Certo. Nada foi separado.')),
    ]);
  }
}
