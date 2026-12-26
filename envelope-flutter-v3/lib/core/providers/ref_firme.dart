import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um ref que continua valendo depois que a tela que o criou some. Use em toda
/// ação que espera algo (arquivo, foto, folha) e depois ainda precisa guardar.
/// Só serve para ler e mudar; quem observa é a tela.
class RefFirme implements WidgetRef {
  RefFirme(this.context) : _c = ProviderScope.containerOf(context, listen: false);
  final ProviderContainer _c;

  @override
  final BuildContext context;

  @override
  T read<T>(ProviderListenable<T> provider) => _c.read(provider);
  @override
  T refresh<T>(Refreshable<T> provider) => _c.refresh(provider);
  @override
  void invalidate(ProviderOrFamily provider) => _c.invalidate(provider);
  @override
  bool exists(ProviderBase<Object?> provider) => _c.exists(provider);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError('RefFirme não observa');
}

extension FicaFirme on WidgetRef {
  WidgetRef get firme => this is RefFirme ? this : RefFirme(context);
}
