import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../ui/unicorn/rabbit_painter.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajuda_mente.dart';
import 'mente_screen.dart';

/// Coisas boas guardadas. Cada uma vira um ovo colorido.
class CoisasBoasTela extends ConsumerStatefulWidget {
  const CoisasBoasTela({super.key});

  @override
  ConsumerState<CoisasBoasTela> createState() => _CoisasBoasTelaState();
}

class _CoisasBoasTelaState extends ConsumerState<CoisasBoasTela> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _guardar(String t) {
    final antes = ref.read(menteProvider).boas;
    ref.guardarBoa(t);
    avisar('Guardei. Virou um ovo colorido.', desfazer: () => ref.trocarBoas(antes));
  }

  void _escrita() {
    final t = _c.text.trim();
    if (t.isEmpty) return avisar('Escreva uma coisa boa ou toque em uma das opções.');
    if (pedeAjuda(t)) {
      abrirTela(context, const FalarComAlguem());
      return;
    }
    _guardar(t);
    _c.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final boas = ref.watch(menteProvider).boas;
    return TelaSimples('Guardar uma coisa boa', filhos: [
      const FalaRabbit('Teve alguma coisa boa hoje? Pode ser bem pequena. Toque para guardar.',
          humor: UnicornMood.celebrate, mais: 'Pode ser bem pequena, como um café gostoso. Cada ovo colorido é uma coisa boa que você guardou. Em um dia difícil, pode ser bom reler. Só abro se você quiser.'),
      Fichas({for (final b in coisasBoas) b: b}, marcadas: const [], onTap: _guardar),
      const SizedBox(height: 18),
      CampoGrande(_c, pergunta: 'Outra coisa boa (se quiser)', limite: 120, foco: false),
      BotaoLargo('Guardar o que escrevi', onTap: _escrita),
      const SizedBox(height: 16),
      CartaoCuidar(titulo: 'O que você já guardou', filhos: [
        Text(boas.isEmpty ? 'Nada por enquanto. Tudo bem não ter hoje.' : 'Cada ovo é uma coisa boa.', style: apoio),
        for (final (i, b) in boas.take(30).indexed)
          Linha(b,
              traco: i > 0,
              inicio: OvoColorido(rosa: (boas.length - i).isEven),
              fim: TextButton(
                  onPressed: () {
                    ref.trocarBoas([...boas]..removeAt(i));
                    avisar('Apagado.', desfazer: () => ref.trocarBoas(boas));
                  },
                  child: const Text('Apagar'))),
      ]),
      LinkCuidar('Hoje não teve, e tudo bem', onTap: () => Navigator.pop(context)),
    ]);
  }
}
