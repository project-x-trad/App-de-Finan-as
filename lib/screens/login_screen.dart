import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'dart:ui';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isLogin = true;
  bool _hasError = false; 
  bool _triggerShake = false; 
  late AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _gradientController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _shake();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthService>(context, listen: false);
    
    try {
      if (_isLogin) {
        await auth.login(email, password);
      } else {
        await auth.register(email, password);
      }
    } catch (e) {
      if (mounted) {
        _shake();
        final msg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _shake() {
    HapticFeedback.mediumImpact();
    
    setState(() {
      _hasError = true;
      _triggerShake = true;
    });
    
    _passwordController.clear();
    
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _hasError = false;
          _triggerShake = false;
        });
      }
    });
  }

  void _clearError() {
    if (_hasError) {
      setState(() => _hasError = false);
    }
  }
  
  void _showResetPasswordDialog() {
    final emailCtrl = TextEditingController(text: _emailController.text);
    final theme = Theme.of(context);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.dialogTheme.backgroundColor ?? theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Redefinir Senha', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: theme.textTheme.bodyLarge?.color)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Digite seu email para receber o link.', style: GoogleFonts.inter(fontWeight: FontWeight.w300, color: theme.textTheme.bodyMedium?.color)),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await Provider.of<AuthService>(context, listen: false).resetPassword(emailCtrl.text);
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.primaryColor;
    final backgroundColor = theme.scaffoldBackgroundColor;
    final surfaceColor = theme.cardTheme.color ?? Colors.white.withOpacity(0.1);
    final textPrimary = theme.textTheme.bodyLarge?.color ?? Colors.white;
    final textMuted = theme.hintColor;

    return Scaffold(
      body: Stack(
        children: [
          // Animated Gradient Background
          AnimatedBuilder(
            animation: _gradientController,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      backgroundColor,
                      Color.lerp(backgroundColor, primaryColor, _gradientController.value * 0.15)!,
                      backgroundColor,
                    ],
                    stops: [0.0, 0.5 + (_gradientController.value * 0.2), 1.0],
                  ),
                ),
              );
            },
          ),
          
          // Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            primaryColor.withOpacity(0.3),
                            primaryColor.withOpacity(0.1),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(color: primaryColor.withOpacity(0.3)),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 48,
                        color: primaryColor,
                      ),
                    ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                    
                    const SizedBox(height: 24),
                    
                    // Title
                    Text(
                      'FORECAST',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 8,
                        color: textPrimary,
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                    
                    const SizedBox(height: 8),
                    
                    Text(
                      'FINANCE OS',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 6,
                        color: primaryColor,
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                    
                    const SizedBox(height: 64),
                    
                    // Login Fields Container
                    Animate(
                      key: ValueKey('shake_$_triggerShake'),
                      autoPlay: _triggerShake,
                      effects: _triggerShake 
                        ? [ShakeEffect(hz: 8, duration: 500.ms, curve: Curves.easeInOutCubic)]
                        : [],
                      child: Column(
                        children: [
                          // Email Field
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _hasError ? theme.colorScheme.error : theme.dividerColor,
                                    width: _hasError ? 1.5 : 1,
                                  ),
                                ),
                                child: TextField(
                                  controller: _emailController,
                                  onChanged: (_) => _clearError(),
                                  style: GoogleFonts.inter(color: textPrimary),
                                  decoration: InputDecoration(
                                    hintText: 'Email',
                                    hintStyle: TextStyle(color: textMuted),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                                    prefixIcon: Padding(
                                      padding: const EdgeInsets.only(left: 20, right: 12),
                                      child: Icon(
                                        Icons.email_outlined,
                                        color: _hasError ? theme.colorScheme.error : textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Password Field
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _hasError ? theme.colorScheme.error : theme.dividerColor,
                                    width: _hasError ? 1.5 : 1,
                                  ),
                                ),
                                child: TextField(
                                  controller: _passwordController,
                                  obscureText: true,
                                  onChanged: (_) => _clearError(),
                                  style: GoogleFonts.inter(color: textPrimary),
                                  decoration: InputDecoration(
                                    hintText: 'Senha',
                                    hintStyle: TextStyle(color: textMuted),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                                    prefixIcon: Padding(
                                      padding: const EdgeInsets.only(left: 20, right: 12),
                                      child: Icon(
                                        Icons.lock_outline,
                                        color: _hasError ? theme.colorScheme.error : textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                    
                    // Forgot Password
                    if (_isLogin)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showResetPasswordDialog,
                          child: Text(
                            'Esqueci a senha',
                            style: GoogleFonts.inter(
                              color: textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: 32),
                    
                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: _isLoading
                          ? Center(child: CircularProgressIndicator(color: primaryColor))
                          : ElevatedButton(
                              onPressed: _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: Text(
                                _isLogin ? 'ENTRAR' : 'CRIAR CONTA',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                    ).animate().fadeIn(duration: 400.ms, delay: 600.ms).slideY(begin: 0.2),
                    
                    const SizedBox(height: 32),
                    
                    // Toggle Login/Register
                    GestureDetector(
                      onTap: () => setState(() => _isLogin = !_isLogin),
                      child: RichText(
                        text: TextSpan(
                          text: _isLogin ? 'Não tem conta? ' : 'Já tem conta? ',
                          style: GoogleFonts.inter(color: textMuted, fontSize: 14),
                          children: [
                            TextSpan(
                              text: _isLogin ? 'Criar agora' : 'Fazer login',
                              style: GoogleFonts.inter(
                                color: primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // V7: Ghost Mode
                    TextButton.icon(
                      onPressed: () async {
                        final auth = Provider.of<AuthService>(context, listen: false);
                        await auth.loginAsGuest();
                      },
                      icon: Icon(
                        Icons.person_outline_rounded,
                        color: textMuted,
                        size: 18,
                      ),
                      label: Text(
                        'Entrar como Visitante',
                        style: GoogleFonts.inter(
                          color: textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ).animate().fadeIn(delay: 700.ms),
                    
                    const SizedBox(height: 48),
                    
                    // Version
                    Text(
                      'v7.0 BUSINESS',
                      style: GoogleFonts.inter(
                        color: textMuted,
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
