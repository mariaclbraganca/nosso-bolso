import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/exames.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/icone.dart';
import '../pecas/pecas.dart';

enum TelaComida { hoje, despensa, registrar, semana, meu, lendo, prato, cupomPrato, fotoCaiu, perguntas, retrato, exames, exameLendo, exameConferir, exameDetalhe, exameRepetir, exameComparar, exameMetas, exameMeta, nutrientes, nutriente, familia, receitas, receita, receitaEditar,
  comer, tipoComida, ingredientes, semIngrediente, cozinhar, comidaPronta, compras, fotoCupom, cupomLendo, cupomConferir, cupomCaiu, escreverCompras, casaTem, mercado, comoAjudo,
  planoInicio, planoSei, planoLista, planoPergunta, plano, planoTroca, planoTrocas, planoEntendi, planoFolha }

/// De cada tela da Despensa, para onde o voltar leva.
const voltaDaDespensa = {
  TelaComida.comer: TelaComida.despensa, TelaComida.tipoComida: TelaComida.comer, TelaComida.ingredientes: TelaComida.comer, TelaComida.semIngrediente: TelaComida.ingredientes,
  TelaComida.cozinhar: TelaComida.ingredientes, TelaComida.comidaPronta: TelaComida.cozinhar, TelaComida.compras: TelaComida.despensa, TelaComida.fotoCupom: TelaComida.compras,
  TelaComida.cupomLendo: TelaComida.despensa, TelaComida.cupomConferir: TelaComida.despensa, TelaComida.cupomCaiu: TelaComida.despensa, TelaComida.escreverCompras: TelaComida.compras,
  TelaComida.casaTem: TelaComida.despensa, TelaComida.mercado: TelaComida.casaTem, TelaComida.comoAjudo: TelaComida.despensa,
};

/// O mesmo para as telas do plano alimentar.
const voltaDoPlano = {
  TelaComida.planoInicio: TelaComida.meu, TelaComida.planoSei: TelaComida.planoInicio, TelaComida.planoLista: TelaComida.planoInicio, TelaComida.planoPergunta: TelaComida.planoInicio,
  TelaComida.plano: TelaComida.semana, TelaComida.planoTroca: TelaComida.plano, TelaComida.planoTrocas: TelaComida.plano, TelaComida.planoEntendi: TelaComida.plano, TelaComida.planoFolha: TelaComida.plano,
};

/// A receita foi aberta pelo plano: o voltar leva de volta para ele.
final veioDoPlanoProvider = StateProvider<bool>((_) => false);
const _daReceita = {TelaComida.receita, TelaComida.ingredientes, TelaComida.semIngrediente, TelaComida.cozinhar, TelaComida.comidaPronta};
TelaComida? voltaParaPlano(TelaComida t, bool veio) => veio && (t == TelaComida.receita || t == TelaComida.ingredientes) ? TelaComida.plano : null;

final telaComidaProvider = StateProvider<TelaComida>((_) => TelaComida.hoje);

/// O comentário depois de guardar e o que perguntar que acabou.
final avisoComidaProvider = StateProvider<({String texto, List<String> acabou})?>((_) => null);

/// Qual ideia mostrar, quando a pessoa pede outra.
final trocaIdeiaProvider = StateProvider<int>((_) => 0);

/// Pergunta da anamnese aberta, e se veio do "Mudar" no retrato.
final perguntaProvider = StateProvider<({int n, bool so, bool fim})>((_) => (n: 0, so: false, fim: false));

final marcadorProvider = StateProvider<String>((_) => 'ferr');

/// A coleta aberta na comparação.
final coletaProvider = StateProvider<DateTime?>((_) => null);
final receitaAbertaProvider = StateProvider<String?>((_) => null);

/// O exame lido, antes de a pessoa conferir.
class ExameLido {
  const ExameLido(this.data, this.itens, {this.duvidas = const {}});
  final DateTime? data;
  final Map<String, Resultado> itens;
  final Set<String> duvidas;
}

final exameLidoProvider = StateProvider<ExameLido?>((_) => null);

/// A refeição que está sendo montada ou corrigida.
class Prato {
  const Prato({required this.qual, this.itens = const {}, this.nome, this.foto, this.lendo, this.quem = 'eu', this.com = const [], this.indice, this.dia, this.nao = const [], this.receita, this.pesados = const {}, this.contados = const {}, this.semIA = false, this.aprendeu, this.doCupom = false, this.hora = ''});
  final String qual, quem;
  final Itens itens;

  /// Nome guardado: vale enquanto os alimentos forem os mesmos.
  final String? nome;

  /// Foto no celular; [lendo] é a que ainda vai ser lida.
  final String? foto, lendo, receita;
  final List<String> com, nao;

