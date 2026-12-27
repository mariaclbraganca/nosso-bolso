import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/mente_provider.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../core/services/aparelho_cuidar.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajuda_mente.dart';
import 'mente_screen.dart';

/// Ouve pela voz do celular; o que foi dito entra no campo.
Future<void> falarNoCampo(WidgetRef ref, TextEditingController c, String convite) async {
  try {
    final t = await ref.read(aparelhoProvider).ouvir(convite);
    if (t != null && t.trim().isNotEmpty) c.text = c.text.trim().isEmpty ? t.trim() : '${c.text.trim()} ${t.trim()}';
  } catch (_) {
    avisar('Este celular não conseguiu ouvir. Você pode escrever.');
  }
}

/// Fala ou escreve, e o Rabbit guarda. [voltarSo] volta para quem chamou.
class TirarPreocupacao extends ConsumerStatefulWidget {
  const TirarPreocupacao({super.key, this.voltarSo = false});
  final bool voltarSo;

  @override
  ConsumerState<TirarPreocupacao> createState() => _TirarPreocupacaoState();
}

class _TirarPreocupacaoState extends ConsumerState<TirarPreocupacao> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _segue() async {
    final t = _c.text.trim();
    if (t.isEmpty) return avisar('Fale ou escreva uma coisa primeiro. Pode ser só uma palavra.');
    if (pedeAjuda(t)) {
      await abrirTela(context, const FalarComAlguem());
      return;
    }
    final fim = await abrirTela<bool>(context, _OQueFazer(t));
    if (fim != true || !mounted) return;
    widget.voltarSo ? Navigator.pop(context) : voltarParaMente(context);
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Tirar uma preocupação da cabeça', filhos: [
        const FalaRabbit('Fale ou escreva. Depois a gente decide o que fazer.',
            humor: UnicornMood.thinking, mais: 'Quando a preocupação fica escrita, a cabeça não precisa segurar. Escreva do seu jeito, sem se preocupar com erros. Só você vê.'),
        CampoGrande(_c, pergunta: 'O que está preocupando você?', linhas: 3, limite: 400, foco: false),
        BotaoLargo('Falar', onTap: () => falarNoCampo(ref, _c, 'O que está preocupando você?')),
        BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: _segue),
      ]);
}

class _OQueFazer extends ConsumerWidget {
  const _OQueFazer(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void fim(String dito) {
      Navigator.pop(context, true);
      avisar(dito);
    }

    return TelaSimples('O que fazer com isso?', filhos: [
      CartaoCuidar(filhos: [
        Text('Você disse:', style: apoio),
        Text(texto, style: NBText.corpo.copyWith(fontSize: 19, height: 1.35)),
        LinkCuidar('Mudar o texto', onTap: () => Navigator.pop(context)),
      ]),
      const FalaRabbit('Escolha o que fazer.'),
      Resposta('Me lembrar amanhã de manhã', texto: 'Eu mostro às 9h, uma vez só', onTap: () {
        ref.guardarPreocupacao(texto, amanha: true);
        fim('Combinado. Amanhã, às 9h, eu lembro você.');
      }),
      Resposta('Escolher um passo pequeno', texto: 'Uma coisa que leva menos de 5 minutos', onTap: () async {
        if (await abrirTela<bool>(context, PassoPequeno(texto, volta: true)) == true && context.mounted) Navigator.pop(context, true);
      }),
      Resposta('Só deixar guardado', texto: 'Não faço mais nada com isso', onTap: () {
        ref.guardarPreocupacao(texto);
        fim('Guardado. Pode soltar da cabeça.');
      }),
      Resposta('Apagar', texto: 'Às vezes só escrever já basta', onTap: () => fim('Apagado.')),
    ]);
  }
}

/// O passo entra no Seu dia; a preocupação, não.
class PassoPequeno extends ConsumerWidget {
  const PassoPequeno(this.texto, {super.key, this.volta = false});
  final String texto;
  final bool volta;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TelaSimples('Escolher um passo pequeno', filhos: [
        const FalaRabbit('Não precisa resolver tudo. Qual destas coisas já ajuda?'),
        CartaoCuidar(filhos: [Text('Sua preocupação:', style: apoio), Text(texto, style: NBText.corpo)]),
        for (final p in passosPequenos)
          Resposta(p, onTap: () {
            ref.porNoDia((chave: 'passo:$p', de: 'Você pediu', titulo: p));
            volta ? Navigator.pop(context, true) : voltarParaMente(context);
            avisar('Coloquei no Seu dia: ${p.toLowerCase()}.');
          }),
        LinkCuidar('Nenhuma destas', onTap: () => Navigator.pop(context)),
      ]);
}
