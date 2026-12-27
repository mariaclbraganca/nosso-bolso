import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/caminhada.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/avisos_viver_service.dart';
import '../../../core/services/mascote_aviso.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/tela_simples.dart';
import 'acoes_treino.dart';
import 'navegacao.dart' show IrTreino;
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
  int? _min;
  var _com = false, _casa = false, _fechando = false;

  /// Minutos andados; preenchido quando a caminhada termina.
  (int, Caminhada)? _fim;

  void _avisar(Caminhada? c) {
    final agora = DateTime.now(), volta = c?.horaDeVoltar(agora), fim = c?.horaDoFim(agora);
    volta == null ? AvisosViver.desmarcar(AvisosViver.metade) : AvisosViver.marcar(AvisosViver.metade, Mascote.ultrax, volta, 'Hora de voltar', 'Metade do tempo já foi. Faça o mesmo caminho.', abre: 'exercicios', forte: true);
    fim == null ? AvisosViver.desmarcar(AvisosViver.chegada) : AvisosViver.marcar(AvisosViver.chegada, Mascote.ultrax, fim, 'Chegou! Muito bem', 'O tempo que você escolheu terminou.', abre: 'exercicios', forte: true);
  }

  void _guardar(Caminhada? c) {
    ref.mudarTreino({'andando': c?.json});
    _avisar(c);
  }

  void _comecar(int minutos, {bool casa = false}) => _guardar(Caminhada(de: DateTime.now(), minutos: minutos, comAlguem: _com, emCasa: casa, bike: widget.bike && !casa));

  void _terminar(MeuTreino m, Caminhada c) {
    if (_fechando) return;
    _fechando = true;
    final s = c.andou(DateTime.now());
    HapticFeedback.mediumImpact();
    _avisar(null);
    if (s >= 60) ref.guardarCaminhada(m, (s / 60).round(), casa: c.emCasa, parou: s < c.total, bike: c.bike);
    ref.mudarTreino({'andando': null});
    setState(() => _fim = (s ~/ 60 == 0 ? 0 : (s / 60).round(), c));
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null) return const TelaSimples('Caminhada', filhos: [Center(child: CircularProgressIndicator())]);
    final c = m.andando;
    if (_fim case (final min, final feita)) return _Fim(m, min, feita);
    if (c != null) return RelogioVivo(builder: (_, agora) => _andando(m, c, agora));
    if (m.perfil.alerta) {
      return TelaSimples(_titulo, filhos: [FalaUltrax(widget.bike ? 'Você marcou um cuidado de saúde. A bicicleta fica para depois de falar com um médico.' : 'Você marcou um cuidado de saúde. A caminhada fica para depois de falar com um médico.')]);
    }
    return _casa ? _emCasa() : _antes(m);
  }

  String get _titulo => widget.bike ? 'Preparar a bicicleta' : 'Preparar a caminhada';

  List<String> get _cuidados => [
        if (widget.bike) ...[
          'Capacete na cabeça e água na bicicleta.',
          'Confira os freios e os pneus.',
          'Vá pela ciclovia ou no mesmo sentido dos carros. À noite, com luz na frente e atrás.',
          'Celular guardado: eu aviso com som e vibração. Pare antes de olhar.',
        ] else ...[
          'Tênis no pé e água na mão.',
          'Um lugar conhecido e com gente. À noite, com luz.',
          'Celular guardado: eu aviso com som e vibração.',
        ],
        if (!_com) 'Diga a alguém de casa que você saiu.',
      ];

  Widget _antes(MeuTreino m) {
    final sugerido = widget.bike ? m.minutosDeBicicleta : m.minutosDeCaminhada, min = _min ?? sugerido;
    return TelaSimples(_titulo, filhos: [
      const FalaUltrax('Escolha o tempo. Eu aviso a hora de voltar.'),
      Text('Quanto tempo, contando a volta?', style: forte),
      const SizedBox(height: 8),
      Fichas({for (final t in temposDeCaminhada(sugerido, bike: widget.bike)) '$t': '$t minutos'}, marcadas: ['$min'], onTap: (k) => setState(() => _min = int.parse(k))),
      const SizedBox(height: 16),
      Text('Com quem?', style: forte),
      const SizedBox(height: 8),
      Fichas(const {'so': 'Só eu', 'casa': 'Com alguém de casa'}, marcadas: [_com ? 'casa' : 'so'], onTap: (k) => setState(() => _com = k == 'casa')),
      const SizedBox(height: 16),
      CartaoCuidar(titulo: 'Antes de sair', filhos: [
        for (final t in _cuidados)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: NBText.corpo)),
      ]),
      BotaoLargo(widget.bike ? 'Começar a pedalar' : 'Começar a caminhar', tipo: TipoBotao.principal, onTap: () => _comecar(min)),
      BotaoLargo('Está chovendo ou não quero sair', onTap: () => setState(() => _casa = true)),
      const Nota('Sem mapa e sem guardar onde você andou. Quem tem problema de coração, falta de ar ou dor forte fala com o médico antes.'),
    ]);
  }

  Widget _emCasa() => TelaSimples('Caminhar dentro de casa', onVoltar: () => setState(() => _casa = false), filhos: [
        const FalaUltrax('Sem sair também vale. Ponha uma música e venha comigo.'),
        CartaoCuidar(titulo: '5 minutos dentro de casa', filhos: [
          for (final (i, (_, t)) in passosEmCasa.indexed) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${i + 1}. $t', style: NBText.corpo)),
          BotaoLargo('Começar 5 minutos', tipo: TipoBotao.principal, onTap: () => _comecar(5, casa: true)),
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
        BotaoLargo(c.pausada ? 'Continuar' : 'Pausar', onTap: () => _guardar(c.pausada ? c.continuar(DateTime.now()) : c.pausar(DateTime.now()))),
        BotaoLargo('Terminar agora', onTap: () => _terminar(m, c)),
      ]),
      const Nota('Dor no peito, falta de ar forte ou tontura: pare, sente e peça ajuda. Ligue 192.'),
    ]);
  }
}

