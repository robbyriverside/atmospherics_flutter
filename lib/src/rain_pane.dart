import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class RainPane extends StatefulWidget {
  final Widget child;
  final double rainIntensity; // 0.0 to 1.0
  final double volume; // 0.0 to 1.0
  final Color rainColor;

  const RainPane({
    super.key,
    required this.child,
    this.rainIntensity = 0.5,
    this.volume = 0.5,
    this.rainColor = const Color(0x999E9E9E),
  });

  @override
  State<RainPane> createState() => _RainPaneState();
}

class _RainPaneState extends State<RainPane>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Random _random = Random();
  final List<RainDrop> _drops = [];

  // Sound state
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    _initAudio();
  }

  Future<void> _initAudio() async {
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    try {
      final bytes = await rootBundle.load(
        'packages/atmospherics_flutter/assets/rain.wav',
      );
      debugPrint('Loaded rain sound: ${bytes.lengthInBytes} bytes');
      await _audioPlayer.setSource(
        BytesSource(bytes.buffer.asUint8List(), mimeType: 'audio/wav'),
      );
      _updateAudio();
    } catch (e) {
      debugPrint('Error loading rain sound: $e');
    }
  }

  @override
  void didUpdateWidget(RainPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rainIntensity != widget.rainIntensity ||
        oldWidget.volume != widget.volume) {
      _updateAudio();
    }
  }

  void _updateAudio() {
    // Sound intensity logic:
    // Base volume is controlled by the volume slider.
    // Rain intensity also affects volume (heavier rain = louder).
    // We map intensity 0.0-1.0 to a factor 0.2-1.0 so even light rain has some sound if volume is up.
    final intensityFactor = 0.2 + (0.8 * widget.rainIntensity);
    final targetVolume = widget.volume * intensityFactor;

    if (targetVolume > 0 && !_isPlaying) {
      _audioPlayer.resume();
      _isPlaying = true;
    } else if (targetVolume <= 0 && _isPlaying) {
      _audioPlayer.pause();
      _isPlaying = false;
    }

    if (_isPlaying) {
      _audioPlayer.setVolume(targetVolume);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: RainPainter(
                  intensity: widget.rainIntensity,
                  color: widget.rainColor,
                  random: _random,
                  drops: _drops,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
      ],
    );
  }
}

class RainDrop {
  double x;
  double y;
  double speed;
  double length;
  double thickness;

  RainDrop({
    required this.x,
    required this.y,
    required this.speed,
    required this.length,
    required this.thickness,
  });
}

class RainPainter extends CustomPainter {
  final double intensity;
  final Color color;
  final Random random;
  final List<RainDrop> drops;

  RainPainter({
    required this.intensity,
    required this.color,
    required this.random,
    required this.drops,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round;

    // Manage drops
    // Target count based on intensity and area
    // A rough heuristic: 100 drops for low, 1000 for high, scaled by size?
    // Let's keep it simple: max 500 drops.
    final int targetCount = (intensity * 500).toInt().clamp(0, 500);

    // Add new drops if needed
    while (drops.length < targetCount) {
      drops.add(_createDrop(size));
    }

    // Remove excess drops
    if (drops.length > targetCount) {
      drops.removeRange(targetCount, drops.length);
    }

    // Update and draw drops
    for (var i = 0; i < drops.length; i++) {
      final drop = drops[i];

      // Draw
      paint.strokeWidth = drop.thickness;
      canvas.drawLine(
        Offset(drop.x, drop.y),
        Offset(drop.x, drop.y + drop.length),
        paint,
      );

      // Update position
      // Speed also increases with intensity slightly
      final speedMultiplier = 1.0 + (intensity * 0.5);
      drop.y += drop.speed * speedMultiplier;

      // Reset if off screen
      if (drop.y > size.height) {
        _resetDrop(drop, size);
      }
    }
  }

  RainDrop _createDrop(Size size) {
    return RainDrop(
      x: random.nextDouble() * size.width,
      y:
          random.nextDouble() *
          size.height, // Start randomly on screen initially
      speed: 10 + random.nextDouble() * 10,
      length: 10 + random.nextDouble() * 10,
      thickness: 1 + random.nextDouble(),
    );
  }

  void _resetDrop(RainDrop drop, Size size) {
    drop.x = random.nextDouble() * size.width;
    drop.y = -drop.length; // Start just above screen
    drop.speed = 10 + random.nextDouble() * 10;
    drop.length = 10 + random.nextDouble() * 10;
    drop.thickness = 1 + random.nextDouble();
  }

  @override
  bool shouldRepaint(covariant RainPainter oldDelegate) {
    return true; // Always repaint for animation
  }
}
