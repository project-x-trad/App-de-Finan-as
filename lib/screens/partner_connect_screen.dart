import 'package:flutter/material.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:universal_html/html.dart' as html;

class PartnerConnectScreen extends StatefulWidget {
  const PartnerConnectScreen({super.key});

  @override
  State<PartnerConnectScreen> createState() => _PartnerConnectScreenState();
}

class _PartnerConnectScreenState extends State<PartnerConnectScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;

  void _connect() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() => _isLoading = true);
    
    // Simulate connection lag
    await Future.delayed(const Duration(seconds: 1));
    
    try {
      if (mounted) {
        final auth = Provider.of<AuthService>(context, listen: false);
        
        // V75: Await true persistence
        final success = await auth.connectPartner(code);
        
        if (mounted) {
          setState(() => _isLoading = false);
          
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(
                 content: Text("Conectado! Reiniciando em 3s para sincronizar... 💑", style: GoogleFonts.inter()),
                 backgroundColor: Colors.green,
                 duration: const Duration(seconds: 3),
               ),
            );
            
            // V75: Safe Delay to allow Firestore propagation
            await Future.delayed(const Duration(seconds: 3));
            
            // Force reload to sync new family state
            html.window.location.reload();
          } else {
             ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(
                 content: Text("Código inválido ou erro de conexão.", style: GoogleFonts.inter()),
                 backgroundColor: Colors.redAccent,
               )
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text("Erro Crítico: $e", style: GoogleFonts.inter()), backgroundColor: Colors.red)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text("Conexão de Casal", style: GoogleFonts.inter()), elevation: 0, backgroundColor: Colors.transparent),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.favorite_rounded, color: Colors.pinkAccent, size: 64),
            const SizedBox(height: 16),
            Text(
              "Juntos é melhor!",
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Conecte-se com seu parceiro(a) para ver gastos conjuntos e metas compartilhadas.",
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 48),

            // Generate Code Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                   Text("Seu Código de Convite", style: GoogleFonts.inter(color: Colors.grey)),
                   const SizedBox(height: 8),
                   SelectableText(
                     auth.partnerCode ?? auth.generatePartnerCode(),
                     style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2, color: theme.primaryColor),
                   ),
                   const SizedBox(height: 8),
                   Text("Compartilhe este código", style: GoogleFonts.inter(fontSize: 10, color: Colors.white30)),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),

            // Enter Code Section
            Text("Ou insira o código dele(a):", style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
             const SizedBox(height: 12),
            TextField(
              controller: _codeController,
              decoration: InputDecoration(
                hintText: "EX: AMOR-123",
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              style: GoogleFonts.inter(fontSize: 18, letterSpacing: 1),
              textCapitalization: TextCapitalization.characters,
            ),
             const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _connect,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text("Conectar Agora", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
