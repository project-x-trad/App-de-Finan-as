import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:forecast_app/screens/timeline_screen.dart';
import 'package:forecast_app/screens/community_screen.dart';
import 'package:forecast_app/screens/admin_screen.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/voice_assistant.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/config_service.dart';
import 'package:forecast_app/widgets/assistant_bubble.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:forecast_app/data/api_constants.dart';
import 'package:forecast_app/widgets/ai_chat_sheet.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  
  // Voice Assistant
  VoiceAssistant? _voiceAssistant;
  bool _showAssistant = false;
  bool _isListening = false;
  String _assistantMessage = '';
  String _transcript = '';

  final List<Widget> _screens = const [
    TimelineScreen(),
    CommunityScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initVoiceAssistant();
    _verifyAndFixUserProfile();
  }

  // V23: Force Sync Logic (Supabase Version)
  Future<void> _verifyAndFixUserProfile() async {
    // The AuthService now handles profile creation automatically
    // via _loadUserProfile() and _createProfile() in Supabase.
    // This is a no-op for legacy compatibility.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (!auth.isAuthenticated || auth.userId == null) return;
      // Profile sync is now handled by AuthService automatically
      debugPrint('✅ User profile verified via Supabase');
    });
  }

  void _initVoiceAssistant() {
    _voiceAssistant = VoiceAssistant(
      onTranscript: (text) {
        setState(() => _transcript = text);
      },
      onResult: (text) {
        final balance = Provider.of<TransactionService>(context, listen: false).currentBalance;
        final response = VoiceAssistant.generateResponse(text, balance);
        setState(() {
          _isListening = false;
          _assistantMessage = response;
        });
      },
      onListeningChanged: (listening) {
        setState(() {
          _isListening = listening;
          if (listening) {
            _assistantMessage = 'Diga algo como: "Quero comprar um tênis de 100 reais"';
            _transcript = '';
          }
        });
      },
      onError: (error) {
        setState(() {
          _isListening = false;
          _assistantMessage = error;
        });
      },
    );
  }

  void _toggleAssistant() {
    if (!_showAssistant) {
      setState(() {
        _showAssistant = true;
        _assistantMessage = 'Toque no microfone e pergunte sobre uma compra!';
      });
    } else {
      if (_isListening) {
        _voiceAssistant?.stopListening();
      } else {
        _voiceAssistant?.startListening();
      }
    }
  }

  void _closeAssistant() {
    _voiceAssistant?.stopListening();
    setState(() {
      _showAssistant = false;
      _isListening = false;
      _assistantMessage = '';
      _transcript = '';
    });
  }

  @override
  void dispose() {
    _voiceAssistant?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // V13: Global Alert Banner
          Consumer<ConfigService>(
            builder: (context, configService, _) {
              if (!configService.hasGlobalAlert) return const SizedBox.shrink();
              return Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade700, Colors.orange],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Text('⚠️', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          configService.globalAlert,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn().slideY(begin: -0.5),
              );
            },
          ),
          
          // Main content
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          
          // V35: AI Chat Sheet uses ModalBottomSheet now. Overlay Removed.
          
          // Floating Dock (Pill Shape)
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: _buildFloatingDock(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingDock() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: AdaptiveColors.surfaceGlass(context),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AdaptiveColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: AdaptiveColors.primary(context).withOpacity(0.1),
                blurRadius: 20,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Home Button
              _buildDockItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: _currentIndex == 0,
                onTap: () => setState(() => _currentIndex = 0),
              ),
              
              const SizedBox(width: 8),
              
              // Central AI Button (Alive)
              GestureDetector(
                onTap: () {
                  HapticFeedback.heavyImpact(); // Reação Tátil
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => const AiChatSheet(),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFF00BFA5)], // Gemini Style
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF6C63FF).withOpacity(0.4),
                        blurRadius: 15, // Mais brilho
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome, // Sparkles
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ).animate(onPlay: (c) => c.repeat(reverse: true)) // Loop Eterno
               .scaleXY(
                 begin: 1.0, 
                 end: 1.15, // Breath 1.0 -> 1.15
                 duration: 2000.ms, 
                 curve: Curves.easeInOut,
               ),
              
              const SizedBox(width: 8),
              
              // Community Button
              _buildDockItem(
                icon: Icons.people_rounded,
                label: 'Social',
                isSelected: _currentIndex == 1,
                onTap: () => setState(() => _currentIndex = 1),
              ),
              
              // V8: Admin Crown (Visível apenas para o Rei)
              Consumer<AuthService>(
                builder: (context, auth, _) {
                  if (!auth.isAdmin) return const SizedBox.shrink();
                  return Row(
                    children: [
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const AdminScreen()),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.amber, Colors.orange],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withOpacity(0.4),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: const Text('👑', style: TextStyle(fontSize: 18)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.5);
  }

  Widget _buildDockItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AdaptiveColors.primary(context).withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AdaptiveColors.primary(context) : AdaptiveColors.textMuted(context),
              size: 22,
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.inter(
                  color: AdaptiveColors.primary(context),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
