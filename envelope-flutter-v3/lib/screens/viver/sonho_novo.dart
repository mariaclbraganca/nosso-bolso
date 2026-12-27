import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';

/// Uma pergunta: qual é o sonho.
class SonhoNovo extends ConsumerStatefulWidget {
  const SonhoNovo({super.key});

  @override
  ConsumerState<SonhoNovo> createState() => _SonhoNovoState();
}

class _SonhoNovoState extends ConsumerState<SonhoNovo> {
  final _nome = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Anotar um sonho novo', passo: (1, 2), filhos: [
        CampoGrande(_nome, pergunta: 'Qual é o sonho?', exemplo: 'Exemplo: aprender uma música', limite: 60),
        ValueListenableBuilder(
          valueListenable: _nome,
          builder: (_, v, __) => BotaoLargo('Continuar',
              tipo: TipoBotao.principal,
              onTap: v.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                      builder: (_) => PassoDoSonho(Sonho(chave: 'sonho-${DateTime.now().millisecondsSinceEpoch}', nome: v.text.trim()), novo: true)))),
        ),
      ]);
}

/// Uma pergunta: qual é o próximo passo, bem pequeno.
class PassoDoSonho extends ConsumerStatefulWidget {
  const PassoDoSonho(this.sonho, {super.key, this.novo = false});
  final Sonho sonho;
  final bool novo;

  @override
  ConsumerState<PassoDoSonho> createState() => _PassoDoSonhoState();
}

class _PassoDoSonhoState extends ConsumerState<PassoDoSonho> {
  final _passo = TextEditingController();

  @override
  void dispose() {
    _passo.dispose();
    super.dispose();
  }

  Future<void> _guardar(String passo) async {
    final nav = Navigator.of(context);
    if (await tentar(() => ref.read(sonhosProvider.notifier).guardar(widget.sonho.com(passo: passo))) && mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) => TelaSimples(widget.sonho.nome, passo: widget.novo ? (2, 2) : null, filhos: [
        CampoGrande(_passo, pergunta: 'Qual é o próximo passo, bem pequeno?', exemplo: 'Exemplo: escolher o dia', limite: 120),
        ValueListenableBuilder(
            valueListenable: _passo, builder: (_, v, __) => BotaoLargo('Guardar este passo', tipo: TipoBotao.principal, onTap: v.text.trim().isEmpty ? null : () => _guardar(v.text.trim()))),
        if (widget.novo) LinkCuidar('Guardar sem escolher um passo', onTap: () => _guardar('')),
      ]);
}
