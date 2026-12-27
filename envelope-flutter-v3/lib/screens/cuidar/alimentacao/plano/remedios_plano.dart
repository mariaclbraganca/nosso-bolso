import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/plano_alimentar/remedios.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';

/// Os nomes dos remédios: escreve um, confere se for parecido e diz quando toma.
class RemediosPlano extends ConsumerStatefulWidget {
  const RemediosPlano(this.lista, {super.key});
  final List<RemedioDaPessoa> lista;

  @override
  ConsumerState<RemediosPlano> createState() => RemediosPlanoState();
}

class RemediosPlanoState extends ConsumerState<RemediosPlano> {
  final _t = TextEditingController();
  late final GuardaPlano _g;
  late List<RemedioDaPessoa> _l = widget.lista;

  @override
  void initState() {
    super.initState();
    _g = ref.read(guardaPlanoProvider);
  }

  void _guardar(List<RemedioDaPessoa> l) {
    setState(() => _l = l);
    _g.remedios(l);
  }

  void _anotar() {
    if (_t.text.trim().isEmpty) return;
    final l = juntarRemedios(_l, _t.text);
    _t.clear();
    _guardar(l);
  }

  void _mudar(int i, RemedioDaPessoa? x) => _guardar([for (final (n, y) in _l.indexed) if (n != i) y else if (x != null) x]);

  void _tirar(int i) {
    final antes = _l, g = _g;
    _mudar(i, null);
    avisar('Tirei ${antes[i].nome} da lista.', desfazer: () {
      mounted ? _guardar(antes) : g.remedios(antes);
    });
  }

  /// Guarda o que ficou escrito. Falso enquanto houver um nome para conferir.
  bool concluir() {
    _anotar();
    if (!_l.any((x) => x.duvida != null)) return true;
    avisar('Falta conferir um nome.');
    return false;
  }

  @override
  void dispose() {
    final t = _t.text, l = _l, g = _g;
    if (t.trim().isNotEmpty) Future.microtask(() => g.remedios(juntarRemedios(l, t)));
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, x) in _l.indexed)
          CartaoCuidar(cor: x.duvida == null ? NBColors.cartao : NBColors.ambarClaro, filhos: [
            if (x.duvida case final d?) ...[
              Text('Você quis dizer ${d.nome}?', style: grande),
              Text('Você escreveu: ${x.nome}', style: apoio),
              BotaoLargo('Sim, é ${d.nome}', tipo: TipoBotao.principal, onTap: () {
                final repetido = _l.any((y) => y.nome == d.nome);
                _mudar(i, repetido ? null : x.copia(nome: d.nome, classe: d.classe));
              }),
              BotaoLargo('Não, é do jeito que escrevi', onTap: () => _mudar(i, x.copia(conferido: true))),
            ] else ...[
              Row(children: [
                Expanded(child: Text(x.nome, style: grande)),
                BotaoRedondo('lixo', dica: 'Tirar ${x.nome}', onTap: () => _tirar(i)),
              ]),
              Text('Com que frequência você toma?', style: apoio),
              Fichas(const {'dia': 'Todo dia', 'as': 'Só às vezes'}, marcadas: [x.vez], onTap: (k) => _mudar(i, x.copia(vez: k == x.vez ? '' : k))),
            ],
          ]),
        CartaoCuidar(filhos: [
          TextField(
            controller: _t,
            maxLength: 80,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _anotar(),
            scrollPadding: const EdgeInsets.fromLTRB(20, 160, 20, 160),
            decoration: InputDecoration(labelText: _l.isEmpty ? 'Nome do remédio' : 'Nome de outro remédio', counterText: ''),
          ),
          BotaoLargo('Anotar este remédio', onTap: _anotar),
          const SizedBox(height: 8),
          Text('Não precisa da dose. Eu nunca mudo remédio.', style: apoio),
        ]),
      ]);
}
