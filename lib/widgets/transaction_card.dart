import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/privacy_service.dart';
import 'package:provider/provider.dart';
import 'dart:ui';

import 'package:forecast_app/widgets/bouncy_button.dart';

class TransactionCard extends StatelessWidget {
  final TransactionItem item;
  final VoidCallback? onTap;

  const TransactionCard({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currencyFormatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dateFormatter = DateFormat('dd MMM', 'pt_BR');
    final isPrivacy = Provider.of<PrivacyService>(context).isPrivacyMode;
    final color = _getColor(theme);
    final isProjected = item.isProjected;
    final isLight = theme.brightness == Brightness.light;

    // iOS Style Background
    final bgColor = isProjected
        ? (isLight ? color.withOpacity(0.08) : Colors.grey[900]!.withOpacity(0.6))
        : (isLight ? Colors.white : theme.cardColor);

    return BouncyButton(
      onPressed: onTap ?? () {},
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isLight ? Colors.grey[300]! : Colors.white.withOpacity(0.1),
                  width: 0.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    // Icon Bubble
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            item.isIncome ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                            color: color,
                            size: 24,
                          ),
                          // V67: Author Avatar (Mini Badge)
                          if (Provider.of<TransactionService>(context).isJointView)
                            Positioned(
                              right: -8,
                              bottom: -8,
                              child: CircleAvatar(
                                radius: 8,
                                backgroundColor: theme.cardColor,
                                child: CircleAvatar(
                                  radius: 7,
                                  backgroundColor: Colors.grey[700],
                                  child: Text(
                                    item.authorName.isNotEmpty ? item.authorName[0] : '?',
                                    style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          Text(
                            dateFormatter.format(item.date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Amount & Action
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isPrivacy ? '****' : currencyFormatter.format(item.amount),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isProjected 
                              ? theme.textTheme.bodyMedium?.color?.withOpacity(0.7) 
                              : theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        if (isProjected)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: GestureDetector(
                              onTap: () async {
                                final updated = item.copyWith(status: TransactionStatus.realized);
                                Provider.of<TransactionService>(context, listen: false).updateTransaction(updated);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: color.withOpacity(0.5)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check, size: 12, color: color),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Confirmar",
                                      style: TextStyle(
                                        fontSize: 10, 
                                        fontWeight: FontWeight.bold,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getColor(ThemeData theme) {
    if (item.isIncome) {
      return theme.colorScheme.primary; 
    } else {
      return theme.colorScheme.error;
    }
  }
}

class TransactionCardShimmer extends StatelessWidget {
  const TransactionCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 24, backgroundColor: baseColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(width: 120, height: 16, color: baseColor, margin: const EdgeInsets.only(bottom: 8)),
                Container(width: 80, height: 12, color: baseColor),
              ],
            ),
          ),
          Container(width: 80, height: 20, color: baseColor),
        ],
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1200.ms, color: isDark ? Colors.white10 : Colors.black12);
  }
}
