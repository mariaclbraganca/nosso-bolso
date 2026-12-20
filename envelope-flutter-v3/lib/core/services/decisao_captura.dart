import 'gemini_decision_service.dart';

/// Gemini Decision 2 na captura: só decide quando o caminho atual não sabe.
/// Sem resposta ou com pouca certeza, tudo segue como antes (fallback).
class DecisaoCaptura {
  DecisaoCaptura._();

  static const ignorar = 'ignorar';

  /// Notificação do Nubank que o regex não reconheceu: o que ela é?
  /// Devolve a origem usada na captura, [ignorar] (não é transação) ou null.
  static Future<String?> origemDaNotificacao(String texto) async {
    final d = await GeminiDecisionService.escolher(
      instrucoes: 'Esta notificação do app do banco Nubank é de que tipo?',
      opcoes: const {
        'nubank_cartao': 'Compra aprovada no cartão de crédito ou débito',
        'nubank_pix_enviado': 'Pix ou transferência que a pessoa enviou ou pagou',
        'nubank_pix_recebido': 'Pix ou transferência que a pessoa recebeu (dinheiro entrando)',
        ignorar: 'Não é uma transação: propaganda, aviso, fatura, limite, rendimento, código',
      },
      entrada: texto,
    );
    if (d == null || d.confianca < GeminiDecisionService.certezaParaAgir) return null;
    return d.escolha;
  }

  /// Categorias aceitas na nota (enum CategoriaItem).
  static const categorias = [
    'Proteínas', 'Carboidratos', 'Hortifrúti', 'Laticínios', 'Padaria', 'Bebidas', 'Lanches',
    'Temperos e Condimentos', 'Limpeza', 'Higiene Pessoal', 'Congelados', 'Grãos e Cereais', 'Outros',
  ];

  /// Itens da NFC-e que vieram com categoria fora do enum ou "Outros":
  /// o Decision 2 escolhe uma categoria do enum. Muda [extraido] no lugar.
  static Future<void> corrigirCategorias(Map<String, dynamic> extraido) async {
    final itens = (extraido['itens'] as List?) ?? const [];
    final duvida = <String, Map>{};
    for (var i = 0; i < itens.length && duvida.length < 30; i++) {
      final it = itens[i];
      if (it is! Map) continue;
      final cat = it['categoria'] as String?;
      if (cat == null || cat == 'Outros' || !categorias.contains(cat)) duvida['item_${i.toString().padLeft(3, '0')}'] = it;
    }
    if (duvida.isEmpty) return;
    final ids = GeminiDecisionService.idsPara(categorias);
    final r = await GeminiDecisionService.escolherCada(
      perguntas: {
        for (final e in duvida.entries) e.key: 'Categoria de supermercado do produto "${e.value['nome_original'] ?? e.value['nome'] ?? ''}"',
      },
      opcoes: {for (final e in ids.entries) e.key: e.value},
      entrada: 'Itens de uma nota fiscal de compra (NFC-e) no Brasil.',
    );
    for (final e in r.entries) {
      final cat = ids[e.value.escolha];
      if (cat != null && e.value.confianca >= GeminiDecisionService.certezaParaAgir) duvida[e.key]!['categoria'] = cat;
    }
    // Nada fora do enum segue adiante (CATEGORIA_ENUM_ONLY).
    for (final it in duvida.values) {
      if (!categorias.contains(it['categoria'])) it['categoria'] = 'Outros';
    }
  }
}
