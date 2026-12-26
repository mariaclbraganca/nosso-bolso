import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/evolucao.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'entrevista.dart' show PerguntasMente;
import 'fotos_evolucao.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Retrato do mês: como se sente, o dia a dia e, só para quem quis, o corpo.
class RetratoDoMes extends ConsumerStatefulWidget {
  const RetratoDoMes(this.m, this.r, {super.key});
  final MeuTreino m;
  final Retrato r;

  @override
  ConsumerState<RetratoDoMes> createState() => _RetratoDoMesState();
}

class _RetratoDoMesState extends ConsumerState<RetratoDoMes> {
  late final quer = widget.m.medidasQueQuer;
  late final passos = ['mente', 'dia', if (quer.isNotEmpty) 'medidas', if (widget.m.quer['foto']!) 'foto'];
  late final campos = {for (final k in quer) k: TextEditingController(text: _texto(widget.r.medidas[k]))};
  final erros = <String, String?>{};
  int n = 0;

  static String _texto(double? v) => v == null ? '' : numero(v);
  set _r(Retrato r) => ref.read(rascunhoRetratoProvider.notifier).state = r;
  double? _ultima(String k) => serieDe(widget.m.retratos, k).lastOrNull?.valor;

  @override
  void dispose() {
    for (final c in campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _voltar() => n > 0 ? setState(() => n--) : ref.irTreino(TelaTreino.evolucao);

  void _segue() {
    var r = widget.r;
    if (passos[n] == 'medidas') {
      final lidas = {for (final k in quer) k: lerMedida(k, campos[k]!.text)};
      setState(() => erros.addAll({for (final e in lidas.entries) e.key: e.value.erro}));
      if (lidas.values.any((x) => x.erro != null)) return;
      _r = r = r.com(medidas: {for (final e in lidas.entries) if (e.value.valor != null) e.key: e.value.valor!});
    }
    if (n < passos.length - 1) return setState(() => n++);
    final l = guardarRetrato(widget.m.retratos, r, widget.m.perfil.mente);
    ref.mudarTreino({'retr': [for (final x in l) x.json]});
    if (r.mente.any((x) => x != null)) ref.mudarEntrevista({'mente': l.last.mente});
    ref.read(abaEvolucaoProvider.notifier).state = r.medidas.isNotEmpty || widget.m.quer['foto']! ? 1 : 2;
    ref.irTreino(TelaTreino.evolucao);
  }

  /// Meio ponto para cima ou para baixo, a partir do último registro.
  void _passa(String k, double d) {
    final v = lerMedida(k, campos[k]!.text).valor ?? _ultima(k);
    if (v != null) setState(() => campos[k]!.text = numero(v + d));
  }

  Widget _medida(String k) {
    final (nome, u, _, _, como) = medidas[k]!;
    return CartaoCuidar(titulo: '$nome ($u)', filhos: [
      Text(como, style: apoio),
      const SizedBox(height: 8),
      Row(children: [
        BotaoRedondo('menos', dica: 'Diminuir $nome', cor: NBColors.afundado, onTap: () => _passa(k, -.5)),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: campos[k],
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(hintText: _texto(_ultima(k)), errorText: erros[k], errorMaxLines: 4),
          ),
        ),
        const SizedBox(width: 8),
        BotaoRedondo('mais', dica: 'Aumentar $nome', cor: NBColors.afundado, onTap: () => _passa(k, .5)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ProgressoTreino('Retrato do mês', (n + 1) / passos.length, onVoltar: _voltar),
      ...switch (passos[n]) {
        'mente' => [
            const TituloTreino('Como foram suas duas últimas semanas?'),
            PerguntasMente(r.mente, onMudou: (i, k) => _r = r.com(mente: [for (var j = 0; j < 3; j++) j == i ? k : r.mente[j]])),
          ],
        'dia' => [
            const TituloTreino('Comparado ao mês passado'),
            for (final e in sinaisDoDia.entries)
              CartaoCuidar(titulo: e.value, filhos: [
                Escolhas({for (final (i, x) in respostasSinais.indexed) '$i': x}, marcada: '${r.dia[e.key]}', onTap: (v) => _r = r.com(dia: {...r.dia, e.key: int.parse(v)})),
              ]),
          ],
        'medidas' => [
            const TituloTreino('Suas medidas'),
            Text('Mesma hora do dia, fita sem apertar. Pode deixar em branco.', style: apoio),
            const SizedBox(height: 8),
            for (final k in quer) _medida(k),
          ],
        _ => [const TituloTreino('Uma foto, se quiser'), FotosDaEvolucao(widget.m)],
      },
      BotaoLargo(n == passos.length - 1 ? 'Guardar retrato' : 'Continuar', tipo: TipoBotao.principal, onTap: _segue),
    ]);
  }
}
