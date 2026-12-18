import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/sovereign_theme.dart';
import '../shell/sovereign_shell.dart';

/// 4-Act skippable movie-opening intro with GLSL shader fog sweep,
/// metallic ShaderMask title gleam, rising embers, and automatic fallback.
class CinematicIntroScreen extends StatefulWidget {
  const CinematicIntroScreen({super.key});

  @override
  State<CinematicIntroScreen> createState() => _CinematicIntroScreenState();
}

class _CinematicIntroScreenState extends State<CinematicIntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ui.FragmentProgram? _fogProgram;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _enterRealm();
        }
      });
    _loadShaderAndPlay();
  }

  Future<void> _loadShaderAndPlay() async {
    try {
      final program =
          await ui.FragmentProgram.fromAsset('shaders/ash_fog.frag');
      if (mounted) {
        setState(() => _fogProgram = program);
      }
    } catch (_) {
      // Automatic fallback tier: gradient fog if shader unsupported on GPU.
    }
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enterRealm();
      return;
    }
    await _controller.forward();
  }

  void _enterRealm() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const SovereignShell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final scale = Tween<double>(begin: 1.06, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.58, curve: Curves.easeOut),
    );
    final subtitleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.78, curve: Curves.easeOut),
    );

    return GestureDetector(
      onTap: _enterRealm,
      child: Scaffold(
        backgroundColor: SovereignColors.obsidian,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Act 1: GLSL Shader Volumetric Fog (with pure gradient fallback)
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: _AshFogPainter(
                    program: _fogProgram,
                    progress: _controller.value,
                  ),
                );
              },
            ),
            // Act 2: Subtle rising ember particles (repaint isolated)
            CustomPaint(painter: _EmberParticlesPainter(progress: _controller)),
            // Act 3: Crown emblem + metallic gleam title
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: FadeTransition(
                  opacity: titleFade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 112,
                          height: 112,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.shield_rounded,
                            size: 88,
                            color: SovereignColors.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          final slide = (_controller.value * 2.2) - 0.5;
                          return ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment(slide - 0.6, 0),
                              end: Alignment(slide + 0.6, 0),
                              colors: const [
                                SovereignColors.gold,
                                SovereignColors.goldLight,
                                Colors.white,
                                SovereignColors.gold,
                              ],
                              stops: const [0.0, 0.35, 0.5, 1.0],
                            ).createShader(bounds),
                            child: child,
                          );
                        },
                        child: const Text(
                          'SOVEREIGN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FadeTransition(
                        opacity: subtitleFade,
                        child: Text(
                          'ASH & CROWN',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 5,
                            color:
                                SovereignColors.goldLight.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Tap-to-skip cue
            Positioned(
              bottom: 36,
              left: 0,
              right: 0,
              child: Text(
                'TAP ANYWHERE TO ENTER',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2.2,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AshFogPainter extends CustomPainter {
  _AshFogPainter({required this.program, required this.progress});

  final ui.FragmentProgram? program;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final prog = program;
    if (prog != null) {
      final shader = prog.fragmentShader()
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, progress * 3.0)
        ..setFloat(3, progress);
      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    } else {
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: 0.9,
            colors: [
              SovereignColors.gold.withValues(alpha: 0.16),
              SovereignColors.slateSurface,
              SovereignColors.obsidian,
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AshFogPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.program != program;
}

class _EmberParticlesPainter extends CustomPainter {
  _EmberParticlesPainter({required Animation<double> progress})
      : _progress = progress,
        super(repaint: progress);

  final Animation<double> _progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = _progress.value;
    final rng = Random(42);
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 22; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final speed = 60 + rng.nextDouble() * 140;
      final y = (baseY - t * speed) % size.height;
      final alpha =
          (0.18 + rng.nextDouble() * 0.45) * sin(t * pi).clamp(0.0, 1.0);
      paint.color = SovereignColors.goldLight.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(baseX, y < 0 ? y + size.height : y),
        1.4 + rng.nextDouble() * 2.0,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmberParticlesPainter oldDelegate) => false;
}
