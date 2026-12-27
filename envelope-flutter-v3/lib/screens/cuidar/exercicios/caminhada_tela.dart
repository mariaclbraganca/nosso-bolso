import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/caminhada.dart';
import '../../../core/cuidar/exercicio/caminho.dart';
import '../../../core/cuidar/exercicio/passeio.dart' show trocasDoModo;
import '../../../core/providers/passeio_provider.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/avisos_viver_service.dart';
import '../../../core/services/caminho_service.dart';
import '../../../core/services/mascote_aviso.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/tela_simples.dart';
import 'acoes_treino.dart';
import 'folhas_treino.dart' show ligar;
import 'passeio_antes.dart';
import 'passeio_fim.dart';
import 'pecas_treino.dart' show BarraProgresso;
import 'ultrax_fala.dart';

/// Preparar, andar e contar como foi. O que está acontecendo fica guardado:
/// fechar o app não perde a caminhada.
class CaminhadaTela extends ConsumerStatefulWidget {
  const CaminhadaTela({super.key, this.bike = false});
  final bool bike;

  @override
  ConsumerState<CaminhadaTela> createState() => _CaminhadaTelaState();
}

class _CaminhadaTelaState extends ConsumerState<CaminhadaTela> {
  var _casa = false, _fechando = false;

  /// Minutos andados; preenchido quando a caminhada termina.
  (int, Caminhada)? _fim;

  void _avisar(Caminhada? c) {
    final agora = DateTime.now(), volta = c?.horaDeVoltar(agora), fim = c?.horaDoFim(agora);
    volta == null ? AvisosViver.desmarcar(AvisosViver.metade) : AvisosViver.marcar(AvisosViver.metade, Mascote.ultrax, volta, 'Hora de voltar', 'Metade do tempo já foi. Faça o mesmo caminho.', abre: 'exercicios', forte: true);
    fim == null ? AvisosViver.desmarcar(AvisosViver.chegada) : AvisosViver.marcar(AvisosViver.chegada, Mascote.ultrax, fim, 'Chegou! Muito bem', 'O tempo que você escolheu terminou.', abre: 'exercicios', forte: true);
    // Com o celular no bolso, cada troca do jeito escolhido também avisa.
    final foi = c?.andou(agora) ?? 0, trocas = c == null || fim == null || c.emCasa ? const <(int, String)>[] : [for (final t in trocasDoModo(c.modo, c.total)) if (t.$1 > foi) t];
    for (var i = 0; i < AvisosViver.maximoDeTrocas; i++) {
      i < trocas.length
          ? AvisosViver.marcar(AvisosViver.troca + i, Mascote.ultrax, agora.add(Duration(seconds: trocas[i].$1 - foi)), trocas[i].$2, 'Pare antes de olhar o celular.', abre: 'exercicios', forte: c!.modo == 'ritmo')
          : AvisosViver.desmarcar(AvisosViver.troca + i);
    }
  }

  void _guardar(Caminhada? c) {
    ref.mudarTreino({'andando': c?.json});
    _avisar(c);
  }

  Future<void> _comecar(Caminhada c) async {
    final marcou = c.marca && await ref.read(caminhoCelularProvider).marcar(novo: true);
    if (!mounted) return;
    if (c.marca && !marcou) avisar('Não consegui marcar o caminho. Vou contar só o tempo.');
    _guardar(c.marca == marcou ? c : Caminhada(de: c.de, minutos: c.minutos, quem: c.quem, bike: c.bike, modo: c.modo, lugar: c.lugar));
  }

  void _pausar(Caminhada c) {
    if (c.marca) c.pausada ? ref.read(caminhoCelularProvider).marcar() : ref.read(caminhoCelularProvider).parar();
    _guardar(c.pausada ? c.continuar(DateTime.now()) : c.pausar(DateTime.now()));
  }

