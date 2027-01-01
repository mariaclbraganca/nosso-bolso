import 'package:flutter/material.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'conquistas.dart';
import 'dia_celula.dart';
import 'pecas_afazeres.dart';

(String, String) falaDoCalendario(Afazeres a, DateTime hoje) => (
      a.feitosEm(hoje).isNotEmpty ? 'Hoje já entrou. Olha quanta coisa você já fez!' : 'Uma coisa feita já coloca o dia de hoje aqui.',
      'Cada dia com pelo menos uma coisa feita entra na sequência. Dia sem nada é descanso: a sequência espera por você e nunca volta para o zero.',
    );

enum _Ver { dia, semana, mes }

/// O histórico por dia, semana ou mês.
class CalendarioAba extends StatefulWidget {
  const CalendarioAba(this.a, this.hoje, {super.key, required this.fala});
  final Afazeres a;
  final DateTime hoje;
  final String fala;

  @override
  State<CalendarioAba> createState() => _CalendarioAbaState();
}

class _CalendarioAbaState extends State<CalendarioAba> {
  var _ver = _Ver.mes;
  late var _d = widget.hoje;
  Afazeres get a => widget.a;
  DateTime get hoje => widget.hoje;

  void _anda(int s) => setState(() {
        if (_ver != _Ver.mes) {
          _d = somaDias(_d, _ver == _Ver.semana ? 7 * s : s);
        } else {
          final ultimo = DateTime(_d.year, _d.month + s + 1, 0).day;
          _d = DateTime(_d.year, _d.month + s, _d.day > ultimo ? ultimo : _d.day);
        }
      });

  String get _titulo {
    final ini = somaDias(_d, -diaDaSemana(_d)), fim = somaDias(ini, 6);
    String curto(DateTime x) => '${x.day} ${meses[x.month - 1].substring(0, 3)}';
    final semana = semanaLonga[diaDaSemana(_d)];
    return switch (_ver) {
      _Ver.mes => '${meses[_d.month - 1][0].toUpperCase()}${meses[_d.month - 1].substring(1)} de ${_d.year}',
      _Ver.semana => '${curto(ini)} a ${curto(fim)}',
      _Ver.dia => '${semana[0].toUpperCase()}${semana.substring(1)}, ${_d.day} de ${meses[_d.month - 1]}',
    };
  }

  Widget _grade(List<DateTime?> dias) => Column(children: [
        Row(children: [for (final s in semanaCurta) Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Text(s.toLowerCase(), style: apoio))))]),
        const SizedBox(height: 4),
        for (var i = 0; i < dias.length; i += 7)
          Row(children: [
            for (var k = i; k < i + 7; k++)
              Expanded(child: k >= dias.length || dias[k] == null ? const SizedBox.shrink() : DiaCelula(a, dias[k]!, hoje: hoje, marcado: dias[k] == _d, onTap: () => setState(() => _d = dias[k]!))),
          ]),
      ]);

  List<Widget> _doDia() {
    final feitos = a.feitosEm(_d), falta = _d.isBefore(hoje) ? const <Afazer>[] : a.doDia(_d), nome = nomeDoDia(_d, hoje), antigo = feitos.isEmpty && a.dias.contains(_d);
    return [
      GrupoAfazeres('$nome: ${quantos(feitos.length, 'coisa feita', 'coisas feitas')}', feitos),
      GrupoAfazeres(feitos.isEmpty ? '$nome: para fazer' : 'Ainda por fazer', falta),
      if (feitos.isEmpty && falta.isEmpty)
        CartaoCuidar(titulo: nome, filhos: [
          Text(antigo ? 'Este dia está na sua sequência. A lista dele já não fica guardada.' : _d.isAfter(hoje) ? 'Nada anotado para este dia.' : _d == hoje ? 'O dia ainda está aberto.' : 'Dia de descanso. Ele também faz parte.', style: NBText.corpo),
        ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ini = somaDias(_d, -diaDaSemana(_d)), semana = [for (var i = 0; i < 7; i++) somaDias(ini, i)], primeiro = DateTime(_d.year, _d.month);
    final mes = [for (var i = 0; i < diaDaSemana(primeiro); i++) null, for (var i = 1; i <= DateTime(_d.year, _d.month + 1, 0).day; i++) DateTime(_d.year, _d.month, i)];
    final noMes = [for (final x in a.feitos) if (x.em!.year == _d.year && x.em!.month == _d.month) x], diasNoMes = a.dias.where((x) => x.year == _d.year && x.month == _d.month).length;
    final naSemana = semana.fold(0, (s, x) => s + a.feitosEm(x).length);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PlacarSequencia(a.sequencia),
      Semantics(liveRegion: true, child: Text(widget.fala, style: NBText.corpo)),
      const SizedBox(height: 12),
      LadoALado([
        for (final (v, t) in const [(_Ver.dia, 'Dia'), (_Ver.semana, 'Semana'), (_Ver.mes, 'Mês')]) Opcao(t, marcada: _ver == v, onTap: () => setState(() => _ver = v)),
      ]),
      CartaoCuidar(filhos: [
        Row(children: [
          BotaoRedondo('volta', dica: 'Anterior', onTap: () => _anda(-1)),
          Expanded(child: Text(_titulo, textAlign: TextAlign.center, style: grande)),
          BotaoRedondo('vai', dica: 'Próximo', onTap: () => _anda(1)),
        ]),
        if (_ver == _Ver.mes) ...[
          const SizedBox(height: 6),
          _grade(mes),
          const SizedBox(height: 8),
          Text('${quantos(diasNoMes, 'dia', 'dias')} com algo feito, ${quantos(noMes.length, 'coisa', 'coisas')} no mês. Toque em um dia para ver.', style: apoio),
        ],
        if (_ver == _Ver.semana) ...[
          const SizedBox(height: 6),
          _grade(semana),
          const SizedBox(height: 8),
          Text('${quantos(naSemana, 'coisa feita', 'coisas feitas')} nesta semana.', style: apoio),
        ],
      ]),
      if (_ver == _Ver.semana) for (final x in semana.reversed) GrupoAfazeres(nomeDoDia(x, hoje), a.feitosEm(x)) else ..._doDia(),
      if (_d != hoje) LinkCuidar('Voltar para hoje', onTap: () => setState(() => _d = hoje)),
      Conquistas(a, hoje),
    ]);
  }
}

/// Sweet e o número de dias.
class PlacarSequencia extends StatelessWidget {
  const PlacarSequencia(this.n, {super.key});
  final int n;

  @override
  Widget build(BuildContext context) => CartaoCuidar(cor: Paleta.de(context).clara, filhos: [
        Row(children: [
          ExcludeSemantics(child: UnicornWidget(type: UnicornType.sweet, mood: n > 0 ? UnicornMood.celebrate : UnicornMood.wave, size: 84)),
          const SizedBox(width: 14),
          Expanded(
            child: MergeSemantics(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(quantos(n, 'dia', 'dias'), style: NBText.saldo.copyWith(fontSize: 32, color: Paleta.de(context).funda)),
                Text('na sua sequência', style: NBText.corpo),
              ]),
            ),
          ),
        ]),
      ]);
}
