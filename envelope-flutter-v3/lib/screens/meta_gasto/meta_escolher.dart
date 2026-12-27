import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/economia_provider.dart';
import '../../core/providers/metas_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar, idMongo, mensagemErro;
import 'meta_ver.dart';

class EscolherGastoTela extends ConsumerWidget {
  const EscolherGastoTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = DateTime.now(), l = ref.watch(gastosDoMesProvider(mesDeHoje)), atual = ref.watch(metaGastoProvider(mesDeHoje)).valueOrNull;
    final dela = l.where((g) => g.id == atual?.envelopeId).firstOrNull;
    final servem = [for (final g in l) if (g.limite > 0 && contaDaMeta(g, mesDeHoje, hoje).cabe) g];
    return TelaSimples('Escolher um gasto para diminuir', filhos: [
      const GuiaFala(UnicornType.geronimo, 'Escolha só um por mês. Tentar diminuir tudo de uma vez costuma não durar.',
          mais: 'Meta de gasto é um valor menor que o limite. Exemplo: o limite do mercado é 1.500 reais, e a meta é gastar 1.300. Se conseguir, sobram 200 reais. Escolha só um gasto por mês.'),
      if (dela != null) ...[
        BotaoGrande('Ver a meta que já começou', '${dela.nome}: gastar até ${brl(atual!.alvo)}', icone: 'estrela', principal: true, onTap: () => abrirTela(context, const VerMetaTela())),
        const Nota('Se escolher outro gasto, ele entra no lugar desta meta.'),
      ],
      for (final g in servem)
        Resposta(g.nome, texto: 'Gastou ${brl(g.gasto)} de ${brl(g.limite)}. Hoje é dia ${hoje.day}.', onTap: () => abrirTela(context, ValorDaMetaTela(g))),
      if (servem.isEmpty) CartaoCuidar(filhos: [Text('Neste mês não há gasto com espaço para diminuir. Tudo bem: no mês que vem dá para escolher um logo no começo.', style: NBText.corpo)]),
      const Nota('Contas fixas, como aluguel e luz, não aparecem aqui.'),
    ]);
  }
}

class ValorDaMetaTela extends StatefulWidget {
  const ValorDaMetaTela(this.g, {super.key, this.menos = 0});
  final GastoDoMes g;

  /// Quanto a pessoa já decidiu diminuir, quando vem de outra conta.
  final double menos;

  @override
  State<ValorDaMetaTela> createState() => _ValorDaMetaTelaState();
}

class _ValorDaMetaTelaState extends State<ValorDaMetaTela> {
  late final _c = contaDaMeta(widget.g, mesDeHoje, DateTime.now());
  late var _alvo = widget.menos > 0 ? _c.mudar(((_c.limite - widget.menos) / _c.passo).round() * _c.passo, 0) : _c.sugerido;

  @override
  Widget build(BuildContext context) {
    final c = _c, f = c.folego(_alvo), menos = c.mudar(_alvo, -1), mais = c.mudar(_alvo, 1), poucos = c.diasQueFaltam < 7;
    return TelaSimples('Quanto você quer gastar no mês?', filhos: [
      GuiaFala(
          UnicornType.geronimo,
          switch (f) {
            Folego.apertado => 'Cuidado: está bem abaixo do que vocês gastam hoje. Uma meta apertada demais desanima.',
            Folego.atencao => 'Dá para tentar. Vai pedir um pouco de atenção.',
            Folego.tranquilo => 'Esta meta combina com o ritmo de vocês.',
          },
          humor: f == Folego.apertado ? UnicornMood.thinking : UnicornMood.wave,
          mais: 'Toque no menos para gastar menos. Toque no mais para gastar mais. Eu mostro quanto dá por semana e aviso se ficar apertado demais.'),
      CartaoCuidar(titulo: widget.g.nome, filhos: [
        Row(children: [
          BotaoRedondo('menos', dica: 'Diminuir', cor: NBColors.verdeClaro, onTap: menos == _alvo ? null : () => setState(() => _alvo = menos)),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(brl(_alvo), style: NBText.saldo.copyWith(fontSize: 34))))),
          BotaoRedondo('mais', dica: 'Aumentar', cor: NBColors.verdeClaro, onTap: mais == _alvo ? null : () => setState(() => _alvo = mais)),
        ]),
        const SizedBox(height: 10),
        Par('Limite do mês', brl(c.limite)),
        Par('Vocês já gastaram', brl(c.gasto)),
        Par(poucos ? 'Dá para gastar até o fim do mês' : 'Dá para gastar por semana', brl(c.porSemana(_alvo).floorToDouble())),
        Par('Se conseguir, sobra', brl(c.limite - _alvo)),
      ]),
      Nota('No ritmo de hoje, o mês fecharia em ${brl(c.ritmo.roundToDouble())}.'),
      BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: () => _alvo >= c.limite ? avisar('Com a meta igual ao limite não sobra nada. Diminua um pouco.') : abrirTela(context, DestinoDaMetaTela(widget.g, _alvo))),
    ]);
  }
}

/// Onde a sobra pode ir: {chave: (nome, explicação)}.
Map<String, (String, String)> destinosDaMeta(WidgetRef ref, String mes) => {
      for (final e in ref.watch(guardarEmProvider(mes))) 'env:${e.id}': (e.nome, e.reserva ? 'Para um imprevisto não virar dívida' : 'Para um passeio no mês que vem'),
      for (final m in ref.watch(metasProvider).valueOrNull ?? const <Map<String, dynamic>>[]) 'meta:${idMongo(m)}': ('${m['nome']}', 'Um objetivo que vocês já criaram'),
      '': ('Decidir no fim do mês', 'Eu pergunto de novo'),
    };

class DestinoDaMetaTela extends ConsumerStatefulWidget {
  const DestinoDaMetaTela(this.g, this.alvo, {super.key});
  final GastoDoMes g;
  final double alvo;

  @override
  ConsumerState<DestinoDaMetaTela> createState() => _DestinoDaMetaTelaState();
}

class _DestinoDaMetaTelaState extends ConsumerState<DestinoDaMetaTela> {
  String? _d;
  var _indo = false;

  Future<void> _comecar() async {
    if (_indo) return;
    setState(() => _indo = true);
    try {
      await ref.guardarMetaDeGasto(MetaGasto(mes: mesDeHoje, envelopeId: widget.g.id, alvo: widget.alvo, destino: _d!));
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      abrirTela(context, const VerMetaTela());
    } catch (e) {
      if (mounted) setState(() => _indo = false);
      avisar('Não consegui guardar a meta. ${mensagemErro(e)}', erro: true);
    }
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Para onde vai o que sobrar?', filhos: [
        GuiaFala(UnicornType.sweet, 'Se der certo, sobram ${brl(widget.g.limite - widget.alvo)}. Escolha agora, para esse dinheiro não sumir.', humor: UnicornMood.love),
        for (final e in destinosDaMeta(ref, mesDeHoje).entries) Resposta(e.value.$1, texto: e.value.$2, marcada: _d == e.key, onTap: () => setState(() => _d = e.key)),
        if (_d != null) BotaoLargo(_indo ? 'Guardando…' : 'Começar esta meta', tipo: TipoBotao.principal, onTap: _comecar),
        const Nota('Nada é transferido agora. No fim do mês eu pergunto antes de separar.'),
      ]);
}
