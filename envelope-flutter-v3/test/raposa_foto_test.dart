import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/ui/unicorn/raposa_painter.dart';
import 'package:nosso_bolso_v3/ui/unicorn/unicorn.dart';
import 'apoio_fotos.dart';

void main() => testWidgets('raposa em cada humor', (t) async {
      t.view.physicalSize = const Size(1300, 420);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF1F2F8),
          body: Row(children: [
            for (final m in [UnicornMood.idle, UnicornMood.celebrate, UnicornMood.thinking, UnicornMood.sad])
              CustomPaint(size: const Size(260, 302), painter: RaposaPainter(mood: m, t: .3, blink: 0, tailWag: .3)),
            CustomPaint(size: const Size(72, 84), painter: RaposaPainter(mood: UnicornMood.focus, t: 0, blink: 0)),
            const UnicornWidget(type: UnicornType.happy, size: 72, animate: false),
          ]),
        ),
      ));
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      if (pastaFotos.isNotEmpty) await foto(t, 'raposa');
    });
