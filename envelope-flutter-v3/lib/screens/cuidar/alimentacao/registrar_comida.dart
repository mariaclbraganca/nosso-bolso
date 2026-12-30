import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/cupom_comida.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/services/aparelho_cuidar.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../jejum/folhas_dia.dart' show grade3;
import '../pecas/icone.dart';
import '../pecas/foto_arquivo.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'cupom_prato.dart' show cupomPratoProvider;
import 'entradas_comida.dart';
import 'guardar_comida.dart';
import 'navegacao.dart';

class RegistrarComida extends ConsumerWidget {
  const RegistrarComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(pratoProvider) ?? Prato(qual: refeicaoDaHora(m.agora.hour));
    Prato pronto(({String n, Itens i}) s) => Prato(qual: p.qual, itens: s.i, nome: s.n);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Registrar'),
      raposaNa('registrar'),
      grade3([
        for (final q in refeicoes)
          Opcao(q.split(' ').first, marcada: q == p.qual, onTap: () => ref.read(pratoProvider.notifier).state = p.copia(qual: q)),
      ], colunas: MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 2 : 4),
      const SizedBox(height: 12),
      ToqueAqui('registrar', child: Material(
        color: NBColors.verde,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => fotografarPrato(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
            child: Column(children: [
              const Icone('camera', tamanho: 46, cor: Colors.white),
              const SizedBox(height: 4),
              Text('Fotografar o prato ou o cupom', textAlign: TextAlign.center, style: grande.copyWith(color: Colors.white)),
              Text('Eu vejo qual dos dois é', textAlign: TextAlign.center, style: apoio.copyWith(color: Colors.white)),
            ]),
          ),
        ),
      )),
      const SizedBox(height: 10),
      BotoesIcone([
        ('mic', 'Falar', () => falarPrato(context, ref)),
        ('lapis', 'Escrever', () => escreverPrato(context, ref)),
        ('barras', 'Código', () => lerCodigo(context, ref)),
      ]),
      CartaoCuidar(titulo: 'O de sempre', filhos: [
        Text(m.sempre.isEmpty ? 'Guarde aqui os pratos que você mais repete: é o marcador no alto da tela do prato.' : 'Um toque no + e está guardado.', style: apoio),
        for (final (k, s) in m.sempre.indexed)
          Linha(s.n,
              traco: k > 0,
              texto: contem(s.i, m.eu.evita).isNotEmpty ? 'Tem algo que você evita' : '${gruposDe(s.i).length} ${gruposDe(s.i).length == 1 ? 'grupo' : 'grupos'}',
              inicio: Quadro(gruposDe(s.i).firstOrNull?.icone ?? 'prato'),
              fim: BotaoRedondo('mais', dica: 'Guardar ${s.n}', cor: NBColors.verdeClaro, frente: NBColors.verdeProfundo, tamanho: 46, onTap: () {
                if (contem(s.i, m.eu.evita).isEmpty) {
                  guardarPrato(context, ref, pronto(s));
                } else {
                  ref.read(pratoProvider.notifier).state = pronto(s);
                  ref.irComida(TelaComida.prato);
                }
              }),
              onTap: () {
                ref.read(pratoProvider.notifier).state = pronto(s);
                ref.irComida(TelaComida.prato);
              }),
      ]),
      Text('Não lembra ou não quer registrar? Tudo bem. O dia não fica em falta.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

/// Enquanto a foto é lida. Se a IA falhar, a mesma tela abre para preencher.
class LendoPrato extends ConsumerStatefulWidget {
  const LendoPrato({super.key});

  @override
  ConsumerState<LendoPrato> createState() => _LendoPratoState();
}

class _LendoPratoState extends ConsumerState<LendoPrato> {
  @override
  void initState() {
    super.initState();
    _ler();
  }

  Future<void> _ler() async {
    final p = ref.read(pratoProvider), foto = p?.lendo;
    if (p == null || foto == null) return;
    Itens itens = {};
    List<String> nao = const [];
    var leu = false;
    CupomComida? cupom;
    try {
      final r = await ref.read(cuidarApiProvider).lerFoto('prato', await ref.read(aparelhoProvider).ler(foto), tipoDaFoto(foto));
      leu = r['leu'] == true;
      itens = itensDe((r['gramas'] as Map?)?.isNotEmpty == true ? null : r['itens'], r['gramas']);
      cupom = CupomComida.ler(r['cupom']);
      nao = [for (final o in (r['outros'] as List?) ?? const []) '$o'];
    } catch (_) {/* sem internet: a pessoa preenche */}
    if (!mounted || ref.read(pratoProvider)?.lendo != foto) return;
    if (cupom != null && cupom.itens.isNotEmpty) {
      final agora = DateTime.now();
      ref.read(aparelhoProvider).apagar(foto); // o cupom não vira foto da refeição
      ref.read(cupomPratoProvider.notifier).state = cupom;
      ref.read(pratoProvider.notifier).state = Prato(qual: cupom.refeicao(agora) ?? p.qual, doCupom: true, hora: cupom.horaValida(agora));
      return ref.irComida(TelaComida.cupomPrato);
    }
    ref.read(pratoProvider.notifier).state = Prato(qual: p.qual, itens: itens, foto: foto, nao: nao);
    ref.irComida(leu && cupom == null ? TelaComida.prato : TelaComida.fotoCaiu);
  }

  @override
  Widget build(BuildContext context) {
    final foto = ref.watch(pratoProvider)?.lendo;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Olhando sua foto', para: TelaComida.registrar),
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: foto == null
            ? const SizedBox(height: 120)
            : FotoArquivo(foto, height: 240, fit: BoxFit.cover, cacheWidth: 900, seFaltar: const SizedBox(height: 120)),
      ),
      const SizedBox(height: 12),
      const LinearProgressIndicator(color: NBColors.verde, backgroundColor: NBColors.afundado),
      const FalaCuidar.raposa('Hum, deixa eu ver o que tem aqui...'),
      LinkCuidar('Preencher sem esperar', onTap: () {
        final p = ref.read(pratoProvider);
        ref.read(pratoProvider.notifier).state = Prato(qual: p?.qual ?? refeicaoDaHora(DateTime.now().hour), foto: p?.foto);
        ref.irComida(TelaComida.prato);
      }),
    ]);
  }
}