class _Fim extends ConsumerWidget {
  const _Fim(this.m, this.minutos, this.c);
  final MeuTreino m;
  final int minutos;
  final Caminhada c;

  static const _como = {'leve': ('Foi leve', 'Na próxima, ofereço 5 minutos a mais.'), 'medida': ('Foi na medida', 'Na próxima, fica igual.'), 'pesado': ('Foi pesado', 'Na próxima, ofereço menos tempo.')};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void sair() {
      ref.irHoje();
      Navigator.of(context).pop();
    }

    return TelaSimples(minutos == 0 ? 'Ficou para depois' : c.bike ? 'Pedalada terminada' : 'Caminhada terminada', filhos: [
      FalaCuidar.sweet(
          minutos == 0
              ? 'Tudo bem parar agora. Quando quiser, a gente sai de novo.'
              : 'Você ${c.bike ? 'pedalou' : 'andou'} $minutos ${minutos == 1 ? 'minuto' : 'minutos'}. ${c.emCasa ? 'Mexer o corpo já valeu.' : 'Sair de casa já valeu.'}',
          humor: UnicornMood.celebrate),
      if (minutos == 0)
        BotaoLargo('Voltar', tipo: TipoBotao.principal, onTap: sair)
      else ...[
        Text('Como foi?', style: grande),
        const SizedBox(height: 8),
        for (final e in _como.entries)
          Resposta(e.value.$1, onTap: () {
            ref.comoFoiCaminhada(m, e.key, c.emCasa ? null : proximoTempo(c.minutos, e.key, bike: c.bike), bike: c.bike);
            avisar(c.emCasa ? 'Anotado.' : e.value.$2);
            sair();
          }),
        const Nota('Não mostro calorias nem comparo com ninguém da casa.'),
      ],
    ]);
  }
}
