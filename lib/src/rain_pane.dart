import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class RainPane extends StatefulWidget {
  final Widget child;
  final double rainIntensity; // 0.0 to 1.0
  final double volume; // 0.0 to 1.0
  final Color rainColor;
  final double windSpeed; // -1.0 to 1.0 (negative = left, positive = right)

  const RainPane({
    super.key,
    required this.child,
    this.rainIntensity = 0.5,
    this.volume = 0.5,
    this.rainColor = const Color(0x999E9E9E),
    this.windSpeed = 0.0,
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
  final List<Splash> _splashes = [];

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
    // Heavy rain obscuration
    Widget content = widget.child;

    // Apply blur for heavy rain
    if (widget.rainIntensity > 0.6) {
      final blurSigma = (widget.rainIntensity - 0.6) * 5.0; // 0.0 to 2.0
      content = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: content,
      );
    }

    // Apply darkening for heavy rain
    final darkening = widget.rainIntensity > 0.5
        ? (widget.rainIntensity - 0.5) *
              0.6 // 0.0 to 0.3
        : 0.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        if (darkening > 0)
          Container(color: Colors.black.withValues(alpha: darkening)),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: RainPainter(
                  intensity: widget.rainIntensity,
                  color: widget.rainColor,
                  windSpeed: widget.windSpeed,
                  random: _random,
                  drops: _drops,
                  splashes: _splashes,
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
  double z; // 0.0 (far) to 1.0 (near)
  double speed;
  double length;
  double thickness;

  RainDrop({
    required this.x,
    required this.y,
    required this.z,
    required this.speed,
    required this.length,
    required this.thickness,
  });
}

class Splash {
  double x;
  double y;
  double radius;
  double maxRadius;
  double life; // 1.0 to 0.0
  double decay;

  Splash({
    required this.x,
    required this.y,
    required this.radius,
    required this.maxRadius,
    required this.life,
    required this.decay,
  });
}

class RainPainter extends CustomPainter {
  final double intensity;
  final Color color;
  final double windSpeed;
  final Random random;
  final List<RainDrop> drops;
  final List<Splash> splashes;

  RainPainter({
    required this.intensity,
    required this.color,
    required this.windSpeed,
    required this.random,
    required this.drops,
    required this.splashes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeCap = StrokeCap.round;

    // Pooling Effect
    // Pool starts forming at intensity > 0.5
    double poolHeight = 0.0;
    if (intensity > 0.5) {
      // Max pool height is 10% of screen height
      poolHeight = (intensity - 0.5) * 2.0 * (size.height * 0.1);

      final poolRect = Rect.fromLTRB(
        0,
        size.height - poolHeight,
        size.width,
        size.height,
      );
      final poolPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.0), color.withValues(alpha: 0.8)],
        ).createShader(poolRect);

      canvas.drawRect(poolRect, poolPaint);
    }

    // Manage drops
    // Target count based on intensity
    // Max drops increased for realism
    final int targetCount = (intensity * 1000).toInt().clamp(0, 1000);

    // Add new drops if needed
    while (drops.length < targetCount) {
      drops.add(_createDrop(size));
    }

    // Remove excess drops
    if (drops.length > targetCount) {
      drops.removeRange(targetCount, drops.length);
    }

    // Sort drops by Z so far ones are drawn first (painters algorithm)
    drops.sort((a, b) => a.z.compareTo(b.z));

    // Update and draw drops
    for (var i = 0; i < drops.length; i++) {
      final drop = drops[i];

      // Properties based on depth (z)
      // z=0 (far): small, slow, transparent
      // z=1 (near): big, fast, opaque
      final scale = 0.5 + (drop.z * 0.5);
      final alpha = 0.3 + (drop.z * 0.7);

      paint.color = color.withValues(alpha: color.a * alpha);
      paint.strokeWidth = drop.thickness * scale;

      // Wind effect
      // Wind affects x position as it falls
      final windOffset = windSpeed * 20.0 * scale;

      canvas.drawLine(
        Offset(drop.x, drop.y),
        Offset(drop.x + windOffset, drop.y + drop.length * scale),
        paint,
      );

      // Update position
      final speedMultiplier = 1.0 + (intensity * 0.5);
      drop.y += drop.speed * scale * speedMultiplier;
      drop.x += windSpeed * 5.0 * scale; // Lateral movement

      // Reset if off screen or hits bottom
      // Allow for wind blowing it off the side
      // Splashes should always happen at the bottom (size.height)
      final hitY = size.height;

      if (drop.y > hitY ||
          (windSpeed > 0 && drop.x > size.width) ||
          (windSpeed < 0 && drop.x < 0)) {
        // Splash chance when hitting bottom
        // Increased chance at higher intensities
        if (drop.y > hitY && random.nextDouble() < 0.5 * intensity * drop.z) {
          _createSplash(drop.x, hitY);
        }
        _resetDrop(drop, size);
      }
    }

    // Manage splashes
    for (var i = splashes.length - 1; i >= 0; i--) {
      final splash = splashes[i];

      // More visible splashes
      paint.color = color.withValues(alpha: color.a * splash.life * 0.8);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = 2.0; // Thicker splash

      // Draw splash (simple oval/circle expanding)
      // Flattened oval to look like it's on the ground
      // Draw at splash.y which is now size.height
      // We offset y slightly up so the oval isn't cut off by the bottom edge
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(splash.x, splash.y - splash.radius * 0.25),
          width: splash.radius * 2,
          height: splash.radius * 0.5,
        ),
        paint,
      );

      // Update splash
      splash.radius += (splash.maxRadius - splash.radius) * 0.1;
      splash.life -= splash.decay;

      if (splash.life <= 0) {
        splashes.removeAt(i);
      }
    }
  }

  RainDrop _createDrop(Size size) {
    // Spawn drops above the screen or to the side if wind is strong
    // For simplicity, spawn above with a wider range to account for wind
    final xRange = size.width + (windSpeed.abs() * size.height);
    final xStart =
        -(windSpeed.abs() * size.height * 0.5); // Shift start based on wind

    return RainDrop(
      x: xStart + random.nextDouble() * xRange,
      y: random.nextDouble() * size.height, // Initial random placement
      z: random.nextDouble(),
      speed: 15 + random.nextDouble() * 10,
      length: 15 + random.nextDouble() * 15,
      thickness: 1 + random.nextDouble(),
    );
  }

  void _resetDrop(RainDrop drop, Size size) {
    // If wind > 0, drops move Right. Spawn range: [-windOffset, width]
    // If wind < 0, drops move Left. Spawn range: [0, width + windOffset]

    double spawnX;
    if (windSpeed > 0) {
      spawnX =
          -(windSpeed * size.height) +
          random.nextDouble() * (size.width + windSpeed * size.height);
    } else {
      spawnX =
          random.nextDouble() * (size.width + windSpeed.abs() * size.height);
    }

    drop.x = spawnX;
    drop.y = -drop.length * 2; // Start above
    drop.z = random.nextDouble();
    drop.speed = 15 + random.nextDouble() * 10;
    drop.length = 15 + random.nextDouble() * 15;
    drop.thickness = 1 + random.nextDouble();
  }

  void _createSplash(double x, double y) {
    splashes.add(
      Splash(
        x: x,
        y: y,
        radius: 1.0,
        maxRadius: 5.0 + random.nextDouble() * 10.0,
        life: 1.0,
        decay: 0.05 + random.nextDouble() * 0.05,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant RainPainter oldDelegate) {
    return true;
  }
}
