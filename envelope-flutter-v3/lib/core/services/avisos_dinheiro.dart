import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'mascote_aviso.dart';

/// Avisos do dinheiro: Geronimo nas contas e no limite, Astrix nas compras e no
/// começo da semana. O valor fica dentro do app.
class AvisosDinheiro {
  static const _resumo = 7, _compras = 9;
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<bool> _ligado(String chave) async => !kIsWeb && ((await SharedPreferences.getInstance()).getBool(chave) ?? true);

  static Future<void> _marcar(int id, Mascote m, String titulo, String texto, DateTime d, NotificationDetails canal, {String abre = 'financeiro', DateTimeComponents? repete}) =>
      _plugin.zonedSchedule(id, m.titulo(titulo), texto, emBrasilia(d), canal,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: repete, payload: abre);

  /// Toda segunda, às 9h.
  static Future<void> agendarResumo() async {
    if (!await _ligado('notif_financeiro')) return;
    final agora = DateTime.now();
    var d = DateTime(agora.year, agora.month, agora.day, 9);
    while (d.weekday != DateTime.monday || d.isBefore(agora)) {
      d = DateTime(d.year, d.month, d.day + 1, 9);
    }
    await _marcar(_resumo, Mascote.astrix, 'Começou uma semana nova', 'Veja como estão as categorias.', d, avisoDe(Mascote.astrix, 'financeiro', 'Começo da semana', importancia: Importance.defaultImportance), repete: DateTimeComponents.dayOfWeekAndTime);
  }

  static Future<void> cancelarResumo() => _plugin.cancel(_resumo);

  static NotificationDetails _contas(String texto) => avisoDe(Mascote.geronimo, 'contas', 'Contas a pagar', texto: texto, discreto: true);

  /// Dois dias antes, às 9h.
  static Future<void> agendarConta({required int contaId, required String nome, required DateTime vencimento}) async {
    if (!await _ligado('notif_contas')) return;
    final d = DateTime(vencimento.year, vencimento.month, vencimento.day - 2, 9);
    if (d.isAfter(DateTime.now())) await _marcar(100 + contaId, Mascote.geronimo, 'Uma conta vence em 2 dias', nome, d, _contas(nome), abre: 'contas');
  }

  static Future<void> cancelarConta(int contaId) async => kIsWeb ? null : _plugin.cancel(100 + contaId);

  static int _base(String id) => 200 + id.hashCode.abs() % 10000;

  /// As contas fixas do mês que ainda não foram pagas: 2 dias antes e no dia.
  static Future<void> agendarFixos(List<Map<String, dynamic>> fixos, String mes) async {
    if (!await _ligado('notif_contas')) return;
    final primeiro = DateTime.tryParse('$mes-01'), agora = DateTime.now();
    if (primeiro == null) return;
    for (final f in fixos) {
      final dia = f['dia_vencimento'] as int?, id = f['id'] as String?, nome = '${f['nome'] ?? 'Conta fixa'}';
      if (f['pago'] == true || dia == null || id == null) continue;
      final d = DateTime(primeiro.year, primeiro.month, dia, 9), antes = DateTime(d.year, d.month, d.day - 2, 9);
      if (antes.isAfter(agora)) await _marcar(_base(id), Mascote.geronimo, 'Uma conta vence em 2 dias', nome, antes, _contas(nome), abre: 'contas');
      if (d.isAfter(agora)) await _marcar(_base(id) + 1, Mascote.geronimo, 'Uma conta vence hoje', nome, d, _contas(nome), abre: 'contas');
    }
  }

  /// Quando a conta fixa é marcada como paga.
  static Future<void> cancelarFixo(String id) async {
    if (kIsWeb) return;
    await _plugin.cancel(_base(id));
    await _plugin.cancel(_base(id) + 1);
  }

  static Future<void> categoriaNegativa({required String id, required String nome}) async {
    if (!await _ligado('notif_envelope_negativo')) return;
    final texto = 'A categoria $nome passou do valor combinado.';
    await _plugin.show(300 + id.hashCode.abs() % 1000, Mascote.geronimo.titulo('Vamos olhar uma categoria?'), texto, avisoDe(Mascote.geronimo, 'envelope_negativo', 'Categoria acima do combinado', texto: texto, discreto: true), payload: 'financeiro');
  }

  /// Sem nenhuma pendente, o aviso sai do celular: outra pessoa já resolveu.
  static Future<void> comprasPendentes(int quantas) async {
    if (kIsWeb) return;
    if (quantas <= 0) return _plugin.cancel(_compras);
    await _plugin.show(_compras, Mascote.astrix.titulo(quantas == 1 ? 'Tem uma compra para confirmar' : 'Tem $quantas compras para confirmar'), 'Um toque em cada uma já resolve.',
        avisoDe(Mascote.astrix, 'compras_pendentes', 'Compras para confirmar', importancia: Importance.defaultImportance), payload: AbreCompras.destino);
  }
}

/// O mesmo lugar do alarme das 23h30: as compras a confirmar.
abstract final class AbreCompras {
  static const destino = 'fechamento_dia';
}
