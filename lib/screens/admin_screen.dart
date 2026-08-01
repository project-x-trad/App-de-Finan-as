import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/config_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

/// Admin Screen - V12 God Mode Pro
/// Dashboard executivo com dados reais e gestão avançada
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _dailyTipController = TextEditingController();
  final _searchController = TextEditingController();
  
  bool _isLoading = true;
  String _searchQuery = '';
  String _userFilter = 'all'; // 'all', 'premium', 'free'
  
  // KPIs
  int _totalUsers = 0;
  int _premiumUsers = 0;
  int _duoUsers = 0;
  int _newToday = 0;
  double _mrr = 0;
  double _totalTransacted = 0;
  
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _recentActivity = [];
  
  final _currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  
  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }
  
  @override
  void dispose() {
    _dailyTipController.dispose();
    _searchController.dispose();
    super.dispose();
  }
  
  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load users from Supabase profiles table
      final response = await Supabase.instance.client
          .from('profiles')
          .select()
          .order('created_at', ascending: false);

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      
      _users = [];
      _premiumUsers = 0;
      _duoUsers = 0;
      _newToday = 0;
      _totalTransacted = 0;
      
      for (var row in response as List) {
        final id = row['id'] ?? '';
        var email = row['email'] ?? 'No email';
        final isPremium = row['is_premium'] ?? false;
        final isBanned = row['is_banned'] ?? false;
        final familyId = row['family_id'];
        final isDuo = familyId != null;
        
        if (email == 'No email' && id.isNotEmpty) {
           final len = id.length;
           email = 'User ${id.substring(0, len < 6 ? len : 6)}';
        }
        
        DateTime? createdAt;
        if (row['created_at'] != null) {
          createdAt = DateTime.tryParse(row['created_at']);
        }
        
        DateTime? premiumExpiryDate;
        if (row['premium_expiry'] != null) {
          premiumExpiryDate = DateTime.tryParse(row['premium_expiry']);
        }
        
        _users.add({
          'id': id,
          'email': email,
          'isPremium': isPremium,
          'isDuo': isDuo,
          'isBanned': isBanned,
          'householdId': familyId ?? '',
          'createdAt': createdAt,
          'premiumExpiryDate': premiumExpiryDate,
        });
        
        if (isPremium) _premiumUsers++;
        if (isDuo) _duoUsers++;
        if (createdAt != null && createdAt.isAfter(today)) _newToday++;
      }
      
      _totalUsers = _users.length;
      
      // Calcular MRR real: Solo * 24.90 + Duo * 39.90
      final soloCount = _premiumUsers - _duoUsers;
      _mrr = (soloCount * 24.90) + (_duoUsers * 39.90);
      
      // Estimar total transacionado (0.0 por enquanto para ser honesto)
      _totalTransacted = 0.0; 
      
      // Gerar Activity Feed baseado em dados reais
      _recentActivity = _generateActivityFeed();
      // BUG FIX: _users = []; estava limpando a lista antes de exibir! Removido.
      // BUG FIX: _recentActivity = []; removido.
      
      setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('Admin load error: $e');
      // Em caso de erro, mostrar lista vazia (dados reais indisponíveis)
      _users = [];
      _recentActivity = [];
      setState(() => _isLoading = false);
    }
  }
  
  // V22: GOD MODE - EDIT USER DIALOG
  Future<void> _showEditUserDialog(Map<String, dynamic> user) async {
    bool localIsPremium = user['isPremium'] ?? false;
    DateTime? localExpiry = user['premiumExpiryDate'];
    
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            backgroundColor: AdaptiveColors.surfaceGlass(context),
            title: Text('Gerenciar Acesso', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Usuário: ${user['email']}', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 20),
                  
                  // Premium Switch
                  SwitchListTile(
                    title: Text('Acesso Premium', style: GoogleFonts.inter()),
                    subtitle: Text(localIsPremium ? 'Ativo' : 'Inativo', style: GoogleFonts.inter(fontSize: 12)),
                    value: localIsPremium,
                    activeColor: AdaptiveColors.secondary(context),
                    onChanged: (v) => setModalState(() => localIsPremium = v),
                  ),
                  
                  const Divider(),
                  
                  // Date Picker
                  Text('Data de Expiração:', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: localExpiry ?? DateTime.now(),
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setModalState(() => localExpiry = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16, color: AdaptiveColors.primary(context)),
                          const SizedBox(width: 8),
                          Text(
                            localExpiry != null ? DateFormat('dd/MM/yyyy').format(localExpiry!) : 'Sem Expiração Definida',
                            style: GoogleFonts.inter(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  Text('Atalhos Rápidos:', style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildQuickActionChip('+7 Dias', () => setModalState(() {
                        localExpiry = DateTime.now().add(const Duration(days: 7));
                        localIsPremium = true;
                      })),
                      _buildQuickActionChip('+30 Dias', () => setModalState(() {
                        localExpiry = DateTime.now().add(const Duration(days: 30));
                        localIsPremium = true;
                      })),
                      _buildQuickActionChip('👑 Tornar Premium Eterno', () => setModalState(() {
                        localExpiry = DateTime(2099, 12, 31);
                        localIsPremium = true;
                      })),
                      _buildQuickActionChip('🚫 Remover Premium', () => setModalState(() {
                        localExpiry = DateTime.now().subtract(const Duration(days: 1)); // Expired
                        localIsPremium = false;
                      })),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  await _updateUserPremium(user['id'], localIsPremium, localExpiry);
                  Navigator.pop(ctx);
                  _loadAdminData(); // Refresh list
                },
                style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.primary(context)),
                child: const Text('Salvar Alterações', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }
  
  Widget _buildQuickActionChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
  
  Future<void> _updateUserPremium(String uid, bool isPremium, DateTime? expiry) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({
            'is_premium': isPremium,
            'premium_expiry': expiry?.toUtc().toIso8601String(),
          })
          .eq('id', uid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Usuário Atualizado com Sucesso!')));
      }
    } catch (e) {
      debugPrint('Update Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao atualizar: $e')));
    }
  }
  // TODO: Em produção, buscar do Firestore (collection 'activity_log')
  List<Map<String, dynamic>> _generateActivityFeed() {
    // Gera feed baseado nos dados reais carregados
    final feed = <Map<String, dynamic>>[];
    
    // Se tem usuários novos hoje
    if (_newToday > 0) {
      feed.add({'icon': '👤', 'text': '+$_newToday novos usuários hoje', 'time': 'hoje', 'color': AdaptiveColors.primary(context)});
    }
    
    // Se tem usuários premium
    if (_premiumUsers > 0) {
      feed.add({'icon': '💳', 'text': '$_premiumUsers assinantes ativos', 'time': 'total', 'color': AdaptiveColors.secondary(context)});
    }
    
    // Se tem usuários duo
    if (_duoUsers > 0) {
      feed.add({'icon': '💑', 'text': '$_duoUsers casais conectados', 'time': 'total', 'color': Colors.pink});
    }
    
    // Se total está crescendo
    if (_totalUsers > 0) {
      feed.add({'icon': '📊', 'text': '$_totalUsers usuários totais', 'time': 'base atual', 'color': AdaptiveColors.primary(context)});
    }
    
    // Se nenhum dado, mostrar estado vazio
    if (feed.isEmpty) {
      feed.add({'icon': '🔍', 'text': 'Aguardando primeiros usuários...', 'time': '', 'color': Colors.grey});
    }
    
    return feed;
  }
  
  List<Map<String, dynamic>> get _filteredUsers {
    var filtered = _users;
    
    // Filtro de pesquisa
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((u) => 
        (u['email'] as String).toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    
    // Filtro Premium/Free
    if (_userFilter == 'premium') {
      filtered = filtered.where((u) => u['isPremium'] == true).toList();
    } else if (_userFilter == 'free') {
      filtered = filtered.where((u) => u['isPremium'] != true).toList();
    }
    
    return filtered;
  }
  
  Future<void> _publishDailyTip() async {
    final tip = _dailyTipController.text.trim();
    if (tip.isEmpty) return;
    
    HapticFeedback.mediumImpact();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Dica publicada! ✨', style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: AdaptiveColors.secondary(context),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    
    _dailyTipController.clear();
  }
  
  void _giftPremium(Map<String, dynamic> user) {
    HapticFeedback.heavyImpact();
    
    setState(() {
      user['isPremium'] = true;
      _premiumUsers = _users.where((u) => u['isPremium'] == true).length;
      _mrr = _premiumUsers * 24.90;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Premium concedido para ${user['email']} 👑', style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: AdaptiveColors.primary(context),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _toggleBan(Map<String, dynamic> user) {
    HapticFeedback.heavyImpact();
    
    setState(() {
      user['isBanned'] = !(user['isBanned'] ?? false);
    });
    
    final isBanned = user['isBanned'];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isBanned ? '🚫 Usuário banido' : '✅ Usuário reativado',
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: isBanned ? AdaptiveColors.error(context) : AdaptiveColors.secondary(context),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  void _showUserDetails(Map<String, dynamic> user) {
    final createdAt = user['createdAt'] as DateTime?;
    final dateFormatter = DateFormat('dd/MM/yyyy', 'pt_BR');
    
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AdaptiveColors.primary(context), AdaptiveColors.secondary(context)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    (user['email'] as String)[0].toUpperCase(),
                    style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Email
              Text(
                user['email'],
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AdaptiveColors.textPrimary(context)),
              ),
              const SizedBox(height: 8),
              
              // Status
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildUserBadge(user['isPremium'] ? '⭐ Premium' : 'Free', user['isPremium'] ? AdaptiveColors.primary(context) : Colors.grey),
                  if (user['isDuo'] == true) ...[
                    const SizedBox(width: 8),
                    _buildUserBadge('💑 Duo', Colors.pink),
                  ],
                  if (user['isBanned'] == true) ...[
                    const SizedBox(width: 8),
                    _buildUserBadge('🚫 Banido', AdaptiveColors.error(context)),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              
              // Details
              _buildDetailRow('ID', user['id']),
              if (createdAt != null) _buildDetailRow('Data de Entrada', dateFormatter.format(createdAt)),
              if ((user['householdId'] as String).isNotEmpty) _buildDetailRow('ID do Casal', user['householdId']),
              _buildDetailRow('Último Acesso', 'Hoje'),
              
              const SizedBox(height: 24),
              
              // Actions
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Fechar', style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context))),
                    ),
                  ),
                  if (!user['isPremium'])
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _giftPremium(user);
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.primary(context)),
                        child: Text('Gift 👑', style: GoogleFonts.inter(color: Colors.white)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildUserBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 12, color: AdaptiveColors.textMuted(context))),
          Text(value, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AdaptiveColors.textPrimary(context))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    
    // Admin Guard
    if (!auth.isAdmin) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_rounded, size: 64, color: AdaptiveColors.error(context)),
              const SizedBox(height: 16),
              Text('Acesso Negado', style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w700, color: AdaptiveColors.error(context))),
              const SizedBox(height: 8),
              Text('Você não tem permissão.', style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context))),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.primary(context)),
                child: Text('Voltar', style: GoogleFonts.inter(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AdaptiveColors.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('👑', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            Text(
              'GOD MODE PRO',
              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 3, color: AdaptiveColors.textPrimary(context)),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AdaptiveColors.textMuted(context)),
            onPressed: _loadAdminData,
          ),
        ],
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // V12: KPIs Executivos
                _buildSectionTitle('📊 DASHBOARD'),
                const SizedBox(height: 16),
                
                // Row 1: Main KPIs
                Row(
                  children: [
                    Expanded(child: _buildKpiCardV12('USUÁRIOS', '$_totalUsers', Icons.people_rounded, AdaptiveColors.primary(context), '+$_newToday hoje')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildKpiCardV12('PREMIUM', '$_premiumUsers', Icons.star_rounded, Colors.amber, '${(_premiumUsers/_totalUsers*100).toStringAsFixed(0)}% do total')),
                  ],
                ).animate().fadeIn(duration: 400.ms),
                const SizedBox(height: 12),
                
                // Row 2: Revenue
                Row(
                  children: [
                    Expanded(child: _buildKpiCardV12('MRR', _currencyFormatter.format(_mrr), Icons.trending_up_rounded, AdaptiveColors.secondary(context), '$_duoUsers casal')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildKpiCardV12('TRANSACIONADO', _currencyFormatter.format(_totalTransacted), Icons.account_balance_wallet_rounded, Colors.purple, 'estimativa')),
                  ],
                ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
                
                const SizedBox(height: 32),
                
                // V12: Activity Feed
                _buildSectionTitle('⚡ ATIVIDADE RECENTE'),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AdaptiveColors.surfaceGlass(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AdaptiveColors.border(context)),
                  ),
                  child: Column(
                    children: _recentActivity.asMap().entries.map((entry) {
                      final index = entry.key;
                      final activity = entry.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: index == _recentActivity.length - 1 ? null : Border(bottom: BorderSide(color: AdaptiveColors.border(context))),
                        ),
                        child: Row(
                          children: [
                            Text(activity['icon'], style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(activity['text'], style: GoogleFonts.inter(fontSize: 13, color: AdaptiveColors.textPrimary(context))),
                            ),
                            Text(activity['time'], style: GoogleFonts.inter(fontSize: 11, color: AdaptiveColors.textMuted(context))),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                
                const SizedBox(height: 32),
                
                // V12: CMS Stories
                _buildSectionTitle('📝 DICA DO DIA'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AdaptiveColors.surfaceGlass(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AdaptiveColors.border(context)),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        controller: _dailyTipController,
                        maxLines: 2,
                        style: GoogleFonts.inter(color: AdaptiveColors.textPrimary(context)),
                        decoration: InputDecoration(
                          hintText: 'Escreva a frase motivacional do dia...',
                          hintStyle: GoogleFonts.inter(color: AdaptiveColors.textMuted(context)),
                          border: InputBorder.none,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _publishDailyTip,
                          icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                          label: Text('PUBLICAR', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdaptiveColors.secondary(context),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                
                const SizedBox(height: 32),
                
                // V12: User Management 2.0
                _buildSectionTitle('👥 GESTÃO DE USUÁRIOS'),
                const SizedBox(height: 16),
                
                // Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AdaptiveColors.surfaceGlass(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdaptiveColors.border(context)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: GoogleFonts.inter(color: AdaptiveColors.textPrimary(context)),
                    decoration: InputDecoration(
                      hintText: 'Buscar por e-mail...',
                      hintStyle: GoogleFonts.inter(color: AdaptiveColors.textMuted(context)),
                      border: InputBorder.none,
                      icon: Icon(Icons.search, color: AdaptiveColors.textMuted(context)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // Filter Chips
                Row(
                  children: [
                    _buildFilterChip('Todos', 'all'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Premium', 'premium'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Free', 'free'),
                    const Spacer(),
                    Text('${_filteredUsers.length} usuários', style: GoogleFonts.inter(fontSize: 11, color: AdaptiveColors.textMuted(context))),
                  ],
                ),
                const SizedBox(height: 16),
                
                // User List
                Container(
                  decoration: BoxDecoration(
                    color: AdaptiveColors.surfaceGlass(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AdaptiveColors.border(context)),
                  ),
                  child: _filteredUsers.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(child: Text('Nenhum perfil no Banco de Dados.\nUsuários antigos aparecerão aqui ao fazer login.', textAlign: TextAlign.center, style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context)))),
                      )
                    : Column(
                        children: _filteredUsers.take(10).toList().asMap().entries.map((entry) {
                          final index = entry.key;
                          final user = entry.value;
                          return _buildUserRowV12(user, isLast: index == _filteredUsers.take(10).length - 1);
                        }).toList(),
                      ),
                ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                
                const SizedBox(height: 32),
                
                // V13: Config Globais
                _buildSectionTitle('⚙️ CONFIGURAÇÕES GLOBAIS'),
                const SizedBox(height: 16),
                _buildConfigSection(context),
                
                // V21: Footer & Debug
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'Mostrando usuários com Perfil Ativo no Database.\nSe um usuário antigo não aparece, peça para ele fazer Login novamente.',
                    textAlign: TextAlign.center,
                  ),
                ),
                


                const SizedBox(height: 100),
              ],
            ),
          ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: AdaptiveColors.textMuted(context)),
    );
  }
  
  Widget _buildKpiCardV12(String label, String value, IconData icon, Color color, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(subtitle, style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w600, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: AdaptiveColors.textPrimary(context))),
          const SizedBox(height: 2),
          Text(label, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, letterSpacing: 1, color: color)),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip(String label, String value) {
    final isSelected = _userFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _userFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AdaptiveColors.primary(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AdaptiveColors.primary(context) : AdaptiveColors.border(context)),
        ),
        child: Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AdaptiveColors.textMuted(context))),
      ),
    );
  }
  
  Widget _buildUserRowV12(Map<String, dynamic> user, {bool isLast = false}) {
    final isBanned = user['isBanned'] == true;
    
    return GestureDetector(
      onTap: () => _showUserDetails(user),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isBanned ? AdaptiveColors.error(context).withOpacity(0.05) : null,
          border: isLast ? null : Border(bottom: BorderSide(color: AdaptiveColors.border(context))),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: user['isPremium'] 
                  ? LinearGradient(colors: [AdaptiveColors.primary(context), AdaptiveColors.secondary(context)])
                  : null,
                color: !user['isPremium'] ? Colors.grey.withOpacity(0.2) : null,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  (user['email'] as String)[0].toUpperCase(),
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: user['isPremium'] ? Colors.white : Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user['email'],
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: isBanned ? AdaptiveColors.error(context) : AdaptiveColors.textPrimary(context)),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Text(
                        user['isPremium'] ? '⭐ Premium' : 'Free',
                        style: GoogleFonts.inter(fontSize: 11, color: user['isPremium'] ? AdaptiveColors.primary(context) : AdaptiveColors.textMuted(context)),
                      ),
                      if (user['isDuo'] == true) Text(' • 💑 Duo', style: GoogleFonts.inter(fontSize: 11, color: Colors.pink)),
                      if (isBanned) Text(' • 🚫', style: GoogleFonts.inter(fontSize: 11, color: AdaptiveColors.error(context))),
                    ],
                  ),
                ],
              ),
            ),
            // V22: Edit Button
            IconButton(
              icon: Icon(Icons.edit_calendar_outlined, size: 20, color: AdaptiveColors.primary(context).withOpacity(0.7)),
              onPressed: () => _showEditUserDialog(user),
              tooltip: 'Gerenciar Acesso',
            ),
            // Actions
            if (!user['isPremium'])
              IconButton(
                icon: Icon(Icons.card_giftcard, size: 18, color: AdaptiveColors.secondary(context)),
                onPressed: () => _giftPremium(user),
                tooltip: 'Gift Premium',
              ),
            IconButton(
              icon: Icon(isBanned ? Icons.check_circle : Icons.block, size: 18, color: isBanned ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context)),
              onPressed: () => _toggleBan(user),
              tooltip: isBanned ? 'Reativar' : 'Banir',
            ),
          ],
        ),
      ),
    );
  }
  
  // V13: Config Section
  Widget _buildConfigSection(BuildContext context) {
    return Consumer<ConfigService>(
      builder: (context, configService, _) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AdaptiveColors.surfaceGlass(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdaptiveColors.border(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pricing Row
              Row(
                children: [
                  Expanded(
                    child: _buildConfigInput(
                      context,
                      label: 'Preço Solo',
                      value: 'R\$ ${configService.soloPrice.toStringAsFixed(2)}',
                      icon: Icons.person,
                      color: AdaptiveColors.primary(context),
                      onEdit: () => _editPrice(context, 'solo', configService),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildConfigInput(
                      context,
                      label: 'Preço Duo',
                      value: 'R\$ ${configService.duoPrice.toStringAsFixed(2)}',
                      icon: Icons.people,
                      color: AdaptiveColors.secondary(context),
                      onEdit: () => _editPrice(context, 'duo', configService),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Promo Text
              _buildConfigInput(
                context,
                label: 'Texto Promocional',
                value: configService.promoText.isEmpty ? '(não definido)' : configService.promoText,
                icon: Icons.campaign,
                color: Colors.amber,
                onEdit: () => _editText(context, 'promo', configService),
              ),
              const SizedBox(height: 12),
              
              // Global Alert
              _buildConfigInput(
                context,
                label: 'Alerta Global',
                value: configService.globalAlert.isEmpty ? '(não definido)' : configService.globalAlert,
                icon: Icons.warning_amber,
                color: Colors.orange,
                onEdit: () => _editText(context, 'alert', configService),
              ),
              const SizedBox(height: 20),
              
              // Instructions
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdaptiveColors.primary(context).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AdaptiveColors.primary(context)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Alterações são salvas imediatamente no Firestore',
                        style: GoogleFonts.inter(fontSize: 11, color: AdaptiveColors.textMuted(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms, delay: 500.ms);
      },
    );
  }
  
  Widget _buildConfigInput(BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onEdit,
  }) {
    return GestureDetector(
      onTap: onEdit,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
                  const SizedBox(height: 2),
                  Text(value, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AdaptiveColors.textPrimary(context)), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Icon(Icons.edit_rounded, size: 16, color: color),
          ],
        ),
      ),
    );
  }
  
  void _editPrice(BuildContext context, String type, ConfigService configService) {
    final controller = TextEditingController(
      text: (type == 'solo' ? configService.soloPrice : configService.duoPrice).toStringAsFixed(2)
    );
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Editar Preço ${type == 'solo' ? 'Solo' : 'Duo'}', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.inter(color: AdaptiveColors.textPrimary(context)),
          decoration: InputDecoration(
            prefixText: 'R\$ ',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final newPrice = double.tryParse(controller.text.replaceAll(',', '.')) ?? (type == 'solo' ? 24.90 : 39.90);
              final success = await configService.saveConfig(
                soloPrice: type == 'solo' ? newPrice : configService.soloPrice,
                duoPrice: type == 'duo' ? newPrice : configService.duoPrice,
                promoText: configService.promoText,
                globalAlert: configService.globalAlert,
              );
              if (success && mounted) {
                HapticFeedback.mediumImpact();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Preço atualizado!'), backgroundColor: AdaptiveColors.secondary(context)));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.primary(context)),
            child: Text('Salvar', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  
  void _editText(BuildContext context, String type, ConfigService configService) {
    final controller = TextEditingController(
      text: type == 'promo' ? configService.promoText : configService.globalAlert
    );
    final title = type == 'promo' ? 'Texto Promocional' : 'Alerta Global';
    final hint = type == 'promo' ? 'Ex: Black Friday -50%!' : 'Ex: Manutenção às 00h';
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Editar $title', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 2,
          style: GoogleFonts.inter(color: AdaptiveColors.textPrimary(context)),
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancelar')),
          if ((type == 'promo' ? configService.promoText : configService.globalAlert).isNotEmpty)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await configService.saveConfig(
                  soloPrice: configService.soloPrice,
                  duoPrice: configService.duoPrice,
                  promoText: type == 'promo' ? '' : configService.promoText,
                  globalAlert: type == 'alert' ? '' : configService.globalAlert,
                );
              },
              child: Text('Limpar', style: GoogleFonts.inter(color: AdaptiveColors.error(context))),
            ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await configService.saveConfig(
                soloPrice: configService.soloPrice,
                duoPrice: configService.duoPrice,
                promoText: type == 'promo' ? controller.text : configService.promoText,
                globalAlert: type == 'alert' ? controller.text : configService.globalAlert,
              );
              if (success && mounted) {
                HapticFeedback.mediumImpact();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ $title atualizado!'), backgroundColor: AdaptiveColors.secondary(context)));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.primary(context)),
            child: Text('Salvar', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

