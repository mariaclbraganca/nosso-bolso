import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../cuidar/horarios.dart';
import '../mente/mente.dart';
import '../services/avisos_viver_service.dart';
import '../services/mascote_aviso.dart';
import 'cuidar_provider.dart';
import 'relogio_provider.dart';

export '../mente/mente.dart';

/// Algo que a pessoa pediu para lembrar: uma preocupação ou uma compra.
typedef Lembrete = ({String id, String texto, String dia, bool compra});

/// O que a pessoa contou ao Rabbit. Só ela vê.
class MinhaMente {
  MinhaMente(this._c, this.hoje);
  final EstadoCuidar _c;
  final DateTime hoje;
  late final Mapa _m = _c.secao('mente');

  Map<String, List<String>> get combinado => {
        for (final e in ((_m['comb'] as Map?) ?? const {}).entries) '${e.key}': [for (final x in (e.value as List?) ?? const []) '$x'],
      };
  bool get temCombinado => combinado.values.any((l) => l.isNotEmpty);
  List<String> doCombinado(String k) => combinado[k] ?? const [];

  /// Da mais nova para a mais antiga.
  List<String> get boas => [for (final x in (_m['boas'] as List?) ?? const []) '$x'];
  List<Lembrete> get lembretes => [
        for (final x in (_m['lembrar'] as List?) ?? const []) (id: '${(x as Map)['id']}', texto: '${x['t'] ?? ''}', dia: '${x['dia'] ?? ''}', compra: x['compra'] == true),
      ];

  /// Os que já chegaram no dia combinado. Sem dia = só guardado.
  List<Lembrete> get deHoje => [for (final l in lembretes) if (l.dia.isNotEmpty && l.dia.compareTo(chaveDia(hoje)) <= 0) l];
  List<Lembrete> get soGuardados => [for (final l in lembretes) if (l.dia.isEmpty) l];

  int get horaDeDormir => (_m['dormir'] as num?)?.toInt() ?? 22 * 60;
  bool get avisaDormir => _m['avisa'] == true;
  List<String> get ajudou => [for (final x in (_m['ajudou'] as List?) ?? const []) '$x'];

  DiaMente dia(DateTime d) => DiaMente(d, _c.dia(d)['mente']);
  List<DiaMente> get semana => [for (var i = 6; i >= 0; i--) dia(somaDias(soDia(hoje), -i))];
  bool get conversar => conversarSobreOsDias(semana, hoje, DateTime.tryParse('${_m['conversou'] ?? ''}'));
}

final menteProvider = Provider<MinhaMente>((ref) => MinhaMente(ref.watch(estadoCuidarProvider), agoraVivo(ref)));

extension AcoesMente on WidgetRef {
  CuidarNotifier get _c => read(cuidarProvider.notifier);
  MinhaMente get _m => read(menteProvider);
  Future<void> _guardar(Mapa campos) => _c.guardarSecao('mente', campos);
  Future<void> _dia(DateTime d, Mapa muda) {
    final antes = (read(estadoCuidarProvider).dia(d)['mente'] as Map?)?.cast<String, dynamic>() ?? const {};
    return _c.guardarDia(d, {'mente': {...antes, ...muda}});
  }

  Future<void> dizerComoEstou(Sente s) => _dia(DateTime.now(), {'s': s.name});
  Future<void> dizerComoDormi(bool bem) => _dia(DateTime.now(), {'dormiu': bem});

  /// Apaga a semana e devolve como desfazer.
  Future<void> Function() apagarSemana() {
    final antes = _m.semana;
    for (final d in antes) {
      if (!d.vazio) _c.guardarDia(d.data, {'mente': <String, dynamic>{}});
    }
    return () async {
      for (final d in antes) {
        if (!d.vazio) await _c.guardarDia(d.data, {'mente': {if (d.sente != null) 's': d.sente!.name, if (d.dormiu != null) 'dormiu': d.dormiu}});
      }
    };
  }

  Future<void> guardarBoa(String t) => _guardar({'boas': [t, ..._m.boas].take(200).toList()});
  Future<void> trocarBoas(List<String> l) => _guardar({'boas': l});
  Future<void> combinar(String k, List<String> l) => _guardar({'comb': {..._m.combinado, k: l}});
  Future<void> jaConversou() => _guardar({'conversou': DateTime.now().toIso8601String()});
  Future<void> ajudouComigo(String oque) => _guardar({'ajudou': [oque, ..._m.ajudou.where((x) => x != oque)]});

  static Mapa _json(Lembrete l) => {'id': l.id, 't': l.texto, 'dia': l.dia, if (l.compra) 'compra': true};

  /// Guarda com ou sem lembrete. O aviso na tela do celular nunca conta o assunto.
  Future<void> guardarPreocupacao(String texto, {bool amanha = false, bool compra = false}) {
    final agora = DateTime.now(), dia = somaDias(soDia(agora), 1);
    if (amanha) {
      AvisosViver.marcar(compra ? AvisosViver.compra : AvisosViver.preocupacao, Mascote.rabbit, dia.add(Duration(hours: compra ? 10 : 9)), 'Um lembrete seu', 'Você pediu para ver uma coisa hoje de manhã.', abre: 'mente', discreto: true);
    }
    final l = _m.lembretes.where((x) => !compra || !x.compra);
    return _guardar({'lembrar': [_json((id: '${agora.microsecondsSinceEpoch}', texto: texto, dia: amanha ? chaveDia(dia) : '', compra: compra)), for (final x in l) _json(x)]});
  }

  Future<void> trocarLembretes(List<Lembrete> l) => _guardar({'lembrar': [for (final x in l) _json(x)]});

  Future<void> avisoDeDormir({int? hora, bool? ligado}) {
    final m = _m, h = hora ?? m.horaDeDormir, on = ligado ?? m.avisaDormir;
    marcarSono(h, on);
    return _guardar({'dormir': h, 'avisa': on});
  }
}

/// Um aviso por dia, na hora escolhida; desligado, não fica nenhum.
void marcarSono(int minutos, bool ligado) {
  if (!ligado) {
    AvisosViver.desmarcar(AvisosViver.dormir);
    return;
  }
  final agora = DateTime.now();
  var h = soDia(agora).add(Duration(minutes: minutos % (24 * 60)));
  if (!h.isAfter(agora)) h = h.add(const Duration(days: 1));
  AvisosViver.marcar(AvisosViver.dormir, Mascote.rabbit, h, 'Hora de ir desacelerando', 'Quatro passos simples para dormir melhor.', abre: 'mente', todoDia: true);
}
