import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_animate/flutter_animate.dart';

class AssistantBubble extends StatelessWidget {
  final String message;
  final bool isListening;
  final String? transcript;
  final VoidCallback onClose;

  const AssistantBubble({
    super.key,
    required this.message,
    required this.onClose,
    this.isListening = false,
    this.transcript,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    return Positioned(
      bottom: 100,
      left: 16,
      right: 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isLight 
                ? Colors.white.withOpacity(0.9) 
                : Colors.grey[900]!.withOpacity(0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isLight ? Colors.grey[300]! : Colors.white.withOpacity(0.15),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.secondary,
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isListening ? Icons.hearing : Icons.psychology,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isListening ? 'Ouvindo...' : 'Onze AI',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onClose,
                      icon: Icon(
                        Icons.close,
                        size: 20,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Transcript (if listening)
                if (isListening && transcript != null && transcript!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.format_quote,
                          size: 16,
                          color: theme.colorScheme.primary.withOpacity(0.5),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '"$transcript"',
                            style: TextStyle(
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                
                if (isListening && transcript != null && transcript!.isNotEmpty)
                  const SizedBox(height: 12),
                
                // Message
                if (message.isNotEmpty)
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                
                // Listening indicator
                if (isListening && (transcript == null || transcript!.isEmpty))
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildDot(0, theme),
                      const SizedBox(width: 8),
                      _buildDot(1, theme),
                      const SizedBox(width: 8),
                      _buildDot(2, theme),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.3, end: 0),
    );
  }

  Widget _buildDot(int index, ThemeData theme) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        shape: BoxShape.circle,
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true))
     .scaleXY(delay: (index * 200).ms, duration: 600.ms, begin: 0.5, end: 1.0);
  }
}

/// Overlay simples para mostrar o assistente
class AssistantOverlay extends StatelessWidget {
  final bool isVisible;
  final bool isListening;
  final String message;
  final String? transcript;
  final VoidCallback onClose;

  const AssistantOverlay({
    super.key,
    required this.isVisible,
    required this.isListening,
    required this.message,
    required this.onClose,
    this.transcript,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();
    
    return Stack(
      children: [
        // Semi-transparent background
        GestureDetector(
          onTap: onClose,
          child: Container(
            color: Colors.black.withOpacity(0.3),
          ),
        ),
        // Bubble
        AssistantBubble(
          message: message,
          isListening: isListening,
          transcript: transcript,
          onClose: onClose,
        ),
      ],
    );
  }
}