  void _terminar(MeuTreino m, Caminhada c) {
    if (_fechando) return;
    _fechando = true;
    final s = c.andou(DateTime.now()), min = s < 60 ? 0 : (s / 60).round();
    HapticFeedback.mediumImpact();
    _avisar(null);
    if (c.marca) ref.read(caminhoCelularProvider).parar();
    if (min > 0) {
      ref.guardarCaminhada(m, min, casa: c.emCasa, parou: s < c.total, bike: c.bike, lugar: c.lugar, emFamilia: c.quem.isNotEmpty);
      PasseioFamilia.contar(ref, minutos: min, bike: c.bike, quem: c.quem, dia: DateTime.now());
    }
    ref.mudarTreino({'andando': null});
    setState(() => _fim = (min, c));
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null) return const TelaSimples('Caminhada', filhos: [Center(child: CircularProgressIndicator())]);
    final c = m.andando;
    if (_fim case (final min, final feita)) return PasseioFim(m, min, feita);
    if (c != null) return RelogioVivo(builder: (_, agora) => _andando(m, c, agora));
    if (m.perfil.alerta) {
      return TelaSimples(widget.bike ? 'Preparar a bicicleta' : 'Preparar a caminhada', filhos: [FalaUltrax(widget.bike ? 'Você marcou um cuidado de saúde. A bicicleta fica para depois de falar com um médico.' : 'Você marcou um cuidado de saúde. A caminhada fica para depois de falar com um médico.')]);
    }
    return _casa ? _emCasa() : PasseioAntes(m, bike: widget.bike, onComecar: _comecar, onEmCasa: () => setState(() => _casa = true));
  }

  Widget _emCasa() => TelaSimples('Caminhar dentro de casa', onVoltar: () => setState(() => _casa = false), filhos: [
        const FalaUltrax('Sem sair também vale. Ponha uma música e venha comigo.'),
        CartaoCuidar(titulo: '5 minutos dentro de casa', filhos: [
          for (final (i, (_, t)) in passosEmCasa.indexed) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${i + 1}. $t', style: NBText.corpo)),
          BotaoLargo('Começar 5 minutos', tipo: TipoBotao.principal, onTap: () => _comecar(Caminhada(de: DateTime.now(), minutos: 5, emCasa: true))),
        ]),
      ]);

  Widget _andando(MeuTreino m, Caminhada c, DateTime agora) {
    final acabou = c.acabou(agora);
    if (acabou) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _terminar(m, c) : null);
    return TelaSimples(c.bike ? 'Pedalando' : 'Caminhando', filhos: [
      FalaUltrax(c.pausada ? 'Pausa. Quando quiser, a gente continua.' : falaDaCaminhada(c, agora), sozinho: true),
      CartaoCuidar(cor: NBColors.verdeClaro, meio: true, filhos: [
        Text('Faltam', style: NBText.corpo),
        Text(relogioDe(c.falta(agora)), style: NBText.saldo.copyWith(fontSize: 56, height: 1.1)),
        const SizedBox(height: 10),
        BarraProgresso(c.andou(agora) / c.total, NBColors.verde),
        if (c.marca) _DistanciaAgora(bike: c.bike, vez: c.andou(agora) ~/ 10),
        BotaoLargo(c.pausada ? 'Continuar' : 'Pausar', onTap: () => _pausar(c)),
        BotaoLargo('Terminar agora', onTap: () => _terminar(m, c)),
      ]),
      CartaoCuidar(titulo: 'Preciso de ajuda', cor: NBColors.ambarClaro, filhos: [
        Text('Dor no peito, falta de ar forte ou tontura: pare e sente.', style: NBText.corpo),
        BotaoLargo('Ligar para o 192', onTap: () => ligar('192')),
        BotaoLargo('Abrir o telefone para ligar para casa', onTap: () => ligar('')),
      ]),
    ]);
  }
}

/// Relê o arquivo do caminho a cada 10 segundos.
class _DistanciaAgora extends ConsumerStatefulWidget {
  const _DistanciaAgora({required this.bike, required this.vez});
  final bool bike;
  final int vez;

  @override
  ConsumerState<_DistanciaAgora> createState() => _DistanciaAgoraState();
}

class _DistanciaAgoraState extends ConsumerState<_DistanciaAgora> {
  late var _texto = ref.read(caminhoCelularProvider).ler();

  @override
  void didUpdateWidget(_DistanciaAgora a) {
    super.didUpdateWidget(a);
    if (a.vez != widget.vez) _texto = ref.read(caminhoCelularProvider).ler();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: _texto,
        builder: (_, s) => Padding(padding: const EdgeInsets.only(top: 10), child: Text(s.hasData ? '${distanciaDita(Caminho.ler(s.data!, bike: widget.bike).metros)} até agora' : 'Marcando o caminho', style: forte)),
      );
}
