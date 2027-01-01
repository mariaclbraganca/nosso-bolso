/// A lista da pessoa, a sequência de dias e o que a casa fez junto.
library;

import '../cuidar/horarios.dart';
import 'afazer.dart';

export 'afazer.dart';

/// Mais que isto de "vem primeiro" por dia pesa, e nada vem primeiro.
const maximoImportantes = 3;
const maximoPorVez = 50;
const marcos = [3, 7, 15, 30, 50, 100, 200, 365];

class Afazeres {
  Afazeres(this.m);
  final Mapa m;

  late final eu = '${m['eu'] ?? ''}';
  late final List<Afazer> itens = [for (final x in (m['itens'] as List?) ?? const []) Afazer.de(x as Map)];

  /// {id: primeiro nome}
  late final Map<String, String> moradores = {for (final p in (m['moradores'] as List?) ?? const []) '${(p as Map)['id']}': '${p['nome']}'};
  Map<String, String> get outros => {...moradores}..remove(eu);

  Afazer? acha(String chave) => itens.where((x) => x.chave == chave && x.situacao != Situacao.x).firstOrNull;
  Afazeres com(List<Afazer> novos) => Afazeres({
        ...m,
        'itens': [for (final x in itens) (novos.where((n) => n.chave == x.chave).firstOrNull ?? x).json, for (final n in novos) if (!itens.any((x) => x.chave == n.chave)) n.json],
      });

  // ── A lista ──────────────────────────────────────────────────────────
  late final List<Afazer> meus = [for (final x in itens) if (x.quem.contains(eu) && x.respondeu(eu)) x];
  late final List<Afazer> abertos = [for (final x in meus) if (x.aberto) x];

  /// Ainda sem a minha resposta. O que já passou não cobra ninguém.
  List<Afazer> convites(DateTime hoje) => [for (final x in itens) if (x.aberto && x.quem.contains(eu) && !x.respondeu(eu) && !(x.dia?.isBefore(soDia(hoje)) ?? false)) x];
  List<Afazer> doDia(DateTime? d) {
    final l = [for (final x in abertos) if (x.dia == (d == null ? null : soDia(d))) x];
    return [...l.where((x) => x.importante), ...l.where((x) => !x.importante)];
  }

  List<Afazer> deAntes(DateTime hoje) => [for (final x in abertos) if (x.dia?.isBefore(soDia(hoje)) ?? false) x]..sort((a, b) => a.dia!.compareTo(b.dia!));

  /// Os dias com algo anotado depois de amanhã.
  List<DateTime> diasAdiante(DateTime hoje) => {for (final x in abertos) if (x.dia?.isAfter(somaDias(soDia(hoje), 1)) ?? false) x.dia!}.toList()..sort();

  /// Só o que eu criei: trazer de volta é de quem criou.
  List<Afazer> get praLa => [for (final x in meus) if (x.situacao == Situacao.l && x.de == eu) x];

  int importantes(DateTime? d, {String fora = ''}) => d == null ? 0 : doDia(d).where((x) => x.importante && x.chave != fora).length;

  /// Importante só enquanto cabe no dia; sem data não compete com ninguém.
  List<Afazer> comLimite(List<Afazer> novos) {
    final usados = <DateTime, int>{};
    return [
      for (final x in novos)
        if (!x.importante || x.dia == null) x
        else if (importantes(x.dia, fora: x.chave) + (usados[x.dia!] ?? 0) < maximoImportantes) _conta(usados, x)
        else x.com(importante: false),
    ];
  }

  static Afazer _conta(Map<DateTime, int> usados, Afazer x) {
    usados[x.dia!] = (usados[x.dia!] ?? 0) + 1;
    return x;
  }

  // ── O que já foi feito ───────────────────────────────────────────────
  late final List<Afazer> feitos = [for (final x in meus) if (x.feito && x.em != null) x];
  List<Afazer> feitosEm(DateTime d) => [for (final x in feitos) if (x.em == soDia(d)) x];

  /// Cada dia com pelo menos uma coisa feita. Dia sem nada é descanso: não
  /// entra e não tira nada do que já entrou.
  late final List<DateTime> dias = ({
    for (final d in (m['dias_antes'] as List?) ?? const []) if (DateTime.tryParse('$d') case final DateTime x) x,
    for (final x in feitos) x.em!,
  }.toList()..sort());
  int get sequencia => dias.length;
  int get maisSeguidos {
    var maior = 0, n = 0;
    DateTime? antes;
    for (final d in dias) {
      n = antes != null && somaDias(antes, 1) == d ? n + 1 : 1;
      antes = d;
      if (n > maior) maior = n;
    }
    return maior;
  }

  int? get proximoMarco => marcos.where((x) => x > sequencia).firstOrNull;

  /// Só o número: o que cada pessoa faz para si continua só dela.
  int casaNoMes(DateTime hoje) => ((m['outros_no_mes'] as num?)?.toInt() ?? 0) + feitos.where((x) => x.em!.year == hoje.year && x.em!.month == hoje.month).length;
  static int metaDaCasa(int feitas) => (feitas ~/ 25 + 1) * 25;

  // ── Com quem ─────────────────────────────────────────────────────────
  String nome(String id) => moradores[id] ?? 'Alguém da casa';
  String comQuem(Afazer x) {
    final com = [for (final i in x.quem) if (i != eu) i], espera = x.aberto ? [for (final i in com) if (!x.respondeu(i)) nome(i)] : const <String>[], nao = [for (final i in x.nao) nome(i)];
    return [
      if (com.isNotEmpty) 'Com ${moradores.length > 2 && com.length == moradores.length - 1 ? 'todos da casa' : juntar([for (final i in com) nome(i)])}',
      if (espera.isNotEmpty) '${juntar(espera)} ainda não ${espera.length > 1 ? 'responderam' : 'respondeu'}',
      if (nao.isNotEmpty) '${juntar(nao)} não ${nao.length > 1 ? 'podem' : 'pode'} desta vez',
    ].join('. ');
  }
}

/// "Ana, Léo e Bia".
String juntar(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} e ${l.last}';

/// "1 dia", "3 dias".
String quantos(int n, String um, String varios) => '$n ${n == 1 ? um : varios}';