  /// Posição na lista do [dia], quando é correção.
  final int? indice;
  final DateTime? dia;

  /// Os que têm peso certo, e quantas unidades a pessoa disse que comeu.
  final Set<String> pesados;
  final Map<String, double> contados;

  /// A IA não respondeu; e a comida que acabou de ganhar um peso para as próximas vezes.
  final bool semIA;
  final String? aprendeu;

  /// Comida comprada pronta: o peso e a [hora] vêm do papel.
  final bool doCupom;
  final String hora;

  Prato copia({String? qual, Itens? itens, String? quem, List<String>? com, List<String>? nao, Set<String>? pesados, String? aprendeu, bool manterNome = true}) => Prato(
      qual: qual ?? this.qual, itens: itens ?? this.itens, nome: manterNome ? nome : null, foto: foto, quem: quem ?? this.quem, com: com ?? this.com,
      indice: indice, dia: dia, nao: nao ?? this.nao, receita: receita, pesados: pesados ?? this.pesados, contados: contados, semIA: semIA, aprendeu: aprendeu ?? this.aprendeu, doCupom: doCupom, hora: hora);

  String get titulo => nome ?? nomeDoPrato(itens);
}

final pratoProvider = StateProvider<Prato?>((_) => null);

/// O tipo de comida pedido; null segue a hora do dia.
final tipoComidaProvider = StateProvider<String?>((_) => null);

/// O ingrediente que a pessoa disse que não tem.
final semQualProvider = StateProvider<String>((_) => '');

/// A frase da raposa na volta à Despensa, depois de guardar ou terminar.
final recadoDespensaProvider = StateProvider<String?>((_) => null);

extension IrComida on WidgetRef {
  void irComida(TelaComida t) {
    if (t != TelaComida.despensa) read(recadoDespensaProvider.notifier).state = null;
    if (t != TelaComida.hoje) read(avisoComidaProvider.notifier).state = null;
    if (!_daReceita.contains(t)) read(veioDoPlanoProvider.notifier).state = false;
    read(telaComidaProvider.notifier).state = t;
  }
}

class TopoComida extends ConsumerWidget {
  const TopoComida(this.titulo, {super.key, this.para = TelaComida.hoje, this.onVoltar, this.fim});
  final String titulo;
  final TelaComida para;
  final VoidCallback? onVoltar;
  final Widget? fim;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          BotaoRedondo('volta', dica: 'Voltar', onTap: onVoltar ?? () => ref.irComida(para)),
          const SizedBox(width: 10),
          Expanded(child: Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 24, height: 1.2))),
          if (fim != null) fim!,
        ]),
      );
}

/// Barra de baixo, com a câmera no meio.
class BarraComida extends ConsumerWidget {
  const BarraComida({super.key, required this.onRegistrar});
  final VoidCallback onRegistrar;
  static const _itens = [
    (TelaComida.hoje, 'Hoje', 'dia'),
    (TelaComida.despensa, 'Despensa', 'cesta'),
    (TelaComida.registrar, 'Registrar', 'camera'),
    (TelaComida.semana, 'Semana', 'folha'),
    (TelaComida.meu, 'Meu', 'eu'),
  ];

  static TelaComida _aba(TelaComida t) => switch (t) {
        TelaComida.receitas || TelaComida.receita => TelaComida.despensa,
        TelaComida.exames || TelaComida.exameDetalhe || TelaComida.retrato || TelaComida.nutrientes || TelaComida.nutriente => TelaComida.meu,
        TelaComida.planoInicio || TelaComida.planoSei || TelaComida.planoLista => TelaComida.meu,
        TelaComida.familia => TelaComida.hoje,
        _ => voltaDaDespensa.containsKey(t) ? TelaComida.despensa : voltaDoPlano.containsKey(t) ? TelaComida.semana : t,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ativa = _aba(ref.watch(telaComidaProvider));
    return Material(
      color: NBColors.cartao,
      child: SafeArea(
        top: false,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (tela, nome, icone) in _itens)
            Expanded(
              child: Semantics(
                button: true,
                selected: ativa == tela,
                child: InkWell(
                  onTap: () => tela == TelaComida.registrar ? onRegistrar() : ref.irComida(tela),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 70),
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: ativa == tela ? NBColors.verde : NBColors.linha, width: ativa == tela ? 3 : 1))),
                    child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
                      if (tela == TelaComida.registrar)
                        Container(
                          width: 46,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: NBColors.verde, borderRadius: BorderRadius.circular(17)),
                          child: Icone(icone, cor: Colors.white),
                        )
                      else
                        Icone(icone, cor: ativa == tela ? NBColors.verde : NBColors.tintaSuave),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(nome, style: NBText.rotulo.copyWith(fontSize: 13, color: ativa == tela ? NBColors.verde : NBColors.tintaSuave)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
