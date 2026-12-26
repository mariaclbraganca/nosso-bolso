import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart' show limpar;
import '../../../core/cuidar/cardapio.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cuidar_provider.dart' show Mapa;
import '../../../core/providers/usuarios_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'entradas_comida.dart';
import 'ideia_comida.dart' show Passador;
import 'navegacao.dart';

/// O que está sendo escrito; 'lida' quando veio de foto ou voz.
final rascunhoReceitaProvider = StateProvider<Mapa>((_) => const {});

void _abrir(WidgetRef ref, Mapa r) {
  ref.read(rascunhoReceitaProvider.notifier).state = r;
  ref.irComida(TelaComida.receitaEditar);
}

void editarReceita(WidgetRef ref, Receita r) {
  final c = r.casa!;
  _abrir(ref, {
    'chave': c.chave, 'nome': r.nome, 'ingredientes': c.ingredientes, 'modo': c.modo, 'momentos': c.momentos,
    'serve': c.serve, 'minutos': r.minutos, 'nota': c.nota, 'por': c.por, 'feita': c.feita,
  });
}

Future<void> novaReceita(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final como = await abrirFolha<String>(context, 'Guardar uma receita', (c, _) => [
        ColoredBox(
          color: CorCuidar.neutro,
          child: BotoesIcone([
            ('lapis', 'Escrever', () => Navigator.pop(c, 'escrever')),
            ('mic', 'Falar', () => Navigator.pop(c, 'falar')),
            ('camera', 'Fotografar', () => Navigator.pop(c, 'foto')),
          ]),
        ),
        Text('A foto serve para caderno, papel ou tela. Você confere antes de guardar.', style: apoio),
        BotaoLargo('Fechar', onTap: () => Navigator.pop(c)),
      ]);
  if (como == null || !context.mounted) return;
  if (como == 'escrever') return _abrir(ref, const {});
  if (como == 'falar') {
    final i = await ouvirFrase(ref, 'Diga os ingredientes, um de cada vez');
    if (i == null) return;
    final linhas = i.split(RegExp(r',(?!\d)|\s(?:e|mais)\s(?!mei[ao]\b)')).map((x) => x.trim()).where((x) => x.isNotEmpty);
    return _abrir(ref, {'ingredientes': linhas.join('\n'), 'lida': 'Anotei os ingredientes. Falta o nome e o jeito de fazer.'});
  }
  final f = await pedirFoto(context, ref, 'Fotografar a receita', 'Caderno, papel ou tela, sem pessoas na foto. A leitura passa pela inteligência artificial do Google.');
  if (f == null) return;
  avisar('Lendo a receita...');
  final aparelho = ref.read(aparelhoProvider), api = ref.read(cuidarApiProvider);
  Mapa r = const {};
  try {
    r = await api.lerFoto('receita', await aparelho.ler(f), tipoDaFoto(f));
  } catch (_) {/* sem internet: abre em branco */}
  aparelho.apagar(f);
  final leu = r['leu'] == true && '${r['ingredientes'] ?? ''}'.isNotEmpty;
  _abrir(ref, leu ? {...r, 'lida': 'Li a sua receita. Confere se peguei tudo certinho?'} : {'lida': 'Não consegui ler a foto agora. Escreva por aqui?'});
}

class EditarReceita extends ConsumerStatefulWidget {
  const EditarReceita(this.m, this.r, {super.key});
  final MinhaComida m;
  final Mapa r;

  @override
  ConsumerState<EditarReceita> createState() => _EditarReceitaState();
}

