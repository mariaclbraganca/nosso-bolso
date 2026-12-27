import 'package:flutter/widgets.dart';

/// Cada pessoa escolhe se quer ver os personagens. Sem eles, a fala continua.
class BonecoVisivel extends InheritedWidget {
  const BonecoVisivel(this.visivel, {super.key, required super.child});
  final bool visivel;

  static bool de(BuildContext c) => c.dependOnInheritedWidgetOfExactType<BonecoVisivel>()?.visivel ?? true;

  @override
  bool updateShouldNotify(BonecoVisivel antigo) => antigo.visivel != visivel;
}
