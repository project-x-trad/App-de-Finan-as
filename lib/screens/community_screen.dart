import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:forecast_app/services/community_service.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/theme_provider.dart';

/// V11: Community Screen Refatorada
/// UI Fix, Top 3 Gamification, Admin Powers
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  void _showAddSuggestionDialog() {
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lightbulb, color: Colors.amber),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Nova Sugestão',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AdaptiveColors.textPrimary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _titleController,
                style: TextStyle(color: AdaptiveColors.textPrimary(context)),
                decoration: InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ex: Modo noturno automático',
                  filled: true,
                  fillColor: AdaptiveColors.surfaceGlass(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                maxLines: 3,
                style: TextStyle(color: AdaptiveColors.textPrimary(context)),
                decoration: InputDecoration(
                  labelText: 'Descrição',
                  hintText: 'Descreva sua ideia...',
                  filled: true,
                  fillColor: AdaptiveColors.surfaceGlass(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Cancelar', style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_titleController.text.isNotEmpty) {
                          Navigator.pop(ctx);
                          final success = await Provider.of<CommunityService>(context, listen: false)
                              .addSuggestion(_titleController.text, _descController.text);
                          
                          _titleController.clear();
                          _descController.clear();
                          HapticFeedback.mediumImpact();

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success ? '💡 Sugestão enviada!' : 'Erro ao enviar.', style: GoogleFonts.inter(color: Colors.white)),
                                backgroundColor: success ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Enviar', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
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

  @override
  Widget build(BuildContext context) {
    return Consumer2<CommunityService, AuthService>(
      builder: (context, communityService, authService, _) {
        final suggestions = communityService.suggestions;
        final isAdmin = authService.isAdmin;
        
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              'COMUNIDADE',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: AdaptiveColors.textPrimary(context),
              ),
            ),
            centerTitle: true,
            actions: [
              // V11: Botão Sugerir na AppBar (removido FAB)
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: Colors.amber,
                onPressed: _showAddSuggestionDialog,
                tooltip: 'Nova Sugestão',
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                color: AdaptiveColors.textMuted(context),
                onPressed: () => communityService.fetchSuggestions(),
              ),
            ],
          ),
          body: communityService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : suggestions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 80,
                            color: Colors.amber.withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Nenhuma sugestão ainda',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AdaptiveColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Seja o primeiro a contribuir!',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: AdaptiveColors.textMuted(context),
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _showAddSuggestionDialog,
                            icon: const Icon(Icons.add, color: Colors.black),
                            label: Text('Sugerir', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black)),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => communityService.fetchSuggestions(),
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 100),
                        itemCount: suggestions.length,
                        itemBuilder: (context, index) {
                          final suggestion = suggestions[index];
                          final userId = authService.userId ?? '';
                          final hasVoted = suggestion.votedBy.contains(userId);
                          
                          // V11: Top 3 Visual
                          Color? rankBorderColor;
                          double rankBorderWidth = 1;
                          if (suggestion.status == 'implementado') {
                            rankBorderColor = AdaptiveColors.secondary(context); // Verde Neon
                            rankBorderWidth = 2;
                          } else if (index == 0) {
                            rankBorderColor = const Color(0xFFFFD700); // Gold
                            rankBorderWidth = 2;
                          } else if (index == 1) {
                            rankBorderColor = const Color(0xFFC0C0C0); // Silver
                            rankBorderWidth = 2;
                          } else if (index == 2) {
                            rankBorderColor = const Color(0xFFCD7F32); // Bronze
                            rankBorderWidth = 2;
                          }
                          
                          return _SuggestionCardV11(
                            suggestion: suggestion,
                            index: index,
                            hasVoted: hasVoted,
                            isAdmin: isAdmin,
                            rankBorderColor: rankBorderColor,
                            rankBorderWidth: rankBorderWidth,
                            onVote: () => communityService.toggleVote(suggestion, userId),
                            onDelete: isAdmin ? () => _confirmDelete(communityService, suggestion) : null,
                            onSetWinner: isAdmin ? () => communityService.updateStatus(suggestion, 'implementado') : null,
                          ).animate(delay: (50 * index).ms).fadeIn().slideX(begin: -0.05);
                        },
                      ),
                    ),
          // V11: REMOVIDO FAB - Botão agora na AppBar
        );
      },
    );
  }
  
  void _confirmDelete(CommunityService service, Suggestion suggestion) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Excluir Sugestão?', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: Text('Esta ação não pode ser desfeita.', style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancelar', style: GoogleFonts.inter(color: AdaptiveColors.textMuted(context))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              service.deleteSuggestion(suggestion);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AdaptiveColors.error(context)),
            child: Text('Excluir', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }
}

