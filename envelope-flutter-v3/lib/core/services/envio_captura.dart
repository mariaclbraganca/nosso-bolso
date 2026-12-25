import 'notificacao_fila_service.dart';

/// Envia ao servidor o que foi lido de uma notificação. Guarda na fila antes
/// de mandar: se o Android fechar o app no meio do envio, nada se perde.
Future<void> enviarCaptura(String endpoint, Map<String, dynamic> dados) async {
  await NotificacaoFilaService.enfileirar(endpoint, dados);
  await NotificacaoFilaService.flush();
}
