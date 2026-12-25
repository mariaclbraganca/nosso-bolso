/// O que a família pode fazer para um objetivo caber, tirado dos números dela.
library;

import '../../ui/theme/nb_theme.dart' show brl;
import '../plano/plano_mensal.dart' show semAcento;
import 'futuro_base.dart';

class AcaoFuturo {
  const AcaoFuturo({required this.chave, required this.titulo, required this.detalhe, this.porMes = 0, this.porAno = 0, this.incerta = false});
  final String chave;
  final String titulo;
  final String detalhe;
  final double porMes;

  /// Entra uma vez por ano, em dezembro.
  final double porAno;

  /// Depende de renda que não é certa: não é sugerida como primeiro passo.
  final bool incerta;
}

/// Cortar aqui mexe com saúde ou obrigação: o app não sugere.
const _semCorte = ['farmacia', 'saude', 'remedio', 'medic', 'escola', 'educa', 'pet', 'crianc', 'bebe', 'dizimo'];
const _facilDeCortar = ['lazer', 'delivery', 'ifood', 'restaurante', 'bar', 'viage', 'compras', 'roupa', 'presente', 'streaming', 'jogo'];

/// Não dá para "comprar mês sim, mês não".
const _todoMes = ['mercado', 'combust', 'gasolina', 'recarga', 'transporte', 'uber', 'lazer', 'viage'];
const _streaming = ['youtube', 'netflix', 'spotify', 'prime', 'disney', 'hbo', 'max', 'globoplay', 'deezer', 'crunchyroll', 'paramount', 'apple tv'];

bool _tem(String nome, List<String> lista) {
  final n = semAcento(nome);
  return lista.any((x) => RegExp('(^|[^a-z])${RegExp.escape(x)}').hasMatch(n));
}

List<AcaoFuturo> acoesPossiveis(FuturoBase b) {
  final cats = [for (final c in b.categorias) if (c.valor >= 50 && !_tem(c.nome, _semCorte)) c]
    ..sort((a, z) => z.valor.compareTo(a.valor));
  final espacadas = [
    for (final c in cats)
      if (c.valor >= 100 && c.compras3Meses > 0 && c.compras3Meses <= 3 && !_tem(c.nome, [..._todoMes, ..._facilDeCortar])) c,
  ];
  final cortes = [for (final c in cats) if (!espacadas.contains(c)) c]
    ..sort((a, z) => (_tem(z.nome, _facilDeCortar) ? 1 : 0) - (_tem(a.nome, _facilDeCortar) ? 1 : 0));
  return [
    for (final c in espacadas)
      AcaoFuturo(
        chave: 'espacar:${c.id}',
        titulo: 'Fazer ${c.nome} durar 2 meses',
        detalhe: '${c.compras3Meses == 1 ? 'Foi 1 compra' : 'Foram ${c.compras3Meses} compras'} em 3 meses. '
            'Se os ${brl(c.valor)} durarem 2 meses, pesam metade por mês.',
        porMes: c.valor / 2,
      ),
    for (final c in b.compromissos)
      if (ehAssinatura(c) && _tem('${c['descricao']}', _streaming))
        AcaoFuturo(
          chave: 'pausar:${semAcento(c['descricao'])}',
          titulo: 'Pausar ${c['descricao']}',
          detalhe: 'Assinatura no cartão.',
          porMes: ((c['valor'] as num?) ?? 0).toDouble(),
        ),
    for (final c in cortes.take(4))
      () {
        final corte = _tem(c.nome, _facilDeCortar) ? 30 : 10;
        return AcaoFuturo(
          chave: 'reduzir:${c.id}',
          titulo: 'Reduzir ${c.nome} em $corte%',
          detalhe: '${brl(c.valor)} vira ${brl(c.valor * (100 - corte) / 100)}.',
          porMes: c.valor * corte / 100,
        );
      }(),
    if (b.decimoTerceiro > 0)
      AcaoFuturo(
        chave: 'decimo',
        titulo: 'Guardar o 13º de dezembro',
        detalhe: 'Usa como base os ${brl(b.decimoTerceiro)} do último dezembro.',
        porAno: b.decimoTerceiro,
      ),
    for (final r in b.incertas)
      if (r.valor > 0)
        AcaoFuturo(
          chave: 'contar:${semAcento(r.nome)}',
          titulo: 'Contar com ${r.nome}',
          detalhe: 'Ainda não é renda certa: só vale se cair todo mês.',
          porMes: r.valor,
          incerta: true,
        ),
  ];
}
