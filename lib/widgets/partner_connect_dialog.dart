import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:provider/provider.dart';

/// Partner Connect Dialog - V7 Duo Flow
/// Dialog para conectar parceiro via código
class PartnerConnectDialog extends StatefulWidget {
  const PartnerConnectDialog({super.key});

  @override
  State<PartnerConnectDialog> createState() => _PartnerConnectDialogState();
}

class _PartnerConnectDialogState extends State<PartnerConnectDialog> {
  final _codeController = TextEditingController();
  bool _showCodeInput = false;
  String? _myCode;
  
  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AdaptiveColors.surface(context),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AdaptiveColors.border(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ícone
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AdaptiveColors.secondary(context).withOpacity(0.2),
                    AdaptiveColors.primary(context).withOpacity(0.2),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_rounded,
                size: 48,
                color: AdaptiveColors.secondary(context),
              ),
            ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
            
            const SizedBox(height: 24),
            
            Text(
              'Conectar Parceiro',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AdaptiveColors.textPrimary(context),
              ),
            ),
            
            const SizedBox(height: 8),
            
            Text(
              'Compartilhe o código ou insira o código do seu parceiro',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AdaptiveColors.textMuted(context),
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 32),
            
            if (!_showCodeInput) ...[
              // Opção 1: Gerar meu código
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final code = auth.generatePartnerCode();
                    setState(() => _myCode = code);
                    
                    // Copiar para clipboard
                    Clipboard.setData(ClipboardData(text: code));
                    HapticFeedback.lightImpact();
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Código copiado!', style: GoogleFonts.inter(color: Colors.white)),
                        backgroundColor: AdaptiveColors.secondary(context),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.share_rounded, color: Colors.white),
                  label: Text(
                    _myCode ?? 'GERAR MEU CÓDIGO',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      letterSpacing: _myCode != null ? 4 : 2,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdaptiveColors.secondary(context),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Opção 2: Inserir código
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _showCodeInput = true),
                  icon: Icon(Icons.input_rounded, color: AdaptiveColors.primary(context)),
                  label: Text(
                    'TENHO UM CÓDIGO',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                      color: AdaptiveColors.primary(context),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AdaptiveColors.primary(context)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ] else ...[
              // Input de código
              TextField(
                controller: _codeController,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: AdaptiveColors.textPrimary(context),
                ),
                decoration: InputDecoration(
                  hintText: 'AMOR-123',
                  hintStyle: GoogleFonts.inter(
                    color: AdaptiveColors.textMuted(context).withOpacity(0.5),
                    fontSize: 24,
                    letterSpacing: 4,
                  ),
                  filled: true,
                  fillColor: AdaptiveColors.surfaceGlass(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AdaptiveColors.secondary(context), width: 2),
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => setState(() => _showCodeInput = false),
                      child: Text(
                        'Voltar',
                        style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final code = _codeController.text.trim();
                        if (code.isNotEmpty) {
                          final success = await auth.connectPartner(code);
                          if (success && context.mounted) {
                            HapticFeedback.heavyImpact();
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Conectado com sucesso! 💕', style: GoogleFonts.inter(color: Colors.white)),
                                backgroundColor: AdaptiveColors.secondary(context),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdaptiveColors.secondary(context),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'CONECTAR',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            
            const SizedBox(height: 16),
            
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancelar',
                style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
