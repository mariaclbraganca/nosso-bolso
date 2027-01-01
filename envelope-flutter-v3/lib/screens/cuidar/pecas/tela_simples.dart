import 'package:flutter/material.dart';
import '../../../ui/theme/nb_theme.dart';
import 'icone.dart';
import 'linhas.dart';
import 'paleta.dart';
import 'pecas.dart';

export '../alimentacao/despensa/guia.dart' show BotaoGrande;
export 'guia_fala.dart';
export 'icone.dart';
export 'linhas.dart';
export 'paleta.dart';
export 'pecas.dart';

/// Abre uma tela por cima; o voltar do celular fecha só ela.
Future<T?> abrirTela<T>(BuildContext context, Widget tela) => Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => tela));

/// Volta até a tela em que o caminho começou.
void voltarAte(BuildContext context, String nome) => Navigator.of(context).popUntil((r) => r.settings.name == nome || r.isFirst);

/// Tela com o título dizendo o que ela faz e uma coluna que rola.
class TelaSimples extends StatelessWidget {
  const TelaSimples(this.titulo, {super.key, required this.filhos, this.onVoltar, this.passo, this.fundo, this.fim});
  final String titulo;
  final List<Widget> filhos;

  /// Volta um passo dentro da própria tela, em vez de fechar.
  final VoidCallback? onVoltar;

  /// (parte atual, total).
  final (int, int)? passo;
  final Color? fundo;

  /// Um botão ao lado do título.
  final Widget? fim;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: onVoltar == null,
        onPopInvokedWithResult: (saiu, _) {
          if (!saiu) onVoltar?.call();
        },
        child: Scaffold(
          backgroundColor: fundo ?? Paleta.de(context).fundo,
          body: SafeArea(
            child: SingleChildScrollView(
              key: ValueKey((titulo, passo)),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      BotaoRedondo('volta', dica: 'Voltar', onTap: onVoltar ?? () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 10),
                      Expanded(child: Semantics(header: true, child: Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 24, height: 1.2)))),
                      if (fim != null) fim!,
                    ]),
                    const SizedBox(height: 12),
                    if (passo != null) PontosDePasso(passo!.$1, passo!.$2),
                    ...filhos,
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Em que parte a pessoa está.
class PontosDePasso extends StatelessWidget {
  const PontosDePasso(this.n, this.total, {super.key});
  final int n, total;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Parte $n de $total',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(children: [
            for (var i = 0; i < total; i++)
              Expanded(
                child: Container(
                  height: 8,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                  decoration: BoxDecoration(color: i < n ? Paleta.de(context).forte : Paleta.de(context).linha, borderRadius: BorderRadius.circular(4)),
                ),
              ),
          ]),
        ),
      );
}

/// Uma resposta que se escolhe com um toque; [marcada] mostra o certo.
class Resposta extends StatelessWidget {
  const Resposta(this.titulo, {super.key, this.texto = '', this.marcada, required this.onTap});
  final String titulo, texto;
  final bool? marcada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          button: true,
          selected: marcada,
          child: Material(
            color: marcada == true ? Paleta.de(context).clara : NBColors.cartao,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: marcada == true ? Paleta.de(context).forte : Paleta.de(context).linha, width: marcada == true ? 2 : 1.5)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 58),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [
                    Expanded(
                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(titulo, style: forte.copyWith(fontSize: 17)),
                        if (texto.isNotEmpty) Text(texto, style: apoio),
                      ]),
                    ),
                    if (marcada == true) Icone('ok', cor: Paleta.de(context).forte),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// "Limite do mês ......... R$ 1.500".
class Par extends StatelessWidget {
  const Par(this.nome, this.valor, {super.key});
  final String nome, valor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        // Letra grande em celular pequeno: o valor desce, para não quebrar palavra.
        child: MediaQuery.textScalerOf(context).scale(1) > 1.3 && MediaQuery.sizeOf(context).width < 400
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nome, style: NBText.corpo), Text(valor, style: forte)])
            : Row(children: [
                Expanded(child: Text(nome, style: NBText.corpo)),
                const SizedBox(width: 12),
                Expanded(child: Text(valor, textAlign: TextAlign.end, style: forte)),
              ]),
      );
}

/// Observação pequena no fim da tela.
class Nota extends StatelessWidget {
  const Nota(this.texto, {super.key, this.meio = false});
  final String texto;
  final bool meio;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(texto, textAlign: meio ? TextAlign.center : null, style: apoio));
}
