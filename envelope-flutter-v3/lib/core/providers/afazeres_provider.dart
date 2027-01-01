import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../afazeres/afazeres.dart';
import '../cuidar/horarios.dart';
import '../guia/rotina.dart';
import '../services/avisos_viver_service.dart';
import '../services/mascote_aviso.dart';
import '../services/sino_familia.dart';
import 'casa_provider.dart' show GuardadoNotifier;
import 'cuidar_provider.dart';
import 'relogio_provider.dart';

export '../afazeres/afazeres.dart';

/// Muda quando alguém da família gravou ou o app voltou para a frente.
final sinalAfazeresProvider = Provider<Object>((_) => Object());

/// O dia de hoje; vira sozinho à meia-noite.
final hojeProvider = Provider<DateTime>((ref) => soDia(agoraVivo(ref)));

final _sorte = Random();
String novaChave() => 'af-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_sorte.nextInt(1 << 31).toRadixString(36)}';

class AfazeresNotifier extends GuardadoNotifier<Afazeres> {
  @override
  String get nome => 'afazeres';
  @override
  Afazeres get vazio => Afazeres(const {});
  @override
  Afazeres ler(Object json) => Afazeres((json as Map).cast<String, dynamic>());
  @override
  Object escrever(Afazeres v) => v.m;
  @override
  Future<Object> buscar() => api.afazeres();

  @override
  Future<Afazeres> build() {
    ref.listen(sinalAfazeresProvider, (_, __) => atualizar());
    return super.build();
  }

  Afazeres get _a => state.valueOrNull ?? vazio;

  /// Um envio de cada vez, na ordem dos toques: marcar e desfazer depressa
  /// nunca chega trocado ao servidor.
  Future<void> _fila = Future.value();

  Future<void> _faz(List<Afazer> novos, Future<void> Function() envio) async {
    final divide = [...novos, for (final x in novos) if (_a.acha(x.chave) case final Afazer antes) antes].any((x) => x.quem.length > 1 || x.nao.isNotEmpty), vez = _fila.then((_) => envio());
    _fila = vez.catchError((_) {});
    try {
      await mudar(_a.com(novos), () => vez);
    } catch (_) {
      atualizar(); // mostra o que o servidor tem de verdade
      rethrow;
    }
    if (divide) SinoFamilia.gravou();
  }

  Future<void> guardar(List<Afazer> l) {
    final novos = _a.comLimite(l);
    return _faz(novos, () => api.guardarAfazeres([for (final x in novos) x.envio]));
  }

  /// O afazer já com o estado novo. Desfazer é mandar o de antes.
  Future<void> mudarEstado(List<Afazer> l) => _faz(l, () async {
        for (final x in l) {
          await api.mudarAfazer(x.chave, x.estado);
        }
      });
  Future<void> responder(List<Afazer> l, bool? sim) => _faz([for (final x in l) x.resposta(_a.eu, sim)], () async {
        for (final x in l) {
          await api.responderAfazer(x.chave, sim);
        }
      });
}

final afazeresProvider = AsyncNotifierProvider<AfazeresNotifier, Afazeres>(AfazeresNotifier.new);

/// A que horas lembrar de anotar o dia seguinte; 0 = não lembrar.
const horaDaVespera = 20;
final vesperaProvider = Provider<int?>((ref) {
  final e = ref.watch(estadoCuidarProvider);
  return e.lido ? (e.secao('ajudas')['vespera'] as num?)?.toInt() ?? horaDaVespera : null;
});

final _rotinaProvider = Provider<Rotina>((ref) => Rotina(ref.watch(estadoCuidarProvider).secao('rotina')));
final afazeresNoGuiaProvider = Provider<bool>((ref) => ref.watch(_rotinaProvider).afazeresNoGuia);

/// Quem usa o guia responde no passo da noite, e este aviso se cala.
final vesperaNoGuiaProvider = Provider<bool>((ref) => ref.watch(_rotinaProvider).vesperaNoGuia);

/// O aviso não diz o que está anotado: pode aparecer na tela bloqueada.
final vigiaVesperaProvider = Provider<void>((ref) {
  final h = ref.watch(vesperaProvider), noGuia = ref.watch(vesperaNoGuiaProvider);
  if (h == null) return;
  if (h == 0 || noGuia) {
    AvisosViver.desmarcar(AvisosViver.vespera);
    return;
  }
  final agora = DateTime.now(), hoje = DateTime(agora.year, agora.month, agora.day, h);
  AvisosViver.marcar(AvisosViver.vespera, Mascote.happy, hoje.isAfter(agora) ? hoje : somaDias(hoje, 1), 'Como vai ser amanhã?', 'Anote agora e descanse a cabeça.', abre: 'vespera', todoDia: true);
});
