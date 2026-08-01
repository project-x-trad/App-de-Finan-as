import 'package:flutter/material.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/security_service.dart';
import 'package:forecast_app/services/export_service.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/screens/notification_setup_screen.dart';
import 'package:forecast_app/screens/open_finance_screen.dart';
import 'package:forecast_app/screens/partner_connect_screen.dart'; // V67
import 'package:provider/provider.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Consuming ThemeProvider to listen to changes and update fields
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // A. HERO PROFILE SECTION
          Center(
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4), // Border width
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [themeProvider.primaryColor, themeProvider.primaryColor.withOpacity(0.5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    child: Text(
                      themeProvider.userName.isNotEmpty ? themeProvider.userName.substring(0, 1).toUpperCase() : 'U',
                      style: GoogleFonts.outfit(
                        fontSize: 40, 
                        fontWeight: FontWeight.bold, 
                        color: themeProvider.primaryColor
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: themeProvider.primaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 3),
                    ),
                    child: const Icon(Icons.edit, size: 16, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // B. PERSISTENT FIELDS (Auto-Save)
          _buildPersistenceHeader(context, 'SEU PERFIL'),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: themeProvider.userName,
            decoration: const InputDecoration(
              labelText: 'Nome de Exibição',
              prefixIcon: Icon(Icons.person),
            ),
            onChanged: (val) => themeProvider.updateProfile(name: val),
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: themeProvider.monthlyGoal.toStringAsFixed(0),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Meta de Gastos Mensal (R\$)',
              prefixIcon: Icon(Icons.flag),
            ),
            onChanged: (val) {
              final double? goal = double.tryParse(val.replaceAll(',', '.'));
              if (goal != null) themeProvider.updateProfile(goal: goal);
            },
          ),
          const SizedBox(height: 32),

          // C. CUSTOMIZATION ENGINE
          _buildPersistenceHeader(context, 'APARÊNCIA'),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _showCustomizer(context, themeProvider),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [themeProvider.primaryColor.withOpacity(0.8), themeProvider.primaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: themeProvider.primaryColor.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.palette_rounded, color: Colors.white, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Personalizar Estilo',
                          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          'Mude cores e brilho',
                          style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // V67: COUPLE SUITE
          _buildPersistenceHeader(context, 'VIDA A DOIS'),
          ListTile(
            leading: const Icon(Icons.favorite_rounded, color: Colors.pinkAccent),
            title: const Text('Conectar Parceiro(a)'),
            subtitle: const Text('Compartilhe gastos e metas'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const PartnerConnectScreen()));
            },
          ),
          const SizedBox(height: 32),

          // V66: SECURITY SUITE
          _buildPersistenceHeader(context, 'SEGURANÇA'),
          Consumer<SecurityService>(
            builder: (context, security, _) {
              return Column(
                children: [
                  // Web-Friendly "App PIN" or "Biometrics Simulation"
                  SwitchListTile(
                    title: const Text('PIN de Acesso'),
                    subtitle: const Text('Exigir senha ao abrir'),
                    secondary: Icon(Icons.lock_rounded, color: Theme.of(context).primaryColor),
                    value: security.isBiometricsEnabled, // Reusing field for PIN logic simplification
                    activeColor: themeProvider.primaryColor,
                    onChanged: (val) {
                       security.toggleBiometrics(val);
                       // In a real app we would show a Dialog to Set PIN here
                       if (val) {
                         ScaffoldMessenger.of(context).showSnackBar(
                           const SnackBar(content: Text('PIN Padrão ativado: 1234 (Simulação Web)'))
                         );
                       }
                    },
                  ),
                  // Shake removed on Web entirely or kept as disabled visual
                  if (!kIsWeb)
                    SwitchListTile(
                      title: const Text('Shake-to-Hide'),
                      subtitle: const Text('Agite para ocultar valores'),
                      secondary: Icon(Icons.vibration, color: Theme.of(context).primaryColor),
                      value: security.isShakeEnabled,
                      activeColor: themeProvider.primaryColor,
                      onChanged: (val) => security.toggleShake(val),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),

          // V66: DATA TOOLS
          _buildPersistenceHeader(context, 'DADOS'),
          ListTile(
            leading: Icon(Icons.download_rounded, color: Theme.of(context).primaryColor),
            title: const Text('Exportar Relatório CSV'),
            subtitle: const Text('Planilha para Excel/Numbers'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final transactions = Provider.of<TransactionService>(context, listen: false).transactions;
              await ExportService.exportTransactionsToCsv(transactions);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Relatório baixado com sucesso!'),
                    backgroundColor: themeProvider.primaryColor,
                    behavior: SnackBarBehavior.floating,
                  )
                );
              }
            },
          ),
          const SizedBox(height: 32),

          // D. PREMIUM & GLOBAL (Same as before but cleaned up)
          _buildPersistenceHeader(context, 'MAIS OPÇÕES'),
          ..._buildMenuOption(context, 'Segurança', Icons.security, () {}),
          if (!kIsWeb) ..._buildMenuOption(context, 'Notificações', Icons.notifications, () {
             Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSetupScreen()));
          }),
          ..._buildMenuOption(context, 'Open Finance', Icons.account_balance, () {
             Navigator.push(context, MaterialPageRoute(builder: (_) => const OpenFinanceScreen()));
          }),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Sair', style: TextStyle(color: Colors.redAccent)),
            onTap: () => authProvider.logout(),
          ),
        ],
      ),
    );
  }

  Widget _buildPersistenceHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title, 
        style: GoogleFonts.inter(
          fontSize: 12, 
          fontWeight: FontWeight.bold, 
          letterSpacing: 1.5,
          color: Colors.grey
        )
      ),
    );
  }

  List<Widget> _buildMenuOption(BuildContext context, String title, IconData icon, VoidCallback onTap) {
    return [
      ListTile(
        leading: Icon(icon, color: Theme.of(context).primaryColor),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        dense: true,
      ),
      Divider(color: Colors.grey.withOpacity(0.1), indent: 56),
    ];
  }

  void _showCustomizer(BuildContext context, ThemeProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 24),
              Text('Aparência', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              // Mode Toggle
              Text('MODO', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 12),
              Container(
                height: 50,
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(25)),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => provider.updateTheme(isDark: false),
                        child: Container(
                          decoration: BoxDecoration(
                            color: !provider.isDarkMode ? provider.primaryColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.wb_sunny, size: 18, color: !provider.isDarkMode ? Colors.white : Colors.grey),
                                const SizedBox(width: 8),
                                Text('Claro', style: TextStyle(color: !provider.isDarkMode ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => provider.updateTheme(isDark: true),
                        child: Container(
                          decoration: BoxDecoration(
                            color: provider.isDarkMode ? provider.primaryColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.nightlight_round, size: 18, color: provider.isDarkMode ? Colors.white : Colors.grey),
                                const SizedBox(width: 8),
                                Text('Escuro', style: TextStyle(color: provider.isDarkMode ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              
              // Color Picker
              Text('COR DE DESTAQUE', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: AppColors.all.map((color) {
                  final isSelected = provider.primaryColor.value == color.value;
                  return GestureDetector(
                    onTap: () => provider.updateTheme(color: color),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: isSelected ? 48 : 40,
                      height: isSelected ? 48 : 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: isSelected ? 3 : 0),
                        boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 10)] : [],
                      ),
                      child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}

