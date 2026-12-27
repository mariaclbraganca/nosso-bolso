import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/guia_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/pecas/campo_grande.dart';
import '../../cuidar/pecas/folha.dart' show CampoHora;
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;
import '../ajustes_guia.dart' show HorariosGuia;
import 'metas_tela.dart';

const _semana = {'1': 'Seg', '2': 'Ter', '3': 'Qua', '4': 'Qui', '5': 'Sex', '6': 'Sáb'};

/// Quatro partes curtas; cada toque já fica guardado.
class MontarServicos extends ConsumerStatefulWidget {
  const MontarServicos({super.key, this.onVoltar, this.ajuste = false});
  final VoidCallback? onVoltar;

  /// Tudo em uma tela só, para mudar depois.
  final bool ajuste;

  @override
  ConsumerState<MontarServicos> createState() => _MontarServicosState();
}

class _MontarServicosState extends ConsumerState<MontarServicos> {
  int _n = 0;
  late final CuidarNotifier _c;
  late final TextEditingController _vende;
  late String _guardado;

  @override
  void initState() {
    super.initState();
    _c = ref.read(cuidarProvider.notifier);
    _guardado = Rotina(ref.read(estadoCuidarProvider).secao('rotina')).oQueVende;
    _vende = TextEditingController(text: _guardado);
  }

  void _guardaVenda() {
    final t = _vende.text.trim();
    if (t == _guardado) return;
    _guardado = t;
    Future.microtask(() => _c.guardarSecao('rotina', {'vende': t.isEmpty ? '' : '${t[0].toLowerCase()}${t.substring(1)}'}));
  }

  @override
  void dispose() {
    _guardaVenda();
    _vende.dispose();
    super.dispose();
  }

  List<Widget> _trabalho(Rotina r) => [
        CartaoCuidar(titulo: 'Em que você trabalha?', filhos: [
          Text('Pode marcar mais de um.', style: apoio),
          Fichas(trabalhosDeServico, marcadas: r.trabalhos, onTap: (k) => ref.guardarRotina({'trabalhos': [for (final x in trabalhosDeServico.keys) if (x == k ? !r.trabalhos.contains(k) : r.trabalhos.contains(x)) x]})),
          if (r.trabalhos.contains('venda')) ...[
            const SizedBox(height: 14),
            Focus(onFocusChange: (f) => f ? null : _guardaVenda(), child: CampoGrande(_vende, pergunta: 'O que você vende?', exemplo: 'Exemplo: doces', limite: 24, foco: false)),
          ],
        ]),
      ];

  List<Widget> _aula(Rotina r) {
    CampoHora campo(String t, String k, int m) => CampoHora(rotulo: t, hora: DateTime(2000, 1, 1, 0, m % 1440), onMudou: (h) {
          final v = h.hour * 60 + h.minute, sai = k == 'aula_sai' ? v : r.saiParaAula, volta = k == 'aula_volta' ? v : r.voltaDaAula;
          volta - sai < 30 ? avisar('A volta precisa ser depois da saída.') : ref.guardarRotina({k: v});
        });
    return [
      CartaoCuidar(titulo: 'Em quais dias você tem aula?', filhos: [
        Text('Nenhum? É só não marcar.', style: apoio),
        Fichas(_semana, marcadas: [for (final d in r.diasDeAula) '$d'], onTap: (k) {
          final d = int.parse(k), l = {...r.diasDeAula};
          l.contains(d) ? l.remove(d) : l.add(d);
          ref.guardarRotina({'aula_dias': l.toList()..sort()});
        }),
        if (r.diasDeAula.isNotEmpty) ...[
          const SizedBox(height: 10),
          campo('Saio para a aula', 'aula_sai', r.saiParaAula),
          campo('Chego da aula', 'aula_volta', r.voltaDaAula),
        ],
      ]),
    ];
  }

  List<Widget> _casa(Rotina r) => [
        CartaoCuidar(titulo: 'Você faz o almoço da casa?', filhos: [Fichas(almocoDaCasa, marcadas: [if (r.m.containsKey('almoco')) r.fazAlmoco], onTap: (k) => ref.guardarRotina({'almoco': k}))]),
        CartaoCuidar(filhos: [Chave('Passeio com os cachorros', 'De manhã e no fim da tarde', ligada: r.cachorros, onMudou: (v) => ref.guardarRotina({'cachorros': v}))]),
        if (!widget.ajuste) CartaoCuidar(titulo: 'Seus horários', filhos: [HorariosGuia(r)]),
      ];

  @override
  Widget build(BuildContext context) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina'));
    if (widget.ajuste) {
      return TelaSimples('Trabalho, aula e casa', filhos: [
        ..._trabalho(r), ..._aula(r), ..._casa(r),
        BotaoLargo('Meus dias de semana são iguais', onTap: () {
          ref.guardarRotina({'servicos': false});
          Navigator.of(context).pop();
          avisar('Certo. O guia voltou ao jeito dos dias iguais.', desfazer: () => _c.guardarSecao('rotina', {'servicos': true}));
        }),
      ]);
    }
    const falas = ['O seu dia muda. Eu mudo junto.', 'Eu paro as outras coisas a tempo da aula.', 'O que é da casa também entra no seu dia.', 'Escolha até $maximoDeMetas. As outras ficam guardadas.'];
    return TelaSimples('Montar o meu guia', passo: (_n + 1, 4), onVoltar: _n == 0 ? widget.onVoltar : () => setState(() => _n--), filhos: [
      GuiaFala(UnicornType.happy, falas[_n], humor: UnicornMood.focus),
      ...switch (_n) { 0 => _trabalho(r), 1 => _aula(r), 2 => _casa(r), _ => [EscolherMetas(r)] },
      BotaoLargo(const ['Continuar: aula', 'Continuar: casa e horários', 'Continuar: metas', 'Terminar e ligar o guia'][_n], tipo: TipoBotao.principal, onTap: () {
        _guardaVenda();
        if (_n < 3) return setState(() => _n++);
        ref.guardarRotina({'pronta': true, 'avisos': true});
        avisar('Pronto. Eu aviso na hora de cada coisa.');
      }),
    ]);
  }
}
