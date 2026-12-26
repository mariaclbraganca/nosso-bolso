import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/plano/falas.dart' show AcaoFala;
import '../../../core/services/api_service.dart' show ApiException;
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../home/widgets/home_fala_time.dart' show FalaDoTime;
import '../../sheets/comum.dart';
import 'icone.dart';

export 'botoes.dart';

/// Cores próprias do módulo Cuidar (as demais são do tema).
abstract final class CorCuidar {
  static const agua = Color(0xFF2F7FB8), aguaFunda = Color(0xFF1F6594), aguaClara = Color(0xFFE4F0F9);
  static const brasa = Color(0xFFB8470F), cinza = Color(0xFFD7D9DF), trilho = Color(0xFFE3E5EA);
  static const menos = Color(0xFF5C7484), coluna = Color(0xFFE8EEF3), neutro = Color(0xFFF1F2F7);
  static const lavandaTexto = Color(0xFF4A3D70);
  static const leituras = [Color(0xFFF9DAD6), Color(0xFFD5E7F6), NBColors.lavandaClara, NBColors.ambarClaro, NBColors.verdeClaro, Color(0xFFF3DCE8)];
}

/// Grava por trás e avisa se não deu. A tela já mostrou a mudança.
Future<bool> tentar(Future<void> Function() acao) async {
  try {
    await acao();
    return true;
  } catch (e) {
    avisar(e is ApiException ? e.detail : 'Não consegui guardar agora. Confira a internet e tente de novo.', erro: true);
    return false;
  }
}

/// Redesenha a cada segundo só o pedaço que mostra o tempo.
class RelogioVivo extends StatefulWidget {
  const RelogioVivo({super.key, required this.builder});
  final Widget Function(BuildContext context, DateTime agora) builder;

  @override
  State<RelogioVivo> createState() => _RelogioVivoState();
}

class _RelogioVivoState extends State<RelogioVivo> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _t.isActive;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}

class BotaoRedondo extends StatelessWidget {
  const BotaoRedondo(this.icone, {super.key, required this.dica, required this.onTap, this.cor = NBColors.cartao, this.frente = NBColors.tinta, this.tamanho = 48});
  final String icone, dica;
  final VoidCallback? onTap;
  final Color cor, frente;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .35 : 1,
        child: Tooltip(
          message: dica,
          child: Semantics(
            button: true,
            label: dica,
            enabled: onTap != null,
            excludeSemantics: true,
            onTap: onTap,
            child: Material(
              color: cor,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox.square(dimension: tamanho, child: Center(child: Icone(icone, cor: frente))),
              ),
            ),
          ),
        ),
      );
}

class CartaoCuidar extends StatelessWidget {
  const CartaoCuidar({super.key, required this.filhos, this.titulo, this.icone, this.onAbrir, this.cor = NBColors.cartao, this.meio = false});
  final List<Widget> filhos;
  final String? titulo, icone;
  final VoidCallback? onAbrir;
  final Color cor;
  final bool meio;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.m),
        child: Material(
          color: cor,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: meio ? CrossAxisAlignment.center : CrossAxisAlignment.stretch, children: [
              if (titulo != null)
                InkWell(
                  onTap: onAbrir,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      if (icone != null) ...[Icone(icone!, cor: NBColors.verde), const SizedBox(width: 10)],
                      Expanded(child: Text(titulo!, style: NBText.secao)),
                      if (onAbrir != null) const Icone('vai', cor: NBColors.tintaSuave),
                    ]),
                  ),
                ),
              ...filhos,
            ]),
          ),
        ),
      );
}

class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: NBColors.verdeClaro, borderRadius: BorderRadius.circular(12)),
        child: Text(texto, style: NBText.rotulo.copyWith(color: NBColors.verdeProfundo)),
      );
}

/// Fala da raposa (alimentação, jejum, saúde) ou de Sweet e Happy (exercícios).
class FalaCuidar extends StatelessWidget {
  const FalaCuidar(this.quem, this.humor, this.texto, {super.key});
  const FalaCuidar.sweet(this.texto, {super.key, this.humor = UnicornMood.love}) : quem = UnicornType.sweet;
  const FalaCuidar.happy(this.texto, {super.key, this.humor = UnicornMood.focus}) : quem = UnicornType.happy;
  const FalaCuidar.raposa(this.texto, {super.key, this.humor = UnicornMood.wave}) : quem = UnicornType.raposa;
  final UnicornType quem;
  final UnicornMood humor;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: FalaDoTime(fala: (quem: quem, humor: humor, texto: texto, acao: AcaoFala.nenhuma)),
      );
}
