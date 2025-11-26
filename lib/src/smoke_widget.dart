import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class SmokeWidget extends StatefulWidget {
  final double speed;
  final double smoothness;
  final double chaos;
  final Color color;
  final double opacity;
  final Widget? child;

  const SmokeWidget({
    super.key,
    this.speed = 1.0,
    this.smoothness = 1.0,
    this.chaos = 0.0,
    this.color = const Color(0xAAFFFFFF),
    this.opacity = 1.0,
    this.child,
  });

  @override
  State<SmokeWidget> createState() => _SmokeWidgetState();
}

class _SmokeWidgetState extends State<SmokeWidget>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  double _time = 0.0;
  ui.FragmentProgram? _program;

  @override
  void initState() {
    super.initState();
    _loadShader();
    _ticker = createTicker(_tick)..start();
  }

  Future<void> _loadShader() async {
    try {
      // Use package asset path
      final program = await ui.FragmentProgram.fromAsset(
        'packages/atmospherics_flutter/shaders/smoke.frag',
      );
      setState(() {
        _program = program;
      });
    } catch (e) {
      debugPrint('Error loading shader: $e');
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    setState(() {
      _time = elapsed.inMicroseconds / 1000000.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_program == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.child != null) widget.child!,
        IgnorePointer(
          child: CustomPaint(
            painter: SmokeShaderPainter(
              program: _program!,
              time: _time,
              speed: widget.speed,
              smoothness: widget.smoothness,
              chaos: widget.chaos,
              color: widget.color.withValues(
                alpha: widget.color.a * widget.opacity,
              ),
            ),
            size: Size.infinite,
          ),
        ),
      ],
    );
  }
}

class SmokeShaderPainter extends CustomPainter {
  final ui.FragmentProgram program;
  final double time;
  final double speed;
  final double smoothness;
  final double chaos;
  final Color color;

  SmokeShaderPainter({
    required this.program,
    required this.time,
    required this.speed,
    required this.smoothness,
    required this.chaos,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();

    // Uniforms matching the shader:
    // uTime (float)
    // uResolution (vec2)
    // uColor (vec4)
    // uSpeed (float)
    // uSmoothness (float)
    // uChaos (float)

    shader.setFloat(0, time); // uTime
    shader.setFloat(1, size.width); // uResolution.x
    shader.setFloat(2, size.height); // uResolution.y
    shader.setFloat(3, color.r); // uColor.r
    shader.setFloat(4, color.g); // uColor.g
    shader.setFloat(5, color.b); // uColor.b
    shader.setFloat(6, color.a); // uColor.a
    shader.setFloat(7, speed); // uSpeed
    shader.setFloat(8, smoothness); // uSmoothness
    shader.setFloat(9, chaos); // uChaos

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant SmokeShaderPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.speed != speed ||
        oldDelegate.smoothness != smoothness ||
        oldDelegate.chaos != chaos ||
        oldDelegate.color != color;
  }
}