/// V11: Card Refatorado com Top 3, Vote Toggle, Admin Powers
class _SuggestionCardV11 extends StatelessWidget {
  final Suggestion suggestion;
  final int index;
  final bool hasVoted;
  final bool isAdmin;
  final Color? rankBorderColor;
  final double rankBorderWidth;
  final VoidCallback onVote;
  final VoidCallback? onDelete;
  final VoidCallback? onSetWinner;

  const _SuggestionCardV11({
    required this.suggestion,
    required this.index,
    required this.hasVoted,
    required this.isAdmin,
    required this.onVote,
    this.rankBorderColor,
    this.rankBorderWidth = 1,
    this.onDelete,
    this.onSetWinner,
  });

  @override
  Widget build(BuildContext context) {
    final isImplemented = suggestion.status == 'implementado';
    
    // Status colors
    Color statusColor;
    String statusText;
    IconData statusIcon;
    switch (suggestion.status) {
      case 'em_desenvolvimento':
        statusColor = Colors.orange;
        statusText = 'Em Desenvolvimento';
        statusIcon = Icons.code;
        break;
      case 'implementado':
        statusColor = AdaptiveColors.secondary(context);
        statusText = '✅ Implementado';
        statusIcon = Icons.check_circle;
        break;
      default:
        statusColor = Colors.blue;
        statusText = 'Sugestão';
        statusIcon = Icons.lightbulb_outline;
    }
    
    // Rank Badge
    String? rankBadge;
    if (!isImplemented && index < 3) {
      rankBadge = index == 0 ? '🥇' : index == 1 ? '🥈' : '🥉';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AdaptiveColors.surfaceGlass(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: rankBorderColor ?? AdaptiveColors.border(context),
          width: rankBorderWidth,
        ),
        boxShadow: rankBorderColor != null ? [
          BoxShadow(
            color: rankBorderColor!.withOpacity(0.3),
            blurRadius: 12,
            spreadRadius: 0,
          ),
        ] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Rank Badge ou Icon
                if (rankBadge != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(rankBadge, style: const TextStyle(fontSize: 24)),
                  ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    suggestion.title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AdaptiveColors.textPrimary(context),
                    ),
                  ),
                ),
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusText,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Description
            Text(
              suggestion.description,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AdaptiveColors.textSecondary(context),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            
            const SizedBox(height: 16),
            
            // Actions Row
            Row(
              children: [
                // Vote Count
                Row(
                  children: [
                    Icon(
                      Icons.arrow_upward_rounded,
                      size: 18,
                      color: hasVoted ? AdaptiveColors.primary(context) : AdaptiveColors.textMuted(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${suggestion.votedBy.length}',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: hasVoted ? AdaptiveColors.primary(context) : AdaptiveColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'votos',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AdaptiveColors.textMuted(context),
                      ),
                    ),
                  ],
                ),
                
                const Spacer(),
                
                // V11: Toggle Vote Button
                GestureDetector(
                  onTap: onVote,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: hasVoted ? AdaptiveColors.primary(context) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hasVoted ? AdaptiveColors.primary(context) : AdaptiveColors.border(context),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasVoted ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                          size: 14,
                          color: hasVoted ? Colors.white : AdaptiveColors.textMuted(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hasVoted ? 'Votado' : 'Curtir',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hasVoted ? Colors.white : AdaptiveColors.textMuted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            // V11: Admin Powers
            if (isAdmin && suggestion.status != 'implementado') ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AdaptiveColors.primary(context).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdaptiveColors.primary(context).withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Text('👑', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Text(
                      'Admin',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AdaptiveColors.primary(context),
                      ),
                    ),
                    const Spacer(),
                    // Delete Button
                    if (onDelete != null)
                      GestureDetector(
                        onTap: onDelete,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AdaptiveColors.error(context).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 14, color: AdaptiveColors.error(context)),
                              const SizedBox(width: 4),
                              Text('Excluir', style: GoogleFonts.inter(fontSize: 10, color: AdaptiveColors.error(context))),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    // Winner Button
                    if (onSetWinner != null)
                      GestureDetector(
                        onTap: onSetWinner,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AdaptiveColors.secondary(context).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Text('🏆', style: TextStyle(fontSize: 12)),
                              const SizedBox(width: 4),
                              Text('Vencedor', style: GoogleFonts.inter(fontSize: 10, color: AdaptiveColors.secondary(context))),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
