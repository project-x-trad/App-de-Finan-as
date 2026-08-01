import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/supabase_service.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/privacy_service.dart';
import 'package:provider/provider.dart';

/// TimelinePath — Lista estilo Duolingo com seleção múltipla
/// Bolas alternando esquerda/direita conectadas por linha central.
/// Segure uma bolinha para entrar no modo de seleção múltipla.
class TimelinePathList extends StatefulWidget {
  final List<dynamic> groupedItems;
  final TransactionService service;
  final Set<String> selectedIds;
  final void Function(TransactionItem) onToggleSelect;
  final void Function(TransactionItem) onTap;
  final void Function(TransactionItem) onConfirm;
  final void Function(TransactionItem) onDelete;

  const TimelinePathList({
    super.key,
    required this.groupedItems,
    required this.service,
    required this.selectedIds,
    required this.onToggleSelect,
    required this.onTap,
    required this.onConfirm,
    required this.onDelete,
  });

  @override
  State<TimelinePathList> createState() => _TimelinePathListState();
}

class _TimelinePathListState extends State<TimelinePathList> {
  bool get _isSelecting => widget.selectedIds.isNotEmpty;

  List<TransactionItem> get _selectedItems =>
      widget.groupedItems
          .whereType<TransactionItem>()
          .where((t) => widget.selectedIds.contains(t.id))
          .toList();

  Future<void> _confirmAll() async {}
  Future<void> _deleteAll() async {}
  void _clearSelection() {}

  @override
  Widget build(BuildContext context) {
    if (widget.groupedItems.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmpty(context));
    }

    return SliverPadding(
      padding: EdgeInsets.only(bottom: _isSelecting ? 200 : 160),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = widget.groupedItems[index];

            if (item is String) {
              return _DateSeparator(label: item)
                  .animate(delay: (index * 30).ms)
                  .fadeIn(duration: 300.ms);
            }

            if (item is TransactionItem) {
              int txCount = 0;
              for (int i = 0; i <= index; i++) {
                if (widget.groupedItems[i] is TransactionItem) txCount++;
              }
              final isLeft = txCount.isEven;
              final isSelected = widget.selectedIds.contains(item.id);

              return _TimelineBubble(
                item: item,
                isLeft: isLeft,
                service: widget.service,
                isSelected: isSelected,
                isSelecting: _isSelecting,
                onTap: () => widget.onTap(item),
                onLongPress: () {
                  HapticFeedback.mediumImpact();
                  widget.onToggleSelect(item);
                },
                onConfirm: () => widget.onConfirm(item),
                onDelete: () => widget.onDelete(item),
              )
                  .animate(delay: (index * 35).ms)
                  .fadeIn(duration: 300.ms)
                  .slideX(
                    begin: isLeft ? -0.08 : 0.08,
                    end: 0,
                    duration: 350.ms,
                    curve: Curves.easeOut,
                  );
            }

            return const SizedBox.shrink();
          },
          childCount: widget.groupedItems.length,
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60, bottom: 160),
      child: Column(
        children: [
          Icon(Icons.timeline_rounded,
              size: 64, color: Theme.of(context).hintColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            'Nenhuma transação ainda',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Theme.of(context).hintColor.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toque em + para adicionar',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Theme.of(context).hintColor.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Barra de ação multi-select (overlay) ─────────────────────────────────────

class MultiSelectActionBar extends StatelessWidget {
  final int count;
  final int projectedCount;
  final VoidCallback onConfirmAll;
  final VoidCallback onDeleteAll;
  final VoidCallback onClear;

  const MultiSelectActionBar({
    super.key,
    required this.count,
    required this.projectedCount,
    required this.onConfirmAll,
    required this.onDeleteAll,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Positioned(
      bottom: 90,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.primaryColor.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Contador
            GestureDetector(
              onTap: onClear,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.close_rounded, size: 14, color: theme.primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      '$count selecionado${count > 1 ? 's' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            // Confirmar todas (só projetadas)
            if (projectedCount > 0)
              _ActionBtn(
                icon: Icons.check_circle_rounded,
                label: 'Confirmar ($projectedCount)',
                color: Colors.green,
                onTap: onConfirmAll,
              ),
            const SizedBox(width: 8),
            // Excluir todas
            _ActionBtn(
              icon: Icons.delete_rounded,
              label: 'Excluir',
              color: Colors.redAccent,
              onTap: onDeleteAll,
            ),
          ],
        ),
      ).animate().slideY(begin: 0.3, end: 0, duration: 250.ms).fadeIn(),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Separador de Data ─────────────────────────────────────────────────────────

class _DateSeparator extends StatelessWidget {
  final String label;
  const _DateSeparator({required this.label});

  @override
  Widget build(BuildContext context) {
    final isToday = label == 'HOJE';
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Linha esquerda
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(left: 16, right: 8),
              color: theme.dividerColor.withOpacity(0.2),
            ),
          ),

          // Badge de data
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isToday
                  ? theme.primaryColor.withOpacity(0.15)
                  : theme.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isToday
                    ? theme.primaryColor.withOpacity(0.4)
                    : theme.dividerColor.withOpacity(0.2),
              ),
            ),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: isToday ? 11 : 10,
                fontWeight:
                    isToday ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: 2,
                color: isToday
                    ? theme.primaryColor
                    : theme.hintColor.withOpacity(0.6),
              ),
            ),
          ),

          // Linha direita
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(left: 8, right: 16),
              color: theme.dividerColor.withOpacity(0.2),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bola da Timeline ──────────────────────────────────────────────────────────

