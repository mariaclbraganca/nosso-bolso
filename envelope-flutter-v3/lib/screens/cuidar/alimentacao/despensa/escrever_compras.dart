import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/despensa/comidas.dart';
import '../../../../core/providers/comida_provider.dart';
import '../../../../core/providers/cozinha_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/icone.dart';
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import 'acoes_despensa.dart';
import 'guia.dart';

/// Escrever sem depender da memória: a pergunta, os nomes parecidos e o que já
/// entrou ficam à vista, acima do teclado.
class EscreverCompras extends ConsumerStatefulWidget {
  const EscreverCompras(this.m, {super.key});
  final MinhaComida m;

  @override
  ConsumerState<EscreverCompras> createState() => _EscreverComprasState();
}

class _EscreverComprasState extends ConsumerState<EscreverCompras> {
  final _campo = TextEditingController(), _foco = FocusNode();

  @override
  void dispose() {
    _campo.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _guardar(List<String> l) => ref.read(cozinhaProvider.notifier).mudar(ref.read(cozinhaProvider).copia(escritos: l));

  void _entra(String k) {
    _guardar([...ref.read(cozinhaProvider).escritos, k]);
    setState(_campo.clear);
    _foco.requestFocus();
  }

  /// Alimento novo guarda o nome como foi escrito, na própria lista.
  static String _nomeNovo(String t) => t[0].toUpperCase() + t.substring(1).toLowerCase();

  @override
  Widget build(BuildContext context) {
    final escritos = ref.watch(cozinhaProvider).escritos, nomes = widget.m.casa.nomes, q = _campo.text.trim();
    String nome(String k) => nomes[k] ?? k;
    final ja = {for (final e in escritos) nomes.containsKey(e) ? e : chaveDe(e)}, a = parecidas(q, nomes, fora: ja);
    final novo = q.length > 2 && a.isEmpty && chaveDe(q).isNotEmpty && !ja.contains(chaveDe(q));
    // O que ficou escrito no campo também entra, se não houver dúvida de qual é.
    final ultimo = novo ? _nomeNovo(q) : a.where((e) => chaveDe(e.value) == chaveDe(q)).firstOrNull?.key;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoDespensa('Escreva o que comprou'),
      GuiaRaposa(escritos.isEmpty ? 'Digite 2 letras. Depois, toque no nome do alimento.' : 'Mais algum? Se acabou, toque em “Guardar”.', compacta: true),
      TextField(
        controller: _campo,
        focusNode: _foco,
        autofocus: true,
        maxLength: 30,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => a.isNotEmpty ? _entra(a.first.key) : novo ? _entra(_nomeNovo(q)) : null,
        decoration: const InputDecoration(labelText: 'Nome do alimento', counterText: ''),
      ),
      if (a.isNotEmpty || novo)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in a) Ficha(e.value, onTap: () => _entra(e.key)),
            if (novo) Ficha('Guardar “$q” como alimento novo', onTap: () => _entra(_nomeNovo(q))),
          ]),
        ),
      if (escritos.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text('Já anotei. Para tirar, toque no nome:', style: apoio),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final k in escritos)
            InputChip(
              label: Text(nome(k), style: NBText.rotulo.copyWith(fontSize: 15)),
              backgroundColor: NBColors.verdeClaro,
              deleteIcon: const Icone('x', tamanho: 16, cor: NBColors.verdeProfundo),
              deleteButtonTooltipMessage: 'Tirar ${nome(k)}',
              onPressed: () => _guardar([for (final x in escritos) if (x != k) x]),
              onDeleted: () => _guardar([for (final x in escritos) if (x != k) x]),
            ),
        ]),
        BotaoLargo('Guardar ${escritos.length + (ultimo == null ? 0 : 1)} na despensa', tipo: TipoBotao.principal, onTap: () {
          if (q.isNotEmpty && ultimo == null) return avisar('Falta tocar no nome do alimento que você escreveu.');
          _guardar(const []);
          guardarCompra(ref, {
            for (final k in [...escritos, if (ultimo != null) ultimo]) nomes.containsKey(k) ? k : chaveDe(k): {'tem': true, 'fora': false, if (!comidas.containsKey(k)) ...{'nome': nome(k), 'grupo': 'novo'}},
          });
        }),
      ],
    ]);
  }
}
