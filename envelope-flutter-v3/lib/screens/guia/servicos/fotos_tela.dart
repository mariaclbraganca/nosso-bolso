import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/guia/trabalho.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/guia_provider.dart';
import '../../../core/providers/relogio_provider.dart';
import '../../../core/services/avisos_viver_service.dart';
import '../../../core/services/mascote_aviso.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/exercicios/pecas_treino.dart' show BarraProgresso;
import '../../cuidar/pecas/campo_grande.dart';
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;
import 'cliente_tela.dart';

/// Quantas fotos editar por dia até a entrega, para saber quando parar.
class FotosTela extends ConsumerWidget {
  const FotosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = trabalhosDeFoto(ref.watch(estadoCuidarProvider).secao('rotina')['fotos']), hoje = diaDoGuia(ref.watch(relogioProvider)), n = fotosDeHoje(l, hoje);
    void guarda(List<TrabalhoFoto> novo) => ref.guardarRotina({'fotos': [for (final t in novo) t.mapa]});
    void troca(TrabalhoFoto t, TrabalhoFoto? por, String fala) {
      final c = ref.read(cuidarProvider.notifier);
      guarda([for (final x in l) if (x.id != t.id) x else if (por != null) por]);
      if (por == null || por.faltam == 0) AvisosViver.desmarcar(_aviso(t.id));
      avisar(fala, desfazer: () => c.guardarSecao('rotina', {'fotos': [for (final x in l) x.mapa]}));
    }

    return TelaSimples('Fotos para entregar', filhos: [
      GuiaFala(UnicornType.happy, l.isEmpty ? 'Tem fotos para entregar? Ponha aqui e eu divido pelos dias.' : n == 0 ? 'Tudo pronto. Pode mandar para os clientes.' : 'Hoje bastam $n fotos para tudo sair no prazo.',
          mais: 'Eu divido o que falta pelos dias até a entrega. Assim você sabe quando parar, sem editar até de madrugada.'),
      for (final t in l)
        CartaoCuidar(titulo: t.nome, filhos: [
          Text(t.faltam == 0 ? 'Pronto para entregar.' : 'Faltam ${t.faltam} de ${t.total}. ${prazoDito(t, hoje)}.', style: NBText.corpo),
          const SizedBox(height: 10),
          BarraProgresso(t.feitas / t.total, NBColors.verde),
          if (t.faltam > 0) ...[
            const SizedBox(height: 12),
            Text('Editei agora', style: forte),
            Fichas(const {'25': '+ 25', '50': '+ 50', '100': '+ 100'}, marcadas: const [], onTap: (k) {
              final novo = t.com(t.feitas + int.parse(k));
              troca(t, novo, '${novo.feitas - t.feitas} fotos anotadas.');
            }),
          ] else ...[
            BotaoLargo('Avisar o cliente', onTap: () => abrirTela(context, const ClienteTela())),
            BotaoLargo('Já entreguei', tipo: TipoBotao.principal, onTap: () => troca(t, null, 'Entregue. Bom trabalho!')),
          ],
          if (t.faltam > 0) LinkCuidar('Tirar da lista', onTap: () => troca(t, null, 'Saiu da lista.')),
        ]),
      BotaoLargo('Pôr um trabalho novo', tipo: l.isEmpty ? TipoBotao.principal : TipoBotao.contorno, onTap: () async {
        final t = await abrirTela<TrabalhoFoto>(context, const _NovoTrabalho());
        if (t == null) return;
        guarda([...l, t]);
        final aviso = DateTime(t.entrega.year, t.entrega.month, t.entrega.day - 2, 13);
        if (aviso.isAfter(DateTime.now())) AvisosViver.marcar(_aviso(t.id), Mascote.happy, aviso, 'Entrega em 2 dias', 'Veja se ainda faltam fotos de ${t.nome}.', abre: 'guia');
      }),
      if (l.isNotEmpty) const Nota('Dois dias antes do prazo eu aviso.'),
    ]);
  }
}

int _aviso(String id) => 8800 + id.codeUnits.fold(0, (s, c) => (s * 31 + c) % 900);

class _NovoTrabalho extends StatefulWidget {
  const _NovoTrabalho();

  @override
  State<_NovoTrabalho> createState() => _NovoTrabalhoState();
}

class _NovoTrabalhoState extends State<_NovoTrabalho> {
  final _nome = TextEditingController(), _total = TextEditingController();
  DateTime? _dia;

  @override
  void dispose() {
    _nome.dispose();
    _total.dispose();
    super.dispose();
  }

  void _guardar() {
    final n = int.tryParse(_total.text.trim()) ?? 0;
    if (n < 1 || n > 20000) return avisar('Diga quantas fotos são. Pode ser mais ou menos.');
    if (_dia == null) return avisar('Escolha o dia da entrega.');
    Navigator.of(context).pop(TrabalhoFoto('${DateTime.now().microsecondsSinceEpoch}', _nome.text.trim().isEmpty ? 'Trabalho de foto' : _nome.text.trim(), n, 0, _dia!));
  }

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now(), hoje = DateTime(h.year, h.month, h.day), d = _dia;
    return TelaSimples('Trabalho novo', filhos: [
      CampoGrande(_nome, pergunta: 'Como você chama este trabalho?', exemplo: 'Exemplo: ensaio no parque', limite: 40, foco: false),
      CampoGrande(_total, pergunta: 'Quantas fotos para editar?', numero: true, foco: false),
      Text('Quando você entrega?', style: grande),
      Fichas({for (final n in const [3, 5, 7, 15]) '$n': 'Em $n dias'}, marcadas: [if (d != null) '${d.difference(hoje).inDays}'], onTap: (k) => setState(() => _dia = DateTime(h.year, h.month, h.day + int.parse(k)))),
      BotaoLargo(d == null ? 'Escolher no calendário' : 'Entrega em ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}. Mudar', onTap: () async {
        final x = await showDatePicker(context: context, initialDate: d ?? hoje, firstDate: hoje, lastDate: DateTime(h.year + 1, h.month, h.day));
        if (x != null && mounted) setState(() => _dia = x);
      }),
      BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: _guardar),
    ]);
  }
}
