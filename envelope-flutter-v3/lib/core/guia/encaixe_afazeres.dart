/// Os afazeres do dia nos horários livres do guia, um por espaço. Comer, dormir
/// e trabalhar não saem do lugar, e o tempo livre nunca fica com menos de 30.
library;

import '../afazeres/afazer.dart';
import 'passos_guia.dart';
import 'rotina.dart';

const tempoDoAfazer = 20, folgaDoAfazer = 5, maximoNoGuia = 3, _livreMinimo = 30;

/// Um espaço: onde começa e até quando ainda dá para começar.
typedef _Espaco = ({String chave, int inicio, int ate});

/// A chave vem do passo de antes: o espaço é o mesmo quando o dia anda.
String _chave(PassoGuia antes) => 'af-${antes.chave}';

List<_Espaco> _espacos(Rotina r, DateTime dia, List<PassoGuia> l) {
  final util = r.fora && dia.weekday <= DateTime.friday, meioDia = r.hora('acorda') + 60 > 720 ? r.hora('acorda') + 60 : 720, noite = r.hora('deita') - 60, e = <_Espaco>[];
  var fim = 0;
  for (final (i, p) in l.indexed) {
    if (p.fim > fim) fim = p.fim;
    final prox = i + 1 < l.length ? l[i + 1].inicio : noite;
    if (p.chave == 'livre') {
      // Começa no lugar dele; o tempo livre anda, e só encolhe se for preciso.
      final ate = (prox < noite ? prox : noite) - _livreMinimo - folgaDoAfazer - tempoDoAfazer;
      if (ate >= p.inicio) e.add((chave: _chave(p), inicio: p.inicio, ate: ate));
      continue;
    }
    if (prox > noite || fim < meioDia || util && p.inicio < r.hora('chega')) continue;
    if (i + 1 < l.length && l[i + 1].chave == 'livre') continue; // este espaço é o do tempo livre
    if (prox - fim >= tempoDoAfazer + 2 * folgaDoAfazer) e.add((chave: _chave(p), inicio: fim + folgaDoAfazer, ate: prox - tempoDoAfazer));
  }
  return e;
}

/// A ordem da vez: os importantes primeiro; quem foi trocado vai para o fim.
List<Afazer> filaDoGuia(List<Afazer> l, DiaGuia d) {
  final vez = {for (final x in l) d.troca(x.chave)}.toList()..sort();
  return [for (final v in vez) ...l.where((x) => d.troca(x.chave) == v)];
}

DiaGuia paraOFimDaFila(DiaGuia d, String chave, List<Afazer> l) {
  final ultimo = l.fold(0, (m, x) => d.troca(x.chave) > m ? d.troca(x.chave) : m);
  return d.trocar(chave, ultimo + 1 - d.troca(chave)).mudar('so5', '');
}

/// [lista]: os do dia, ainda por fazer, com os importantes primeiro.
List<PassoGuia> comAfazeres(Rotina r, DateTime dia, List<PassoGuia> passos, List<Afazer> lista, {DiaGuia d = const DiaGuia(), int minuto = 0, String Function(Afazer x)? comQuem}) {
  if (!r.afazeresNoGuia) return passos;
  final l = [...passos], fila = filaDoGuia(lista, d), maximo = d.leve ? 1 : maximoNoGuia;
  var usados = 0, n = 0;
  for (final e in _espacos(r, dia, passos)) {
    if (usados >= maximo) break;
    final quer = e.inicio + d.atraso(e.chave), ini = quer > e.ate ? e.ate : quer, resolvido = d.acabou(e.chave);
    // O espaço que já passou não cobra: o afazer vai para o próximo.
    if (!resolvido && (n >= fila.length || minuto > ini + tempoDoAfazer + 60)) continue;
    usados++;
    final livre = e.chave == 'af-livre' ? l.indexWhere((p) => p.chave == 'livre') : -1;
    if (livre >= 0) l[livre] = _depoisDoAfazer(l, livre, ini + tempoDoAfazer + folgaDoAfazer, r.hora('deita') - 60);
    if (resolvido) continue;
    final x = fila[n++], com = comQuem?.call(x) ?? '';
    l.add(PassoGuia(e.chave, ini, tempoDoAfazer, 'afazer', 'happy', x.texto, com.isEmpty ? 'É um dos seus afazeres de hoje.' : '$com. É um dos afazeres de hoje.', afazer: x.chave));
  }
  return l..sort((a, b) => a.inicio == b.inicio ? a.fim.compareTo(b.fim) : a.inicio.compareTo(b.inicio));
}

PassoGuia _depoisDoAfazer(List<PassoGuia> l, int i, int ini, int noite) {
  final p = l[i], prox = [for (final x in l) if (x.inicio > p.inicio && x.chave != 'livre') x.inicio, noite].reduce((a, b) => a < b ? a : b), cabe = prox - ini;
  return PassoGuia(p.chave, ini, cabe < p.minutos ? cabe : p.minutos, p.tipo, p.quem, p.titulo, p.texto);
}

/// Mais 15 minutos a partir de [minuto] ainda cabem neste espaço?
bool cabeAdiarAfazer(Rotina r, DateTime dia, List<PassoGuia> passos, PassoGuia p, int minuto) {
  final e = _espacos(r, dia, passos).where((e) => e.chave == p.chave).firstOrNull;
  return e != null && p.inicio + quantoAdiar(p, minuto) <= e.ate;
}
