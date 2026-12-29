import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/adaptacao.dart';
import '../../../core/cuidar/exercicio/andamento.dart';
import '../../../core/cuidar/exercicio/escolha_treino.dart';
import '../../../core/cuidar/exercicio/montar_treino.dart' show Passo;
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/treino_provider.dart';
import 'navegacao.dart';

/// Tudo que o módulo Exercícios grava.
extension AcoesTreino on WidgetRef {
  CuidarNotifier get _c => read(cuidarProvider.notifier);
  Future<void> mudarTreino(Mapa campos) => _c.guardarSecao('exercicios', campos);
  Future<void> mudarEntrevista(Mapa campos) => _c.guardarSecao('entrevista', campos);
  Future<void> _mudarDia(Mapa campos) => _c.guardarDia(DateTime.now(), campos);

  /// Os treinos do dia em que vai gravar, e não os que a tela ainda mostra.
  List<Mapa> get _treinosDeHoje => [
        for (final t in (read(estadoCuidarProvider).dia(DateTime.now())['treinos'] as List?) ?? const []) (t as Map).cast<String, dynamic>(),
      ];

  /// Responde "como você chega hoje?" e mostra a proposta.
  void chegar(String como, {List<String> dor = const []}) {
    read(sugestaoProvider.notifier).state = null;
    _mudarDia({'chegada': {'como': como, 'dor': dor}, 'depois': ''});
    irHoje(MomentoHoje.propor);
  }

  void hojeNao() {
    _mudarDia({'depois': 'nao'});
    irHoje();
  }

  void perguntarDeNovo() {
    read(sugestaoProvider.notifier).state = null;
    _mudarDia({'depois': ''});
    irHoje(MomentoHoje.perguntar);
  }

  void comecarTreino(MeuTreino m, Sugestao s, {List<Passo>? passos}) {
    read(andamentoProvider.notifier).state = Andamento(m.escolha, s, passos: passos);
    irTreino(TelaTreino.treino);
  }

  /// O treino acabou: fica guardado na hora, antes de perguntar qualquer coisa.
  void guardarFeito(MeuTreino m, Andamento a) {
    final s = a.sugestao;
    read(andamentoProvider.notifier).state = null;
    if (s.pratica == 'pausa' || (a.feitos == 0 && a.segundos < 60)) return irHoje();
    _juntar(m, {
      'p': s.pratica, 'y': s.yoga, 't': s.titulo, 'min': (a.segundos / 60).ceil().clamp(1, 60), 'forca': s.pratica == 'forca' && a.passos.any((x) => x.forca && x.feito),
      'gosto': a.gosto, 'parou': a.parou, 'dificil': a.dificil,
      if (s.pratica != 'respirar') ...{
        'res': [for (final r in a.resultado()) {'g': r.grupo, 'i': r.mov, 'r': r.r}],
        'inc': a.incompleto && s.minutos >= m.ad.dur, 'cheio': !a.incompleto,
      },
    });
    irHoje();
  }

  void guardarAula(MeuTreino m, Sugestao s, {required int minutos, required bool parou, required String gosto}) {
    mudarTreino({'gost': {...m.gostos, s.aula!.id: gosto == 'bom' ? 1 : gosto == 'ruim' ? -1 : 0}});
    _juntar(m, {'p': 'yoga', 'y': s.yoga, 't': s.titulo, 'min': minutos, 'forca': false, 'gosto': gosto, 'parou': parou});
    irHoje();
  }

  void guardarCaminhada(MeuTreino m, int minutos, {required bool casa, required bool parou, bool bike = false, String lugar = '', bool emFamilia = false}) =>
      _juntar(m, {'p': bike ? 'bicicleta' : 'caminhada', 'y': '', 't': bike ? 'Bicicleta' : casa ? 'Caminhada em casa' : 'Caminhada', 'min': minutos, 'forca': false, 'gosto': '', 'parou': parou, if (lugar.isNotEmpty) 'lugar': lugar, if (emFamilia) 'quem': true});

