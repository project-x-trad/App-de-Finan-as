import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/biometric_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:provider/provider.dart';

/// Lock Screen - V9 Security Hardening
/// Tela de bloqueio com biometria
class LockScreen extends StatefulWidget {
  final Widget child;
  
  const LockScreen({super.key, required this.child});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with WidgetsBindingObserver {
  bool _showBlur = false;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialAuth();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  void _checkInitialAuth() async {
    final bioService = Provider.of<BiometricService>(context, listen: false);
    if (bioService.isAppLocked && bioService.isBiometricAvailable) {
      await bioService.authenticate();
    }
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bioService = Provider.of<BiometricService>(context, listen: false);
    
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        // V9: Privacy Blur - Esconder saldo na multitarefa
        setState(() => _showBlur = true);
        bioService.lockApp();
        break;
        
      case AppLifecycleState.resumed:
        // V9: Remover blur e solicitar biometria
        _handleResume(bioService);
        break;
        
      default:
        break;
    }
  }
  
  Future<void> _handleResume(BiometricService bioService) async {
    // FIX CRITICAL: Web bypass imediato
    if (kIsWeb) {
      bioService.unlockApp();
      setState(() => _showBlur = false);
      return;
    }
    
    if (bioService.isBiometricAvailable && bioService.isAppLocked) {
      final success = await bioService.authenticate();
      if (success) {
        setState(() => _showBlur = false);
      }
    } else {
      setState(() => _showBlur = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BiometricService>(
      builder: (context, bioService, _) {
        return Stack(
          children: [
            // Conteúdo do App
            widget.child,
            
            // V9: Privacy Blur Overlay
            // FIX: No Web, não mostrar lock screen
            if (!kIsWeb && (_showBlur || bioService.isAppLocked))
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => _handleResume(bioService),
                  child: Container(
                    color: Colors.black.withOpacity(0.95),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Ícone de Lock
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AdaptiveColors.primary(context).withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.lock_rounded,
                                size: 48,
                                color: AdaptiveColors.primary(context),
                              ),
                            ).animate().scale(duration: 400.ms, curve: Curves.elasticOut),
                            
                            const SizedBox(height: 24),
                            
                            Text(
                              'Forecast Locked',
                              style: GoogleFonts.inter(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ).animate().fadeIn(delay: 200.ms),
                            
                            const SizedBox(height: 8),
                            
                            Text(
                              kIsWeb ? 'Clique para entrar (Web Mode)' : 'Toque para desbloquear',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withOpacity(0.6),
                              ),
                            ).animate().fadeIn(delay: 300.ms),
                            
                            const SizedBox(height: 40),
                            
                            // Botão de Desbloquear
                            if (bioService.isBiometricAvailable)
                              ElevatedButton.icon(
                                onPressed: () => _handleResume(bioService),
                                icon: const Icon(Icons.fingerprint_rounded, color: Colors.white),
                                label: Text(
                                  'DESBLOQUEAR',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AdaptiveColors.primary(context),
                                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Privacy Blur Widget - Overlay simples para usar em áreas específicas
class PrivacyBlur extends StatelessWidget {
  final Widget child;
  final bool enabled;
  
  const PrivacyBlur({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(color: Colors.transparent),
            ),
          ),
        ),
      ],
    );
  }
}
