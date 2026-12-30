import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/providers/ref_firme.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/comida_lida.dart' show ComidaLida;
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/usuarios_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'ler_comida.dart';
import 'navegacao.dart';

void anotar(WidgetRef ref, MinhaComida m, [String? qual]) {
  ref.read(pratoProvider.notifier).state = Prato(qual: qual ?? refeicaoDaHora(m.agora.hour));
  ref.irComida(TelaComida.registrar);
}

Prato _atual(WidgetRef ref) => ref.read(pratoProvider) ?? Prato(qual: refeicaoDaHora(DateTime.now().hour));

/// Câmera ou galeria, com o combinado de não aparecer gente.
Future<String?> pedirFoto(BuildContext context, WidgetRef ref, String titulo, String texto) async {
  ref = ref.firme;
  final galeria = await abrirFolha<bool>(context, titulo, (c, _) => [
        Text(texto, style: NBText.corpo),
        BotaoLargo('Abrir a câmera', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c, false)),
        BotaoLargo('Escolher uma foto', onTap: () => Navigator.pop(c, true)),
        LinkCuidar('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  if (galeria == null) return null;
  try {
    return (await ref.read(aparelhoProvider).fotografar(galeria: galeria))?.path;
  } catch (_) {
    avisar('Não consegui abrir a câmera. Confira a permissão do aplicativo.', erro: true);
    return null;
  }
}

Future<void> fotografarPrato(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final p = _atual(ref);
  final f = await pedirFoto(context, ref, 'Fotografe o prato ou o cupom', 'De cima, com boa luz e sem pessoas na foto. No cupom, pegue a parte dos produtos e a hora. Para ser lida, a foto passa pela inteligência artificial do Google.');
  if (f == null) return;
  if (p.indice == null && p.foto != null && p.foto != f) ref.read(aparelhoProvider).apagar(p.foto); // a que não deu para ler
  ref.read(pratoProvider.notifier).state = Prato(qual: p.qual, foto: f, lendo: f);
  ref.irComida(TelaComida.lendo);
}

/// Fala do próprio Android; devolve null se não deu ou se a pessoa desistiu.
Future<String?> ouvirFrase(WidgetRef ref, String convite) async {
  try {
    return await ref.read(aparelhoProvider).ouvir(convite);
  } on MissingPluginException {
    avisar('Falar funciona só no celular. Por enquanto, escreva.', erro: true);
  } on PlatformException catch (e) {
    avisar(e.message ?? 'Não consegui ouvir agora. Tente escrever.', erro: true);
  }
  return null;
}

Future<void> falarPrato(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final t = await ouvirFrase(ref, 'Diga o que comeu, como diria para alguém da família');
  if (t == null || !context.mounted) return;
  final r = await lerComida(ref, t);
  if (!context.mounted) return;
  r.itens.isEmpty && r.lidas.isEmpty ? await escreverPrato(context, ref, inicial: t) : await colocarNoPrato(context, ref, r);
}

const _naoReconheci = 'Não reconheci. Tente nomes simples, ou guarde só com este nome, sem calorias.';

Future<void> escreverPrato(BuildContext context, WidgetRef ref, {String inicial = ''}) async {
  ref = ref.firme;
  final campo = TextEditingController(text: inicial);
  String? erro = inicial.isEmpty ? null : _naoReconheci;
  var lendo = false;
  final r = await abrirFolha<Leitura>(context, 'O que você comeu?', (c, mudar) => [
        TextField(
          controller: campo,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
          readOnly: lendo,
          decoration: const InputDecoration(hintText: 'Ex.: 5 biscoitos de queijo e um café', counterText: ''),
        ),
        ErroFolha(erro),
        if (lendo) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: NBColors.verde, backgroundColor: NBColors.afundado)),
        BotaoLargo(lendo ? 'Lendo...' : 'Continuar', tipo: TipoBotao.principal, onTap: lendo ? null : () async {
          if (campo.text.trim().isEmpty) return mudar(() => erro = 'Escreva pelo menos um alimento.');
          mudar(() => (lendo, erro) = (true, null));
          final e = await lerComida(ref, campo.text);
          if (!c.mounted) return;
          if (e.itens.isNotEmpty || e.lidas.isNotEmpty) return Navigator.pop(c, e);
          mudar(() => (lendo, erro) = (false, _naoReconheci));
        }),
        if (erro == _naoReconheci && !lendo)
          BotaoLargo('Guardar só com este nome', onTap: () {
            final t = campo.text.trim();
            if (t.isNotEmpty) Navigator.pop(c, (lidas: [ComidaLida(t.length > 60 ? t.substring(0, 60) : t)], itens: const <String, double>{}, nao: const <String>[], semIA: false));
          }),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  WidgetsBinding.instance.addPostFrameCallback((_) => Future.delayed(const Duration(milliseconds: 400), campo.dispose));
  if (r != null && context.mounted) await colocarNoPrato(context, ref, r);
}

Future<void> lerCodigo(BuildContext context, WidgetRef ref) async {
  ref = ref.firme;
  final codigo = await abrirFolha<String>(context, 'Código de barras', (c, _) => [
        Text('Aponte para o código do produto.', style: NBText.corpo),
        const SizedBox(height: 12),
        ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(height: 260, child: _Leitor((v) => Navigator.pop(c, v)))),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
  if (codigo == null) return;
  final familia = ref.read(perfilUsuarioLogadoProvider).valueOrNull?['familia_id'] as String? ?? '';
  String nome = '';
  try {
    nome = await ref.read(cuidarApiProvider).nomeDoProduto(codigo, familia);
  } catch (_) {/* produto desconhecido ou sem internet */}
  if (!context.mounted) return;
  final r = entender(nome);
  if (r.itens.isNotEmpty) return colocarNoPrato(context, ref, (lidas: const [], itens: {r.itens.keys.first: alimentos[r.itens.keys.first]!.padrao}, nao: const [], semIA: false));
  avisar(nome.isEmpty ? 'Não achei esse produto. Escreva o que é.' : 'Achei "$nome", mas não sei em que grupo entra. Escreva o que é.');
  escreverPrato(context, ref, inicial: nome);
}

class _Leitor extends StatefulWidget {
  const _Leitor(this.onLeu);
  final ValueChanged<String> onLeu;

  @override
  State<_Leitor> createState() => _LeitorState();
}

class _LeitorState extends State<_Leitor> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA]);
  var _leu = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
        controller: _camera,
        errorBuilder: (_, __, ___) => Center(child: Text('Não consegui abrir a câmera.', style: apoio)),
        onDetect: (l) {
          final v = l.barcodes.map((b) => b.rawValue).whereType<String>().where((v) => RegExp(r'^\d{8,14}$').hasMatch(v)).firstOrNull;
          if (v == null || _leu) return;
          _leu = true;
          widget.onLeu(v);
        },
      );
}
