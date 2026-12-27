import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/cuidar/exercicio/caminhada.dart';
import '../../../core/cuidar/exercicio/passeio.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/caminho_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../pecas/campo_grande.dart';
import '../pecas/tela_simples.dart';
import 'acoes_treino.dart';
import 'passeio_mes.dart';
import 'ultrax_fala.dart';

/// Antes de sair: jeito, tempo, com quem e, se quiser, o caminho.
class PasseioAntes extends ConsumerStatefulWidget {
  const PasseioAntes(this.m, {super.key, required this.bike, required this.onComecar, required this.onEmCasa});
  final MeuTreino m;
  final bool bike;
  final void Function(Caminhada) onComecar;
  final VoidCallback onEmCasa;

  @override
  ConsumerState<PasseioAntes> createState() => _PasseioAntesState();
}

class _PasseioAntesState extends ConsumerState<PasseioAntes> {
  int? _min;
  var _modo = 'passeio', _lugar = '', _marca = false, _familia = false;
  final _fora = <String>{};

  List<String> get _lugares => widget.m.lugares;

  Future<void> _marcar(bool quer) async {
    if (!quer) return setState(() => _marca = false);
    final r = await ref.read(caminhoCelularProvider).pedir();
    if (!mounted) return;
    setState(() => _marca = r == 'sim');
    if (r == 'desligado') avisar('A localização do celular está desligada. Ligue e tente de novo.');
    if (r == 'nao') avisar('Sem a permissão, eu conto só o tempo. Está tudo bem assim.');
  }

  Future<void> _novoLugar() async {
    final t = await abrirTela<String>(context, const _NovoLugar());
    if (t == null || !mounted) return;
    ref.mudarTreino({'lugares': {t, ..._lugares}.take(8).toList()});
    setState(() => _lugar = t);
  }

  @override
  Widget build(BuildContext context) {
    final bike = widget.bike, sugerido = bike ? widget.m.minutosDeBicicleta : widget.m.minutosDeCaminhada, min = _min ?? sugerido;
    final casa = ref.watch(recadosProvider).valueOrNull?.moradores ?? const {};
    final quem = [if (_familia) for (final k in casa.keys) if (!_fora.contains(k)) k];
    return TelaSimples(bike ? 'Preparar a bicicleta' : 'Preparar a caminhada', filhos: [
      FalaUltrax(bike ? 'Bora pedalar? Escolha o jeito e o tempo.' : 'Bora andar? Escolha o jeito e o tempo.'),
      for (final e in modosDePasseio.entries) Resposta(e.value.$1, texto: e.value.$2, marcada: _modo == e.key, onTap: () => setState(() => _modo = e.key)),
      if (_modo == 'lugar')
        CartaoCuidar(titulo: 'Para onde?', filhos: [
          if (_lugares.isNotEmpty) Fichas({for (final l in _lugares) l: l}, marcadas: [_lugar], onTap: (k) => setState(() => _lugar = _lugar == k ? '' : k)),
          BotaoLargo('Outro lugar', onTap: _novoLugar),
        ]),
      const SizedBox(height: 8),
      CartaoCuidar(titulo: 'Quanto tempo, contando a volta?', filhos: [
        Fichas({for (final t in temposDeCaminhada(sugerido, bike: bike)) '$t': '$t minutos'}, marcadas: ['$min'], onTap: (k) => setState(() => _min = int.parse(k))),
      ]),
      CartaoCuidar(titulo: 'Quem vai?', filhos: [
        Fichas(const {'so': 'Só eu', 'casa': 'Em família'}, marcadas: [_familia ? 'casa' : 'so'], onTap: (k) => setState(() => _familia = k == 'casa')),
        if (_familia && casa.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Toque em quem não vai hoje, para tirar.', style: apoio),
          Fichas(casa, marcadas: quem, onTap: (k) => setState(() => _fora.contains(k) ? _fora.remove(k) : _fora.add(k))),
          const SizedBox(height: 8),
          Text('O passeio conta para você e para quem estiver marcado.', style: apoio),
        ] else if (_familia)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text('Não consegui ver quem é da casa agora. Este passeio conta só para você.', style: apoio)),
      ]),
      CartaoCuidar(filhos: [
        Chave('Marcar o caminho', _marca ? 'Mostra a distância e o desenho. Fica só neste celular.' : 'Desligado: conta só o tempo, sem usar a sua localização.', ligada: _marca, onMudou: _marcar),
      ]),
      BotaoLargo('Avisar alguém que vou sair', onTap: () => Share.share(mensagemDeSaida(DateTime.now(), min, bike: bike))),
      const SizedBox(height: 14),
      CartaoCuidar(titulo: 'Antes de sair', cor: NBColors.ambarClaro, filhos: [Pontos(_cuidados(bike))]),
      BotaoLargo(bike ? 'Começar a pedalar' : 'Começar a caminhar',
          tipo: TipoBotao.principal, onTap: () => widget.onComecar(Caminhada(de: DateTime.now(), minutos: min, quem: quem, bike: bike, modo: _modo, lugar: _modo == 'lugar' ? _lugar : '', marca: _marca))),
      BotaoLargo('Está chovendo ou não quero sair', onTap: widget.onEmCasa),
      LinkCuidar('Ver meus passeios do mês', onTap: () => abrirTela(context, const PasseiosDoMes())),
      const Nota('Quem tem problema de coração, falta de ar ou dor forte fala com o médico antes.'),
    ]);
  }

  static List<String> _cuidados(bool bike) => bike
      ? const ['Capacete na cabeça e água na bicicleta.', 'Freios e pneus conferidos.', 'Pela ciclovia ou no mesmo sentido dos carros. À noite, com luz na frente e atrás.', 'Celular guardado: eu aviso com som e vibração. Pare antes de olhar.']
      : const ['Tênis no pé e água na mão.', 'Um lugar conhecido e com gente. À noite, com luz.', 'Celular guardado: eu aviso com som e vibração.'];
}

class _NovoLugar extends StatefulWidget {
  const _NovoLugar();

  @override
  State<_NovoLugar> createState() => _NovoLugarState();
}

class _NovoLugarState extends State<_NovoLugar> {
  final _nome = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TelaSimples('Outro lugar', filhos: [
        CampoGrande(_nome, pergunta: 'Como você chama esse lugar?', exemplo: 'Exemplo: parque, feira. Não precisa do endereço.', limite: 30),
        BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: () {
          final t = _nome.text.trim();
          t.isEmpty ? avisar('Escreva o nome do lugar.') : Navigator.pop(context, t);
        }),
      ]);
}
