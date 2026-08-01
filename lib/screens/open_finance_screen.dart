import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';

/// Open Finance Screen - V10 Hub Bancário
/// UI para conectar instituições financeiras
class OpenFinanceScreen extends StatefulWidget {
  const OpenFinanceScreen({super.key});

  @override
  State<OpenFinanceScreen> createState() => _OpenFinanceScreenState();
}

class _OpenFinanceScreenState extends State<OpenFinanceScreen> {
  String? _linkedBank;
  bool _isConnecting = false;
  
  final List<Map<String, dynamic>> _banks = [
    {'name': 'Nubank', 'color': const Color(0xFF8A05BE), 'icon': '💜'},
    {'name': 'Itaú', 'color': const Color(0xFFFF6600), 'icon': '🟠'},
    {'name': 'Bradesco', 'color': const Color(0xFFCC0000), 'icon': '🔴'},
    {'name': 'Inter', 'color': const Color(0xFFFF7A00), 'icon': '🧡'},
    {'name': 'XP', 'color': const Color(0xFF000000), 'icon': '⬛'},
    {'name': 'Binance', 'color': const Color(0xFFF3BA2F), 'icon': '🟡'},
    {'name': 'C6 Bank', 'color': const Color(0xFF1A1A1A), 'icon': '⚫'},
    {'name': 'BTG Pactual', 'color': const Color(0xFF001E50), 'icon': '🔵'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AdaptiveColors.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'OPEN FINANCE',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 4,
            color: AdaptiveColors.textPrimary(context),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AdaptiveColors.primary(context).withOpacity(0.15),
                    AdaptiveColors.secondary(context).withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.account_balance_rounded,
                    size: 48,
                    color: AdaptiveColors.primary(context),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Conecte sua Instituição',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AdaptiveColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sincronize automaticamente suas transações bancárias',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AdaptiveColors.textMuted(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),
            
            const SizedBox(height: 32),
            
            // Status de conexão
            if (_linkedBank != null)
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdaptiveColors.secondary(context).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AdaptiveColors.secondary(context).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AdaptiveColors.secondary(context)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Conta Conectada',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AdaptiveColors.secondary(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _linkedBank!,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AdaptiveColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _linkedBank = null),
                      child: Text(
                        'Desconectar',
                        style: GoogleFonts.inter(
                          color: AdaptiveColors.error(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),
            
            // Grid de Bancos
            Text(
              'INSTITUIÇÕES DISPONÍVEIS',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
                color: AdaptiveColors.textMuted(context),
              ),
            ),
            const SizedBox(height: 16),
            
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _banks.length,
              itemBuilder: (context, index) {
                final bank = _banks[index];
                final isLinked = _linkedBank == bank['name'];
                
                return GestureDetector(
                  onTap: isLinked ? null : () => _connectBank(bank['name']),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isLinked 
                        ? (bank['color'] as Color).withOpacity(0.2)
                        : AdaptiveColors.surfaceGlass(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isLinked 
                          ? (bank['color'] as Color)
                          : AdaptiveColors.border(context),
                        width: isLinked ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(bank['icon'], style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 8),
                        Text(
                          bank['name'],
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AdaptiveColors.textPrimary(context),
                          ),
                        ),
                        if (isLinked) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.check_circle, color: bank['color'], size: 18),
                        ],
                      ],
                    ),
                  ),
                ).animate(delay: (100 * index).ms).fadeIn().scale(begin: const Offset(0.9, 0.9));
              },
            ),
            
            const SizedBox(height: 32),
            
            // Segurança
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_rounded, size: 14, color: AdaptiveColors.textMuted(context)),
                const SizedBox(width: 6),
                Text(
                  'Conexão segura via Open Finance',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AdaptiveColors.textMuted(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _connectBank(String bankName) async {
    setState(() => _isConnecting = true);
    
    // Mostrar dialog de conexão
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ConnectingDialog(
        bankName: bankName,
        onComplete: () {
          Navigator.pop(context);
          HapticFeedback.heavyImpact();
          setState(() {
            _linkedBank = bankName;
            _isConnecting = false;
          });
        },
      ),
    );
  }
}

/// Dialog de Conexão
class _ConnectingDialog extends StatefulWidget {
  final String bankName;
  final VoidCallback onComplete;
  
  const _ConnectingDialog({required this.bankName, required this.onComplete});

  @override
  State<_ConnectingDialog> createState() => _ConnectingDialogState();
}

class _ConnectingDialogState extends State<_ConnectingDialog> {
  int _step = 0;
  
  final _steps = [
    'Conectando ao servidor seguro...',
    'Verificando credenciais...',
    'Sincronizando dados...',
    'Conta Vinculada com Sucesso!',
  ];
  
  @override
  void initState() {
    super.initState();
    _runSteps();
  }
  
  Future<void> _runSteps() async {
    for (int i = 0; i < _steps.length - 1; i++) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) setState(() => _step = i + 1);
    }
    await Future.delayed(const Duration(milliseconds: 1000));
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _step == _steps.length - 1;
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AdaptiveColors.surface(context),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isComplete)
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AdaptiveColors.primary(context),
                ),
              )
            else
              Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: AdaptiveColors.secondary(context),
              ).animate().scale(curve: Curves.elasticOut),
            
            const SizedBox(height: 24),
            
            Text(
              widget.bankName,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AdaptiveColors.textPrimary(context),
              ),
            ),
            
            const SizedBox(height: 8),
            
            Text(
              _steps[_step],
              style: GoogleFonts.inter(
                fontSize: 13,
                color: isComplete ? AdaptiveColors.secondary(context) : AdaptiveColors.textMuted(context),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
