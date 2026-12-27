import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';

/// Letra, voz, personagens e perguntas por vez. Cada pessoa tem as suas.
class AjudasTela extends ConsumerWidget {
  const AjudasTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajudasProvider);
    return TelaSimples('Escolher minhas ajudas', filhos: [
      const GuiaFala(UnicornType.astrix, 'Mude e veja na hora como fica.', mais: 'Cada pessoa da casa escolhe as suas. O que você mudar aqui vale só para a sua conta, no aplicativo todo.'),
      Text('Tamanho da letra', style: grande),
      const SizedBox(height: 8),
      Fichas({for (final (i, n) in Ajudas.letras.indexed) '$i': n}, marcadas: ['${a.letra}'], onTap: (k) => ref.mudarAjuda('letra', int.parse(k))),
      const SizedBox(height: 16),
      CartaoCuidar(filhos: [
        Chave('Botão de ouvir', 'Lê a fala em voz alta', ligada: a.voz, onMudou: (v) => ref.mudarAjuda('voz', v)),
        Chave('Desenho dos personagens', 'A fala continua, só o desenho some', ligada: a.boneco, onMudou: (v) => ref.mudarAjuda('boneco', v)),
        Chave('Uma pergunta por vez ao registrar', 'Desligado, tudo fica em uma tela só', ligada: a.passoAPasso('lancar'), onMudou: (v) => ref.mudarAjuda('passos_lancar', v)),
      ]),
      const Nota('Cada pessoa da casa tem a sua escolha.'),
    ]);
  }
}
