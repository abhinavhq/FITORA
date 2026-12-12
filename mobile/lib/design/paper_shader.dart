import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class ShaderPreferences extends InheritedWidget {
  final bool enabled;
  const ShaderPreferences({
    super.key,
    required this.enabled,
    required super.child,
  });
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ShaderPreferences>()
          ?.enabled ??
      false;
  @override
  bool updateShouldNotify(ShaderPreferences old) => old.enabled != enabled;
}

class PaperShader extends StatefulWidget {
  final Color color;
  final Widget fallback;
  final Future<ui.FragmentProgram?> Function()? loader;
  const PaperShader({
    super.key,
    required this.color,
    required this.fallback,
    this.loader,
  });
  static Future<ui.FragmentProgram?>? _program;
  static Future<ui.FragmentProgram?> program() => _program ??= () async {
    try {
      return await ui.FragmentProgram.fromAsset('shaders/paper_grain.frag');
    } catch (_) {
      return null;
    }
  }();
  @override
  State<PaperShader> createState() => _PaperShaderState();
}

class _PaperShaderState extends State<PaperShader> {
  ui.FragmentShader? shader;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final program = await (widget.loader ?? PaperShader.program)();
      if (!mounted || program == null) return;
      final instance = program.fragmentShader();
      if (mounted)
        setState(() => shader = instance);
      else
        instance.dispose();
    } catch (_) {
      /* Preserve the real canvas fallback on unsupported renderers. */
    }
  }

  @override
  void dispose() {
    shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => shader == null
      ? widget.fallback
      : CustomPaint(
          painter: _PaperPainter(shader!, widget.color),
          child: const SizedBox.expand(),
        );
}

class _PaperPainter extends CustomPainter {
  final ui.FragmentShader shader;
  final Color color;
  _PaperPainter(this.shader, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, color.r);
    shader.setFloat(3, color.g);
    shader.setFloat(4, color.b);
    shader.setFloat(5, color.a);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PaperPainter old) =>
      old.shader != shader || old.color != color;
}
