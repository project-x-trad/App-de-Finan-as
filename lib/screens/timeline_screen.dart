import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:forecast_app/screens/add_transaction_screen.dart';
import 'package:forecast_app/screens/insights_screen.dart';
import 'package:forecast_app/screens/camera_scan_screen.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/privacy_service.dart';
import 'package:forecast_app/services/security_service.dart'; // V66
import 'package:forecast_app/services/theme_provider.dart'; // Keep for other uses if needed
import 'package:forecast_app/widgets/transaction_card.dart';
import 'package:forecast_app/widgets/oracle_widget.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'package:forecast_app/screens/settings_screen.dart';
import 'package:forecast_app/widgets/battle_bar.dart';

class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const SizedBox.shrink(),
        actions: [
           // V67: View Mode Toggle
           Consumer<TransactionService>(
             builder: (ctx, srv, _) => IconButton(
               icon: Icon(
                 srv.isJointView ? Icons.groups_rounded : Icons.person_rounded, 
                 color: srv.isJointView ? theme.colorScheme.secondary : theme.hintColor
               ),
               onPressed: () {
                 final auth = Provider.of<AuthService>(context, listen: false);
                 if (auth.householdId == null && !srv.isJointView) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Conecte-se com seu parceiro em Configurações > Vida a Dois primeiro!', style: GoogleFonts.inter()),
                        backgroundColor: Colors.pinkAccent,
                      )
                    );
                    return;
                 }
                 srv.toggleJointView();
               },
               tooltip: srv.isJointView ? 'Modo Conjunto' : 'Modo Pessoal',
             ),
           ),
          IconButton(
            icon: Icon(Icons.auto_graph_rounded, color: theme.primaryColor),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const InsightsScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.document_scanner_rounded, color: theme.hintColor),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CameraScanScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.tune_rounded, color: theme.hintColor),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: GestureDetector(
          onTap: () => _showAddTransaction(context),
          child: Container(
            height: 56, 
            width: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [theme.primaryColor, theme.colorScheme.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.5), 
                  blurRadius: 16, 
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
          ),
        ),
      ),
      body: Consumer<TransactionService>(
        builder: (context, service, child) {
          final transactions = service.transactions;
          final currentBalance = service.currentBalance;
          final isPrivacy = Provider.of<PrivacyService>(context).isPrivacyMode;

          final groupedItems = _buildGroupedItems(transactions);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeroHeader(context, currentBalance, isPrivacy),
              ),
              const SliverToBoxAdapter(
                child: OracleWidget(),
              ),
              SliverToBoxAdapter(
                child: _buildHeroHeader(context, currentBalance, isPrivacy),
              ),
              // V67: Battle Bar (Dynamic Size)
              const SliverToBoxAdapter(
                child: BattleBarWidget(),
              ),
              SliverToBoxAdapter(
                child: _buildSearchBar(context),
              ),
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 160),
                sliver: service.isLoading 
                    ? SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => const TransactionCardShimmer(),
                          childCount: 5,
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final item = groupedItems[index];

                            Widget child;
                            if (item is String) {
                              child = _buildDateHeader(context, item);
                            } else if (item is TransactionItem) {
                              child = _buildDismissibleCard(context, item, service);
                            } else {
                              child = const SizedBox.shrink();
                            }
                            
                            return child.animate(delay: (index * 40).ms)
                                .fadeIn(duration: 300.ms)
                                .slideY(begin: 0.05, end: 0);
                          },
                          childCount: groupedItems.length,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context, double balance, bool isPrivacy) {
    // Override isPrivacy with SecurityService state
    final security = Provider.of<SecurityService>(context);
    final isHidden = security.isBalanceHidden;

    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'DISPONÍVEL',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 4,
                  color: theme.hintColor,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => security.toggleBalancePrivacy(),
                child: Icon(
                  isHidden ? Icons.visibility_off : Icons.visibility,
                  color: theme.hintColor.withOpacity(0.5),
                  size: 16,
                ),
              ),
            ],
          ).animate().fadeIn(delay: 100.ms),
          
          const SizedBox(height: 12),
          
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [
                balance >= 0 ? theme.colorScheme.secondary : theme.colorScheme.error,
                balance >= 0 ? theme.primaryColor : theme.colorScheme.error.withOpacity(0.7),
              ],
            ).createShader(bounds),
            child: Text(
              isHidden ? 'R\$ •••••' : formatter.format(balance),
              style: GoogleFonts.inter(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -2,
              ),
            ),
          ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
          
          const SizedBox(height: 8),
          
          Text(
            'para gastar',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
            ),
          ).animate().fadeIn(delay: 200.ms),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
            ),
            child: TextField(
              style: GoogleFonts.inter(color: theme.textTheme.bodyLarge?.color),
              decoration: InputDecoration(
                hintText: 'Buscar transação...',
                hintStyle: GoogleFonts.inter(color: theme.hintColor),
                prefixIcon: Icon(Icons.search_rounded, color: theme.hintColor),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              onChanged: (val) => Provider.of<TransactionService>(context, listen: false).search(val),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateHeader(BuildContext context, String date) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Text(
        date,
        style: GoogleFonts.inter(
          color: Theme.of(context).hintColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _buildDismissibleCard(BuildContext context, TransactionItem item, TransactionService service) {
    final theme = Theme.of(context);
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.horizontal,
      
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.withOpacity(0.8), Colors.green],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 24),
        child: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 28),
            const SizedBox(width: 8),
            Text(
              item.isProjected ? 'CONFIRMAR' : 'REALIZADO',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      
      secondaryBackground: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.colorScheme.error, theme.colorScheme.error.withOpacity(0.8)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'DELETAR',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_outline, color: Colors.white, size: 28),
          ],
        ),
      ),
      
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          if (item.isProjected) {
            final updated = item.copyWith(status: TransactionStatus.realized);
            await service.updateTransaction(updated);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Transação confirmada!'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
          return false;
        } else {
          return true;
        }
      },
      
      onDismissed: (_) {
        service.deleteTransaction(item.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${item.title} removido'),
            backgroundColor: theme.colorScheme.error,
          ),
        );
      },
      
      child: TransactionCard(
        item: item,
        onTap: () => _showEditTransaction(context, item),
      ),
    );
  }

  void _showAddTransaction(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: const AddTransactionScreen(),
        ),
      ),
    );
  }

  void _showEditTransaction(BuildContext context, TransactionItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: AddTransactionScreen(transactionToEdit: item),
        ),
      ),
    );
  }

  List<dynamic> _buildGroupedItems(List<TransactionItem> transactions) {
    if (transactions.isEmpty) return [];

    final List<dynamic> items = [];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final yesterday = today.subtract(const Duration(days: 1));

    DateTime? lastDate;

    for (var tx in transactions) {
      final txDate = DateTime(tx.date.year, tx.date.month, tx.date.day);

      if (lastDate == null || txDate != lastDate) {
        String header;
        if (txDate == today) {
          header = 'HOJE';
        } else if (txDate == tomorrow) {
          header = 'AMANHÃ';
        } else if (txDate == yesterday) {
          header = 'ONTEM';
        } else {
          header = DateFormat('dd MMM yyyy', 'pt_BR').format(txDate).toUpperCase();
        }
        items.add(header);
        lastDate = txDate;
      }
      items.add(tx);
    }
    return items;
  }
}
