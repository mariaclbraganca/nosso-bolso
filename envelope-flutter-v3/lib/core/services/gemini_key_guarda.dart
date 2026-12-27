part of 'gemini_key_service.dart';

const _prefixos = [
  'ia_gemini_key_1',
  'ia_gemini_key_2',
  'ia_gemini_key_3',
];

// Mantém compatibilidade com chave legada salva pela tela antiga
const _legacyKey = 'ia_gemini_api_key';

// Armazenamento seguro (Keystore criptografado no Android). As chaves
// Gemini são secretas — não devem ficar em SharedPreferences (texto plano).
const _secure = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

/// Migra chaves antigas do SharedPreferences (texto plano) para o
/// secure storage, uma única vez. Depois apaga as antigas.
Future<void> _migrarSePreciso() async {
  try {
    final jaMigrou = await _secure.read(key: '_migrado_v1');
    if (jaMigrou == '1') return;
    final prefs = await SharedPreferences.getInstance();
    for (final k in [..._prefixos, _legacyKey]) {
      final v = prefs.getString(k);
      if (v != null && v.isNotEmpty) {
        await _secure.write(key: k, value: v);
        await prefs.remove(k); // remove do armazenamento inseguro
      }
    }
    await _secure.write(key: '_migrado_v1', value: '1');
  } catch (e) {
    debugPrint('GeminiKey: erro na migração p/ secure storage: $e');
  }
}

Future<List<String>> _buscarChavesSupabase() async {
  final chaves = <String>[];
  try {
    // Formato novo: coluna gemini_api_key
    final rows = await supabase
        .from('configuracoes_app')
        .select('gemini_api_key, gemini_key_2, gemini_key_3')
        .limit(1);
    if (rows.isNotEmpty) {
      for (final col in ['gemini_api_key', 'gemini_key_2', 'gemini_key_3']) {
        final v = rows.first[col] as String?;
        if (v != null && v.isNotEmpty) chaves.add(v);
      }
    }
  } catch (_) {}
  if (chaves.isNotEmpty) return chaves;
  try {
    // Legado: chave/valor
    final rows = await supabase
        .from('configuracoes_app')
        .select('valor')
        .eq('chave', 'GEMINI_API_KEY')
        .limit(1);
    if (rows.isNotEmpty) {
      final v = rows.first['valor'] as String?;
      if (v != null && v.isNotEmpty) chaves.add(v);
    }
  } catch (_) {}
  return chaves;
}