  /// Leve, na medida ou pesado: só muda o tempo oferecido na próxima vez.
  void comoFoiCaminhada(MeuTreino m, String como, int? proximo, {bool bike = false}) {
    final l = _treinosDeHoje, i = l.lastIndexWhere((t) => t['p'] == (bike ? 'bicicleta' : 'caminhada'));
    if (i >= 0) _mudarDia({'treinos': [for (final (k, t) in l.indexed) k == i ? {...t, 'como': como} : t]});
    if (proximo != null) mudarTreino({bike ? 'bike_min' : 'cam_min': proximo});
  }

  void guardarCorda(MeuTreino m, int minutos, {required bool parou}) => _juntar(m, {'p': 'corda', 'y': '', 't': 'Pular corda', 'min': minutos, 'forca': false, 'gosto': '', 'parou': parou});

  void comoFoiCorda(MeuTreino m, String como) {
    final l = _treinosDeHoje, i = l.lastIndexWhere((t) => t['p'] == 'corda');
    if (i >= 0) _mudarDia({'treinos': [for (final (k, t) in l.indexed) k == i ? {...t, 'como': como} : t]});
  }

  void _juntar(MeuTreino m, Mapa treino) => _mudarDia({'treinos': [..._treinosDeHoje, treino]});

  /// "E agora, como você está?": só aqui o treino seguinte se ajusta.
  Future<void> dizerComoFicou(MeuTreino m, String como) async {
    if (m.treinos.isEmpty) return;
    // Quem responde depois da meia-noite fala do treino de ontem.
    final quandoFoi = m.treinos.last.dia, l = [for (final t in m.treinos) if (soDia(t.dia) == soDia(quandoFoi)) t.json], u = l.removeLast();
    final res = [for (final r in (u['res'] as List?) ?? const []) (grupo: '${(r as Map)['g']}', mov: '${r['i']}', r: '${r['r']}')];
    // Respirar e caminhar não mexem nas repetições do treino.
    final fora = const ['respirar', 'caminhada', 'bicicleta', 'corda'].contains(u['p']), mud = fora
        ? const <Mudanca>[]
        : m.ad.registrar(res, ruim: u['gosto'] == 'ruim' || como == 'pior', incompleto: u['inc'] == true, completo: u['cheio'] == true);
    read(passoNovoProvider.notifier).state = null;
    final dia = _c.guardarDia(quandoFoi, {'treinos': [...l, {...u, 'como': como, 'mud': [for (final x in mud) {'t': x.t, 'q': x.q, 'l': x.leve}]}..remove('res')]});
    if (!fora) await guardarAd(m);
    await dia;
  }

  Future<void> guardarAd(MeuTreino m) => mudarTreino({'ad': m.ad.json});

  /// Uma parte doeu no treino: fica protegida até a pessoa dizer que passou.
  Future<void> protegerDor(MeuTreino m, String parte) => mudarTreino({'protege': proteger(m.perfil, parte)});
  Future<void> passouADor(MeuTreino m, String parte) => mudarTreino({'protege': [for (final x in m.perfil.protege) if (x != parte) x]});

  /// A dor marcada na conversa, no treino ou na chegada de hoje já passou.
  Future<void> naoDoiMais(MeuTreino m, List<String> partes) async {
    List<String> sem(List<String> l) => [for (final x in l) if (!partes.contains(x)) x];
    final p = m.perfil, r = [
      if (p.r('dores').any(partes.contains)) mudarEntrevista({'dores': sem(p.r('dores'))}),
      if (p.protege.any(partes.contains)) mudarTreino({'protege': sem(p.protege)}),
      if (m.dorHoje.any(partes.contains)) _mudarDia({'chegada': {'como': m.chegou, 'dor': sem(m.dorHoje)}}),
    ];
    await Future.wait(r);
  }

  void desfazerMudanca(MeuTreino m) {
    m.ad.desfazer(m.treinos.where((t) => t.treino).lastOrNull == null ? null : chaveDia(m.treinos.lastWhere((t) => t.treino).dia));
    guardarAd(m);
    final l = _treinosDeHoje;
    if (l.isNotEmpty) _mudarDia({'treinos': [...l.take(l.length - 1), {...l.last, 'mud': <Object>[]}]});
  }
}
