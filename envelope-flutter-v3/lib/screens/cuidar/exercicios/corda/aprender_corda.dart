import 'package:flutter/material.dart';
import '../../pecas/tela_simples.dart';
import '../ultrax_fala.dart';
import 'cena_corda.dart';

/// Cinco passos, um por tela. O Ultrax mostra devagar.
const passosDaCorda = <(String, String, GestoCorda)>[
  ('A corda do seu tamanho', 'Pise no meio da corda e puxe as pontas. Elas devem chegar perto do peito.', GestoCorda.parado),
  ('Pule sem corda', 'Pule baixinho, com os dois pés juntos. Caia na ponta dos pés, com os joelhos macios.', GestoCorda.marcha),
  ('Gire só com o punho', 'Segure as duas pontas em uma mão. Gire ao lado do corpo e pule quando a corda bater no chão.', GestoCorda.devagar),
  ('Um pulo e pare', 'Agora com as duas mãos. Passe a corda, pule uma vez e pare. Repita até ficar fácil.', GestoCorda.devagar),
  ('Três pulos seguidos', 'Conseguiu um? Tente três. Tropeçar faz parte: ajeite a corda e continue.', GestoCorda.pula),
];

class AprenderCorda extends StatefulWidget {
  const AprenderCorda({super.key});

  @override
  State<AprenderCorda> createState() => _AprenderCordaState();
}

class _AprenderCordaState extends State<AprenderCorda> {
  var _n = 0;

  @override
  Widget build(BuildContext context) {
    final (titulo, texto, gesto) = passosDaCorda[_n];
    final fim = _n == passosDaCorda.length - 1;
    return TelaSimples(titulo, passo: (_n + 1, passosDaCorda.length), onVoltar: _n == 0 ? null : () => setState(() => _n--), filhos: [
      FalaUltrax(texto, sozinho: true),
      CenaCorda(lugar: 0, gesto: gesto, altura: 280),
      BotaoLargo(fim ? 'Quero jogar' : 'Já consegui. Próximo', tipo: TipoBotao.principal, onTap: () => fim ? Navigator.of(context).pop() : setState(() => _n++)),
      const Nota('Pode ficar em um passo por vários dias.', meio: true),
    ]);
  }
}
