import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/desafios.dart';
import '../../../core/providers/fotos_passeio_provider.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../alimentacao/entradas_comida.dart' show ouvirFrase;
import '../../../core/providers/treino_provider.dart';
import '../exercicios/ultrax_fala.dart';
import '../pecas/campo_grande.dart';
import '../pecas/tela_simples.dart';
import 'desafios_tela.dart';
import 'mural_tela.dart';
import 'oferta_drive.dart';

/// O exercício da foto: o que está em andamento ou o último de hoje.
String tipoDaFoto(MeuTreino? m) => switch (m?.andando) {
      final a? => a.bike ? 'bicicleta' : 'caminhada',
      _ => m?.deHoje.where((t) => t.treino).lastOrNull?.pratica ?? '',
    };

/// Tira a foto do passeio e já guarda. [guardar]: a original limpa;
/// [mostrar]: a cópia menor, para o mural. null = desistiu ou não deu.
Future<({Uint8List mostrar})?> tirarFotoDoPasseio(WidgetRef ref) async {
  if (kIsWeb) {
    avisar('A foto do passeio é tirada pelo app do celular.');
    return null;
  }
  ref = ref.firme;
  final a = ref.read(aparelhoProvider);
  try {
    final f = await a.fotografar(largura: 2400);
    if (f == null) return null;
    final grande = await a.limparFoto(f.path, lado: 2048), menor = await a.limparFoto(f.path, lado: 1080);
    await a.apagar(f.path);
    if (grande == null || menor == null) throw 'foto';
    final fotos = ref.read(fotosPasseioProvider.notifier);
    await fotos.guardar(grande, tipo: tipoDaFoto(ref.read(meuTreinoProvider)));
    unawaited(fotos.mandarPendentes());
    return (mostrar: menor);
  } catch (_) {
    avisar('Não consegui preparar a foto. Tente de novo.', erro: true);
    return null;
  }
}

class FotoDesafio extends ConsumerStatefulWidget {
  const FotoDesafio(this.desafio, {super.key});
  final String desafio;

  @override
  ConsumerState<FotoDesafio> createState() => _FotoDesafioState();
}

class _FotoDesafioState extends ConsumerState<FotoDesafio> {
  Uint8List? _foto;
  var _indo = false;

  Future<void> _tirar() async {
    setState(() => _indo = true);
    final f = await tirarFotoDoPasseio(ref);
    if (mounted) setState(() {
        _foto = f?.mostrar ?? _foto;
        _indo = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final f = _foto;
    return TelaSimples(nomeNoMural(widget.desafio), filhos: [
      FalaUltrax(f == null ? 'Pare em um lugar seguro. Mostre o caminho, não precisa aparecer.' : 'Que lugar! Ficou bonita.'),
      if (_indo) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (f != null && !_indo) ...[
        FotoMural(f),
        BotaoLargo('Usar esta foto', tipo: TipoBotao.principal, onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PostarTela(widget.desafio, foto: f)))),
        BotaoLargo('Tirar outra', onTap: _tirar),
        const SizedBox(height: 14),
        const OfertaDrive(),
      ] else if (!_indo)
        BotaoLargo('Abrir a câmera', tipo: TipoBotao.principal, onTap: _tirar),
      const SizedBox(height: 14),
      const CartaoCuidar(titulo: 'Antes de mostrar', cor: NBColors.ambarClaro, filhos: [
        Pontos(['Sem o portão de casa e sem placa de carro.', 'Outras pessoas só se elas deixarem.', 'Eu apago da foto o lugar escondido que o celular grava.']),
      ]),
    ]);
  }
}

class FotoMural extends StatelessWidget {
  const FotoMural(this.bytes, {super.key, this.nome = 'Sua foto'});
  final Uint8List bytes;
  final String nome;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(bytes, semanticLabel: nome, width: double.infinity, fit: BoxFit.fitWidth, gaplessPlayback: true, cacheWidth: 1080,
            errorBuilder: (_, __, ___) => Container(height: 120, color: NBColors.verdeClaro, alignment: Alignment.center, child: Text('A foto não abriu', style: apoio))),
      );
}

/// Contar para a família é opcional. Vai só a foto, a frase e o nome do desafio.
class PostarTela extends ConsumerStatefulWidget {
  const PostarTela(this.desafio, {super.key, this.foto});
  final String desafio;
  final Uint8List? foto;

  @override
  ConsumerState<PostarTela> createState() => _PostarTelaState();
}

class _PostarTelaState extends ConsumerState<PostarTela> {
  final _texto = TextEditingController();
  late final _chave = 'm${DateTime.now().microsecondsSinceEpoch}';
  var _frase = '', _escrever = false, _indo = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _falar() async {
    final t = await ouvirFrase(ref, 'Diga a sua frase');
    if (t == null || !mounted) return;
    setState(() => _escrever = true);
    _texto.text = t;
  }

  Future<void> _por() async {
    final t = _escrever ? _texto.text.trim() : _frase, r = ref.firme, f = widget.foto;
    if (t.isEmpty) return avisar('Escolha ou escreva uma frase.');
    setState(() => _indo = true);
    final foi = await tentar(() => r.porNoMural(_chave, {'desafio': widget.desafio, 'texto': t, if (f != null) 'foto': base64Encode(f)}));
    if (!mounted) return;
    setState(() => _indo = false);
    if (!foi) return;
    r.concluirDesafio(widget.desafio);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MuralTela()));
    avisar('Está no mural.', desfazer: () => tentar(() => r.tirarDoMural(_chave)));
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Contar para a família?', filhos: [
        const GuiaFala(UnicornType.sweet, 'Você conseguiu! Quer mostrar? Só se quiser.', humor: UnicornMood.celebrate),
        if (widget.foto != null) FotoMural(widget.foto!),
        const SizedBox(height: 14),
        CartaoCuidar(titulo: 'Escolha uma frase', filhos: [
          Fichas({for (final x in frasesDoMural) x: x}, marcadas: [if (!_escrever) _frase], onTap: (k) => setState(() {
                    _frase = k;
                    _escrever = false;
                  })),
          if (_escrever) ...[
            const SizedBox(height: 12),
            CampoGrande(_texto, pergunta: 'O que você quer contar?', limite: 120, linhas: 2, foco: false),
          ],
          BotaoLargo('Falar a minha', onTap: _falar),
          if (!_escrever) BotaoLargo('Escrever a minha', onTap: () => setState(() => _escrever = true)),
        ]),
        if (_indo) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())) else ...[
          BotaoLargo('Pôr no mural da família', tipo: TipoBotao.principal, onTap: _por),
          BotaoLargo('Guardar só para mim', onTap: () {
            ref.concluirDesafio(widget.desafio);
            avisar(widget.foto == null ? 'Guardado só para você.' : 'A foto ficou só com você.');
            Navigator.pop(context);
          }),
        ],
        const Nota('Vai só a foto, a frase e o nome do desafio. Tempo, distância, dor e humor não vão.'),
      ]);
}