class _TimelineBubble extends StatelessWidget {
  final TransactionItem item;
  final bool isLeft;
  final TransactionService service;
  final bool isSelected;
  final bool isSelecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onConfirm;
  final VoidCallback onDelete;

  const _TimelineBubble({
    required this.item,
    required this.isLeft,
    required this.service,
    required this.isSelected,
    required this.isSelecting,
    required this.onTap,
    required this.onLongPress,
    required this.onConfirm,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPrivacy = Provider.of<PrivacyService>(context).isPrivacyMode;
    final isProjected = item.isProjected;
    final isIncome = item.isIncome;
    final color = isIncome ? theme.primaryColor : theme.colorScheme.error;
    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 88,
      decoration: isSelected
          ? BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.4), width: 1.5),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (isLeft) ...[
            Expanded(child: _buildCard(context, color, formatter, isPrivacy, isProjected)),
            _buildCenterConnector(context, color, isProjected, isIncome),
            const Expanded(child: SizedBox()),
          ] else ...[
            const Expanded(child: SizedBox()),
            _buildCenterConnector(context, color, isProjected, isIncome),
            Expanded(child: _buildCard(context, color, formatter, isPrivacy, isProjected)),
          ],
        ],
      ),
    );
  }

  Widget _buildCenterConnector(
    BuildContext context,
    Color color,
    bool isProjected,
    bool isIncome,
  ) {
    final theme = Theme.of(context);
    final myUserId = Provider.of<AuthService>(context, listen: false).userId;
    final isFromOther = item.userId.isNotEmpty && item.userId != myUserId;
    final storageAvatarUrl = isFromOther
        ? 'https://flldrqveddvtzyaifmkq.supabase.co/storage/v1/object/public/avatars/${item.userId}/avatar.jpg'
        : null;

    return SizedBox(
      width: 56,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(width: 2, height: 20, color: theme.dividerColor.withOpacity(0.25)),
          GestureDetector(
            onTap: onTap,
            onLongPress: onLongPress,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isProjected ? 44 : 48,
              height: isProjected ? 44 : 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isProjected
                    ? color.withOpacity(0.12)
                    : color.withOpacity(0.18),
                border: Border.all(
                  color: isProjected
                      ? color.withOpacity(0.35)
                      : color.withOpacity(0.6),
                  width: isProjected ? 1.5 : 2,
                ),
                boxShadow: isProjected
                    ? []
                    : [BoxShadow(color: color.withOpacity(0.25), blurRadius: 10, spreadRadius: 1)],
              ),
              child: ClipOval(
                child: isFromOther && storageAvatarUrl != null
                    ? Stack(
                        children: [
                          // Tenta carregar foto do Storage
                          Image.network(
                            storageAvatarUrl,
                            width: isProjected ? 44 : 48,
                            height: isProjected ? 44 : 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildBubbleIcon(
                                color, isProjected, isIncome, isFromOther),
                            loadingBuilder: (_, child, prog) {
                              if (prog == null) return child;
                              return _buildBubbleIcon(
                                  color, isProjected, isIncome, isFromOther);
                            },
                          ),
                          // Badge de tipo (seta) sobreposta
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isIncome ? Colors.green : Colors.red,
                                border: Border.all(
                                    color: theme.scaffoldBackgroundColor,
                                    width: 1),
                              ),
                              child: Icon(
                                isIncome
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      )
                    : _buildBubbleIcon(color, isProjected, isIncome, false),
              ),
            ),
          ),
          // Badge "de X" para transações de outro usuário
          if (isFromOther)
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                item.authorName.isNotEmpty
                    ? item.authorName.substring(0, 1).toUpperCase()
                    : '?',
                style: TextStyle(
                    fontSize: 7, color: color, fontWeight: FontWeight.w600),
              ),
            )
          else
            Container(
                width: 2,
                height: 20,
                color: theme.dividerColor.withOpacity(0.25)),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) {
      return 'hoje';
    } else if (d == today.subtract(const Duration(days: 1))) {
      return 'ontem';
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  Widget _buildBubbleIcon(
      Color color, bool isProjected, bool isIncome, bool isFromOther) {
    if (isFromOther) {
      // Mostra inicial do authorName
      return Center(
        child: Text(
          item.authorName.isNotEmpty
              ? item.authorName.substring(0, 1).toUpperCase()
              : '?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isProjected ? color.withOpacity(0.5) : color,
          ),
        ),
      );
    }
    return Icon(
      isIncome ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
      color: isProjected ? color.withOpacity(0.5) : color,
      size: 20,
    );
  }

  Widget _buildCard(
    BuildContext context,
    Color color,
    NumberFormat formatter,
    bool isPrivacy,
    bool isProjected,
  ) {
    final theme = Theme.of(context);
    final amountStr = isPrivacy ? '••••' : formatter.format(item.amount);
    final myUserId = Provider.of<AuthService>(context, listen: false).userId;
    final isFromOther = item.userId.isNotEmpty && item.userId != myUserId;

    final card = GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isProjected
              ? theme.cardColor.withOpacity(0.5)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isProjected
                ? color.withOpacity(0.2)
                : theme.dividerColor.withOpacity(0.15),
            width: 1,
          ),
          boxShadow: isProjected
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Badge "enviado por" quando é de outro usuário
            if (isFromOther)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.send_rounded, size: 9, color: color.withOpacity(0.6)),
                    const SizedBox(width: 3),
                    Text(
                      'de ${item.authorName.isNotEmpty ? item.authorName : "?"}',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: color.withOpacity(0.6),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Data e hora
                    Text(
                      _formatDateTime(item.date),
                      style: GoogleFonts.inter(
                        fontSize: 8,
                        color: color.withOpacity(0.4),
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              item.title,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isProjected
                    ? theme.textTheme.bodyLarge?.color?.withOpacity(0.6)
                    : theme.textTheme.bodyLarge?.color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  amountStr,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isProjected ? color.withOpacity(0.5) : color,
                  ),
                ),
                if (isProjected)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onConfirm();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: color.withOpacity(0.3), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_rounded,
                              size: 10, color: color),
                          const SizedBox(width: 3),
                          Text(
                            'OK',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                // Badge "realizada" para transações confirmadas de outro usuário
                else if (isFromOther)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            size: 9, color: Colors.green),
                        const SizedBox(width: 3),
                        Text(
                          'OK',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    // ── Swipe para esquerda = EXCLUIR ─────────────────────────────────
    // ── Swipe para direita = CONFIRMAR (só projetadas) ────────────────
    return Dismissible(
      key: ValueKey('dismissible_${item.id}'),
      direction: DismissDirection.horizontal,

      // Fundo: arrastar para DIREITA → confirmar (verde)
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.85),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(
              isProjected ? 'CONFIRMAR' : 'REALIZADO',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),

      // Fundo: arrastar para ESQUERDA → excluir (vermelho)
      secondaryBackground: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.85),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'EXCLUIR',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.delete_rounded,
                color: Colors.white, size: 22),
          ],
        ),
      ),

      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Arrastar direita
          if (isProjected) {
            HapticFeedback.mediumImpact();
            onConfirm();
          }
          // Para realizadas: arrastar direita não faz nada
          return false;
        } else {
          // Arrastar esquerda → excluir (com confirmação)
          HapticFeedback.mediumImpact();
          return await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('Excluir?',
                  style:
                      GoogleFonts.inter(fontWeight: FontWeight.w700)),
              content: Text('"${item.title}"',
                  style: GoogleFonts.inter()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Excluir',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ) ??
              false;
        }
      },

      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          onDelete();
        }
      },

      child: card,
    );
  }

  void _showQuickActions(
      BuildContext context, Color color, bool isProjected) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              item.title,
              style: GoogleFonts.inter(
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            if (isProjected)
              _actionTile(context, Icons.check_circle_rounded,
                  'Confirmar realizado', Colors.green, () {
                Navigator.pop(ctx);
                onConfirm();
              }),
            _actionTile(context, Icons.edit_rounded, 'Editar',
                color, () {
              Navigator.pop(ctx);
              onTap();
            }),
            _actionTile(context, Icons.delete_rounded, 'Excluir',
                Colors.redAccent, () {
              Navigator.pop(ctx);
              onDelete();
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(BuildContext context, IconData icon, String label,
      Color color, VoidCallback onPressed) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label,
          style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      onTap: onPressed,
    );
  }
}
