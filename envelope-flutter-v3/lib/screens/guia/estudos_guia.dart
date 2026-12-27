import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/alimentos.dart' show junta;
import '../../core/cuidar/horarios.dart' show semanaCurta, somaDias;
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'mestrado_tela.dart';

const _horas = {'0': 'Nada', '1': '1 hora', '2': '2 horas', '3': '3 horas'};

/// O que estudar e quanto. Usado na montagem e nos ajustes.
class EscolherEstudos extends ConsumerWidget {
  const EscolherEstudos(this.r, {super.key});
  final Rotina r;

  void _materia(WidgetRef ref, String k) {
    final tem = r.materias.contains(k), l = [for (final x in estudos.keys) if (x == k ? !tem : r.materias.contains(x)) x];
    ref.guardarRotina({'materias': l, if (r.materias.isEmpty && r.horasNaSemana == 0) 'sem': 1});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CartaoCuidar(titulo: 'O que você quer estudar?', filhos: [
          Fichas({for (final e in estudos.entries) e.key: e.value.$1}, marcadas: r.materias, onTap: (k) => _materia(ref, k)),
        ]),
        if (r.materias.isNotEmpty)
          CartaoCuidar(titulo: 'Quanto tempo?', filhos: [
            Text('De segunda a sexta, por dia', style: forte),
            Fichas(_horas, marcadas: ['${r.horasNaSemana}'], onTap: (n) => ref.guardarRotina({'sem': int.parse(n)})),
            const SizedBox(height: 14),
            Text('No sábado', style: forte),
            Fichas(_horas, marcadas: ['${r.horasNoSabado}'], onTap: (n) => ref.guardarRotina({'sab': int.parse(n)})),
            const SizedBox(height: 10),
            Text('Cada hora tem 50 minutos de estudo e 10 de descanso. Domingo é livre.', style: apoio),
          ]),
      ]);
}

class EstudosTela extends ConsumerWidget {
  const EstudosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), dom = DateTime(2030, 5, 19); // um domingo qualquer, só para contar os dias
    List<PassoGuia> blocos(int i) => [for (final p in passosDoDia(r, somaDias(dom, i))) if (p.estudo) p];
    final seg = blocos(1);
    return TelaSimples('Meus estudos', filhos: [
      const GuiaFala(UnicornType.happy, 'Uma matéria por vez. Eu guardo onde você parou.',
          mais: 'Tentar lembrar sem olhar e voltar ao assunto em dias diferentes estão entre as formas de estudar que mais funcionam. Por isso cada bloco começa lembrando o anterior.'),
      EscolherEstudos(r),
      if (seg.isNotEmpty)
        CartaoCuidar(titulo: 'Como fica a semana', filhos: [
          Text('De segunda a sexta, das ${horaDita(seg.first.inicio)} às ${horaDita(seg.last.fim)}.', style: NBText.corpo),
          if (seg.length < r.horasNaSemana && seg.length < r.materias.length) Text('Uma das horas não cabe sem tirar do seu sono. Ela fica para outro dia.', style: apoio),
          for (var i = 1; i <= 6; i++)
            if (blocos(i) case final b) Linha(semanaCurta[i], texto: b.isEmpty ? 'Livre' : junta([for (final p in b) p.titulo])),
        ]),
      if (r.materias.contains('cur')) _Curso(r.curso),
      if (r.materias.contains('mes')) Atalho('vai', 'Caminho até o mestrado', 'O próximo passo, um por vez', onTap: () => abrirTela(context, const MestradoTela())),
    ]);
  }
}

class _Curso extends ConsumerStatefulWidget {
  const _Curso(this.nome);
  final String nome;

  @override
  ConsumerState<_Curso> createState() => _CursoState();
}

class _CursoState extends ConsumerState<_Curso> {
  late final _ctrl = TextEditingController(text: widget.nome);
  late String _guardado = widget.nome;

  void _guardar(CuidarNotifier c) {
    final t = _ctrl.text.trim();
    if (t == _guardado) return;
    _guardado = t;
    Future.microtask(() => c.guardarSecao('rotina', {'curso': t}));
  }

  late final CuidarNotifier _c;

  @override
  void initState() {
    super.initState();
    _c = ref.read(cuidarProvider.notifier);
  }

  @override
  void dispose() {
    _guardar(_c);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CartaoCuidar(filhos: [
        Focus(onFocusChange: (f) => f ? null : _guardar(_c), child: CampoGrande(_ctrl, pergunta: 'Qual curso vem primeiro?', exemplo: 'Um de cada vez. Quando terminar, ponha o próximo.', limite: 60, foco: false)),
      ]);
}
