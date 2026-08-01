import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/main.dart';

/// Cinematic Onboarding - V6 Soul Update
/// Splash animada com logo, partículas neon e redirecionamento
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _particleController;
  final List<Particle> _particles = [];
  bool _particlesInitialized = false;

  @override
  void initState() {
    super.initState();
    
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    
    _startRedirectTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_particlesInitialized) {
      _initParticles();
      _particlesInitialized = true;
    }
  }
  
  void _initParticles() {
    // Criar 30 partículas neon
    final random = Random();
    for (int i = 0; i < 30; i++) {
      _particles.add(Particle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: random.nextDouble() * 4 + 2,
        speed: random.nextDouble() * 0.3 + 0.1,
        color: random.nextBool() 
          ? AdaptiveColors.primary(context) 
          : AdaptiveColors.secondary(context),
      ));
    }
  }
  
  void _startRedirectTimer() {
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const AuthWrapper(),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
    });
  }
  
  @override
  void dispose() {
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Partículas Neon Flutuantes
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, child) {
              return CustomPaint(
                size: MediaQuery.of(context).size,
                painter: ParticlePainter(
                  particles: _particles,
                  animationValue: _particleController.value,
                ),
              );
            },
          ),
          
          // Conteúdo Central
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo com Glow Effect
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AdaptiveColors.primary(context).withOpacity(0.3),
                        AdaptiveColors.primary(context).withOpacity(0.0),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AdaptiveColors.primary(context).withOpacity(0.4),
                        blurRadius: 60,
                        spreadRadius: 20,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 80,
                    color: AdaptiveColors.primary(context),
                  ),
                )
                .animate()
                .scale(
                  duration: 1200.ms,
                  curve: Curves.elasticOut,
                  begin: const Offset(0, 0),
                  end: const Offset(1, 1),
                )
                .fadeIn(duration: 600.ms),
                
                const SizedBox(height: 48),
                
                // Título
                Text(
                  'FORECAST',
                  style: GoogleFonts.inter(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 12,
                    color: AdaptiveColors.textPrimary(context),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 400.ms)
                .slideY(begin: 0.3, end: 0),
                
                const SizedBox(height: 16),
                
                // Subtítulo
                Text(
                  'FINANCE OS',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 8,
                    color: AdaptiveColors.primary(context),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 600.ms),
                
                const SizedBox(height: 64),
                
                // Frase Impactante
                Text(
                  'Domine o seu fluxo',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2,
                    color: AdaptiveColors.textMuted(context),
                  ),
                )
                .animate()
                .fadeIn(duration: 1000.ms, delay: 1500.ms),
                
                const SizedBox(height: 80),
                
                // Loading Indicator
                SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AdaptiveColors.primary(context).withOpacity(0.5),
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 400.ms, delay: 2000.ms),
              ],
            ),
          ),
          
          // Versão
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'v6.0 SOUL',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 4,
                  color: AdaptiveColors.textMuted(context).withOpacity(0.5),
                ),
              )
              .animate()
              .fadeIn(duration: 600.ms, delay: 2500.ms),
            ),
          ),
        ],
      ),
    );
  }
}

/// Partícula para efeito neon
class Particle {
  double x;
  double y;
  final double size;
  final double speed;
  final Color color;
  
  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.color,
  });
}

/// CustomPainter para partículas flutuantes
class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double animationValue;
  
  ParticlePainter({required this.particles, required this.animationValue});
  
  @override
  void paint(Canvas canvas, Size size) {
    for (var particle in particles) {
      // Movimento vertical suave
      final y = (particle.y + animationValue * particle.speed) % 1.0;
      
      final paint = Paint()
        ..color = particle.color.withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      
      canvas.drawCircle(
        Offset(particle.x * size.width, y * size.height),
        particle.size,
        paint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) => true;
}
