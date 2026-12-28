import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter, LengthLimitingTextInputFormatter;
import '../../../core/cuidar/alimentos.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';

/// Uma comida do prato: o número da balança se escreve tocando nos gramas.
/// Para quem sofre com números fica só a medida caseira.
class LinhaGramas extends StatelessWidget {
  const LinhaGramas(this.k, this.v, {super.key, required this.onMudou, this.semNumeros = false, this.traco = true});
  final String k;
  final double v;
  final bool semNumeros, traco;

  /// Recebe a quantidade nova, em medidas; zero tira a comida.
  final ValueChanged<double> onMudou;

  double _passo(bool mais) => semNumeros ? v + alimentos[k]!.passo * (mais ? 1 : -1) : tocarGramas(k, v, mais: mais);

  @override
  Widget build(BuildContext context) {
    final a = alimentos[k]!, caseira = medidaCaseira(k, v);
    Widget botao(bool mais) =>
        BotaoRedondo(mais ? 'mais' : 'menos', dica: '${mais ? 'Mais' : 'Menos'} ${a.nome}', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, onTap: () => onMudou(_passo(mais)));
    return Container(
      decoration: BoxDecoration(border: traco ? const Border(top: BorderSide(color: NBColors.linha)) : null),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(a.nome, style: forte),
        Text(semNumeros ? caseira : caseira.isEmpty ? 'Um pouquinho' : 'Mais ou menos $caseira', style: apoio),
        const SizedBox(height: 6),
        Row(children: [
          botao(false),
          Expanded(
            child: semNumeros
                ? const SizedBox.shrink()
                : Semantics(
                    button: true,
                    label: '${a.nome}: ${gramas(k, v)} gramas. Escrever o peso',
                    excludeSemantics: true,
                    child: TextButton(
                      onPressed: () async {
                        final g = await escreverGramas(context, k, gramas(k, v));
                        if (g != null) onMudou(deGramas(k, g));
                      },
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      child: Text(medida(k, v), style: grande.copyWith(color: NBColors.verdeProfundo, decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted)),
                    ),
                  ),
          ),
          botao(true),
        ]),
      ]),
    );
  }
}

/// O número que apareceu na balança.
Future<int?> escreverGramas(BuildContext context, String k, int atual) async {
  final campo = TextEditingController(text: '$atual')..selection = TextSelection(baseOffset: 0, extentOffset: '$atual'.length);
  String? erro;
  final g = await abrirFolha<int>(context, 'Quantos gramas de ${alimentos[k]!.nome.toLowerCase()}?', (c, mudar) {
    void pronto() {
      final n = int.tryParse(campo.text) ?? 0;
      if (n > 0 && n <= gramasMaximo) return Navigator.pop(c, n);
      mudar(() => erro = n == 0 ? 'Escreva o número da balança.' : 'Confira o número: o máximo é $gramasMaximo g por comida.');
    }

    return [
      Text('Ponha o prato vazio na balança e zere. Depois ponha a comida.', style: NBText.corpo),
      const SizedBox(height: 12),
      TextField(
        controller: campo,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
        textAlign: TextAlign.center,
        style: NBText.tituloTela,
        decoration: const InputDecoration(labelText: 'Peso na balança', suffixText: 'g'),
        onSubmitted: (_) => pronto(),
      ),
      ErroFolha(erro),
      BotaoLargo('Usar este peso', tipo: TipoBotao.principal, onTap: pronto),
      BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
    ];
  });
  WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 400), campo.dispose));
  return g;
}
