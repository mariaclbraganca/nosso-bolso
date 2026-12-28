import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exames.dart';
import '../../../core/providers/casa_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'navegacao.dart';

class LendoExame extends StatelessWidget {
  const LendoExame({super.key});

  @override
  Widget build(BuildContext context) => const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TopoComida('Lendo o exame', para: TelaComida.exames),
        SizedBox(height: 40),
        LinearProgressIndicator(color: NBColors.verde, backgroundColor: NBColors.afundado),
        SizedBox(height: 20),
        FalaCuidar.raposa('Lendo aqui mesmo, no seu aparelho. Só pego os números.'),
      ]);
}

double? _ler(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

/// A pessoa confere cada número antes de ele valer.
class ConferirExame extends ConsumerStatefulWidget {
  const ConferirExame(this.lido, {super.key});
  final ExameLido lido;

  @override
  ConsumerState<ConferirExame> createState() => _ConferirExameState();
}

class _ConferirExameState extends ConsumerState<ConferirExame> {
  late final _digitado = widget.lido.itens.isEmpty;
  late final _chaves = _digitado ? marcadores.keys.toList() : widget.lido.itens.keys.toList();
  late final _campos = {for (final k in _chaves) k: TextEditingController(text: widget.lido.itens[k] == null ? '' : numero(widget.lido.itens[k]!.valor))};
  late final _refs = {for (final k in _chaves) k: (widget.lido.itens[k]?.de ?? (_digitado ? marcadores[k]!.de : null), widget.lido.itens[k]?.ate ?? (_digitado ? marcadores[k]!.ate : null))};
  late final _duvidas = {...widget.lido.duvidas};
  late DateTime? _data = widget.lido.data;
  String? _erro;
  var _guardando = false;

  @override
  void dispose() {
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final agora = DateTime.now();
    final d = await showDatePicker(
        context: context, initialDate: _data ?? agora, firstDate: DateTime(1990), lastDate: agora, helpText: 'Data da coleta', cancelText: 'Voltar', confirmText: 'Pronto');
    if (d != null) setState(() => _data = d);
  }

  Future<void> _referencia(String k) async {
    final (a, b) = _refs[k]!;
    final de = TextEditingController(text: a == null ? '' : numero(a)), ate = TextEditingController(text: b == null ? '' : numero(b));
    String? erro;
    final r = await abrirFolha<(double?, double?)>(context, 'Referência do laudo', (c, mudar) => [
          Text('${marcadores[k]!.nome}, em ${marcadores[k]!.unidade}. Se o laudo só traz "até" ou "a partir de", deixe o outro em branco.', style: NBText.corpo),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(controller: de, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'De'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: ate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Até'))),
          ]),
          ErroFolha(erro),
          BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: () {
            final x = _ler(de.text), y = _ler(ate.text);
            final ruim = (de.text.trim().isNotEmpty && x == null) || (ate.text.trim().isNotEmpty && y == null) || (x == null && y == null) || (x != null && y != null && x >= y);
            ruim ? mudar(() => erro = 'Confira os números da referência.') : Navigator.pop(c, (x, y));
          }),
          BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
        ]);
    Future.delayed(const Duration(milliseconds: 400), () {
      de.dispose();
      ate.dispose();
    });
    if (r != null) {
      setState(() {
        _refs[k] = r;
        _duvidas.remove(k);
      });
    }
  }

  Future<void> _guardar() async {
    final itens = <String, Resultado>{}, tirar = <String>{};
    for (final k in _chaves) {
      final t = _campos[k]!.text.trim(), v = _ler(t);
      if (t.isEmpty) {
        if (!_digitado) tirar.add(k); // apagado de propósito
        continue;
      }
      if (v == null || v <= 0) return setState(() => _erro = 'Confira ${marcadores[k]!.nome}: use só números.');
      itens[k] = Resultado(v, de: _refs[k]!.$1, ate: _refs[k]!.$2, unidade: marcadores[k]!.unidade);
    }
    if (itens.isEmpty) return setState(() => _erro = 'Preencha pelo menos um resultado.');
    if (_data == null) return setState(() => _erro = 'Escolha a data da coleta.');
    setState(() {
      _erro = null;
      _guardando = true;
    });
    final antes = ref.read(examesProvider).valueOrNull?.length ?? 0;
    final ok = await tentar(() => ref.read(examesProvider.notifier).guardar(Exame(_data!, itens), tirar: tirar));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (!ok) return;
    ref.read(trocaIdeiaProvider.notifier).state = 0;
    ref.read(coletaProvider.notifier).state = DateTime(_data!.year, _data!.month, _data!.day);
    ref.irComida(antes == 0 ? TelaComida.exames : TelaComida.exameComparar);
  }

  Widget _linha(String k) {
    final m = marcadores[k]!, d = _duvidas.contains(k);
    final (de, ate) = _refs[k]!;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      decoration: BoxDecoration(color: d ? NBColors.ambarClaro : CorCuidar.neutro, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LinhaCampo(
          rotulo: m.nome,
          apoio: m.unidade,
          campo: SizedBox(
            width: 104,
            child: TextField(
                controller: _campos[k],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                maxLength: 8,
                decoration: InputDecoration(counterText: '', hintText: '-', semanticCounterText: '${m.nome}, em ${m.unidade}'),
                onChanged: (_) => setState(() => _duvidas.remove(k))),
          ),
        ),
        InkWell(
          onTap: () => _referencia(k),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text.rich(TextSpan(style: apoio, children: [
                TextSpan(text: '${_digitado ? 'Referência' : 'Referência do laudo'}: ${Resultado(0, de: de, ate: ate).referencia}  '),
                const TextSpan(text: 'Mudar', style: TextStyle(color: NBColors.verdeProfundo, fontWeight: FontWeight.w700)),
              ])),
            ),
          ),
        ),
        if (d) Padding(padding: const EdgeInsets.only(bottom: 8), child: BotaoLargo('Está certo', onTap: () => setState(() => _duvidas.remove(k)))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data, n = _duvidas.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Confira comigo', para: TelaComida.exames),
      raposaNa('conferir',
          texto: _digitado
              ? 'Preencha só o que tiver no papel. O resto fica em branco.'
              : n > 0
                  ? 'Fiquei em dúvida: ${junta([for (final k in _duvidas) marcadores[k]!.nome])}. Olha no laudo, por favor?'
                  : null,
          humor: UnicornMood.idle),
      CartaoCuidar(filhos: [
        LinhaCampo(
          rotulo: 'Data da coleta',
          campo: OutlinedButton(
              onPressed: _escolherData,
              style: OutlinedButton.styleFrom(minimumSize: const Size(112, 52), padding: const EdgeInsets.symmetric(horizontal: 10)),
              child: Text(d == null ? 'Escolher' : '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}/${d.year}')),
        ),
      ]),
      CartaoCuidar(titulo: _digitado ? 'Resultados' : '${_chaves.length} ${_chaves.length == 1 ? 'resultado' : 'resultados'}', filhos: [
        if (_digitado) Text('A referência muda de laboratório para laboratório. Confira com a do papel.', style: apoio),
        for (final k in _chaves) _linha(k),
        ErroFolha(_erro),
      ]),
      Text('Um número errado muda a sugestão. Por isso você confere antes.', textAlign: TextAlign.center, style: apoio),
      ToqueAqui.botao('conferir', child: BotaoLargo(_guardando ? 'Guardando...' : 'Guardar', tipo: TipoBotao.principal, onTap: n > 0 || _guardando ? null : _guardar)),
    ]);
  }
}