class _EditarReceitaState extends ConsumerState<EditarReceita> {
  late final _c = {for (final k in const ['nome', 'ingredientes', 'modo', 'nota', 'minutos']) k: TextEditingController(text: '${widget.r[k] ?? (k == 'minutos' ? 20 : '')}')};
  late var _momentos = [for (final x in (widget.r['momentos'] as List?) ?? const []) '$x'];
  late var _serve = (widget.r['serve'] as num?)?.round() ?? 3;
  String? _erro;
  var _guardando = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    String t(String k) => _c[k]!.text.trim();
    final min = int.tryParse(t('minutos')), chave = '${widget.r['chave'] ?? 'rec-${DateTime.now().microsecondsSinceEpoch}'}';
    final repetida = widget.m.todas.any((r) => limpar(r.nome) == limpar(t('nome')) && r.casa?.chave != chave);
    final erro = t('nome').isEmpty
        ? 'Dê um nome para a receita.'
        : t('ingredientes').isEmpty
            ? 'Escreva pelo menos um ingrediente.'
            : min == null || min < 1 || min > 600
                ? 'Confira o tempo, em minutos.'
                : repetida
                    ? 'Já existe uma receita com esse nome.'
                    : null;
    if (erro != null) return setState(() => _erro = erro);
    setState(() {
      _erro = null;
      _guardando = true;
    });
    final meu = '${ref.read(perfilUsuarioLogadoProvider).valueOrNull?['nome'] ?? ''}'.split(' ').first;
    final ok = await tentar(() => ref.read(receitasProvider.notifier).guardar(chave, {
          'nome': t('nome'), 'ingredientes': t('ingredientes'), 'modo': t('modo'), 'nota': t('nota'), 'minutos': min, 'serve': _serve,
          'momentos': _momentos.isEmpty ? const ['almoco', 'jantar'] : _momentos, 'por': widget.r['por'] ?? meu, 'feita': widget.r['feita'] ?? 0,
        }));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (!ok) return;
    ref.read(trocaIdeiaProvider.notifier).state = 0;
    ref.read(receitaAbertaProvider.notifier).state = chave;
    ref.irComida(TelaComida.receita);
  }

  Widget _campo(String k, String titulo, String dica, {int linhas = 1, int maximo = 6000}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(titulo, style: forte),
          const SizedBox(height: 4),
          TextField(
              controller: _c[k],
              minLines: linhas,
              maxLines: linhas == 1 ? 1 : linhas + 8,
              maxLength: maximo,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: dica, counterText: '')),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final edita = widget.r['chave'] != null, lida = widget.r['lida'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(edita ? 'Editar receita' : 'Nova receita', para: edita ? TelaComida.receita : TelaComida.receitas),
      if (lida != null) ...[FalaCuidar.raposa('$lida'), const SizedBox(height: 10)],
      CartaoCuidar(filhos: [
        _campo('nome', 'Nome', 'Ex.: Sopa da vó', maximo: 60),
        _campo('ingredientes', 'Ingredientes, um por linha', '2 ovos\n1 cenoura\naveia', linhas: 5),
        _campo('modo', 'Como fazer, um passo por linha', 'Pique tudo\nLeve ao forno', linhas: 4),
        _campo('nota', 'Para lembrar (opcional)', 'Ex.: menos sal da próxima vez', linhas: 2, maximo: 500),
      ]),
      CartaoCuidar(filhos: [
        Text('Boa para', style: forte),
        Fichas(momentos, marcadas: _momentos, onTap: (k) => setState(() => _momentos = _momentos.contains(k) ? [for (final x in _momentos) if (x != k) x] : [..._momentos, k])),
        const SizedBox(height: 8),
        LinhaCampo(
          rotulo: 'Tempo',
          campo: SizedBox(
            width: 120,
            child: TextField(
                controller: _c['minutos'], keyboardType: TextInputType.number, maxLength: 3, textAlign: TextAlign.center, decoration: const InputDecoration(suffixText: 'min', counterText: '')),
          ),
        ),
        const SizedBox(height: 8),
        Text('Rende', style: forte),
        Passador('$_serve ${_serve == 1 ? 'pessoa' : 'pessoas'}',
            menos: _serve > 1 ? () => setState(() => _serve--) : null, mais: _serve < 12 ? () => setState(() => _serve++) : null),
      ]),
      ErroFolha(_erro),
      BotaoLargo(_guardando ? 'Guardando...' : 'Guardar no caderno', tipo: TipoBotao.principal, onTap: _guardando ? null : _guardar),
    ]);
  }
}
