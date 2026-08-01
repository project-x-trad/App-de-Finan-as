import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:forecast_app/services/ai_service.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/theme_provider.dart';

class AiChatSheet extends StatefulWidget {
  const AiChatSheet({super.key});

  @override
  State<AiChatSheet> createState() => _AiChatSheetState();
}

class _AiChatSheetState extends State<AiChatSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, String>> _messages = []; // {'role': 'user'|'model', 'text': String}
  bool _isLoading = false;
  late AiService _aiService;

  @override
  void initState() {
    super.initState();
    _aiService = AiService();
    // Mensagem inicial automática
    _sendInitialGreeting();
  }

  Future<void> _sendInitialGreeting() async {
    setState(() {
      _messages.add({'role': 'model', 'text': 'Conectando ao cérebro financeiro...'});
      _isLoading = true;
    });

    try {
      final transactionService = Provider.of<TransactionService>(context, listen: false);
      final balance = transactionService.currentBalance;
      final income = transactionService.totalIncome;
      final expense = transactionService.totalExpense;

      // Construir contexto
      final contextData = _aiService.buildFinancialContext(
        balance: balance,
        income: income,
        expense: expense,
      );

      // Pedir ao Gemini uma saudação inicial baseada no saldo
      final response = await _aiService.askGemini(
        'Faça uma análise ULTRA-BREVE (máx 2 frases) do meu saldo atual e sugira uma ação.',
        context: contextData,
      );

      if (mounted) {
        setState(() {
          _messages.removeLast(); // Remove "Conectando..."
          _messages.add({'role': 'model', 'text': response});
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.last['text'] = 'Erro ao conectar: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final transactionService = Provider.of<TransactionService>(context, listen: false);
      final contextData = _aiService.buildFinancialContext(
        balance: transactionService.currentBalance,
        income: transactionService.totalIncome,
        expense: transactionService.totalExpense,
      );

      final response = await _aiService.askGemini(text, context: contextData);

      if (mounted) {
        setState(() {
          _messages.add({'role': 'model', 'text': response});
          _isLoading = false;
        });
        _scrollToBottom();
      }
      HapticFeedback.lightImpact();
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({'role': 'model', 'text': 'Erro: $e'});
          _isLoading = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: 300.ms,
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Tema Dark Glass sempre ativo para o Chat ou adaptativo (o usuário pediu Dark Glass)
    // Vamos forçar um look dark premium mesmo no light mode, ou adaptar?
    // O pedido diz "VISUAL (DARK GLASS THEME)" especificamente.
    // Vamos construir um container com gradiente escuro fixo.

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 30, offset: Offset(0, -10))
        ],
      ),
      child: Stack(
        children: [
          // Efeito de Glow no Topo
          Positioned(
            top: -100,
            left: MediaQuery.of(context).size.width / 2 - 100,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6A11CB).withOpacity(0.3),
              ),
            ).animate().blur(begin: const Offset(50, 50), end: const Offset(80, 80)),
          ),

          Column(
            children: [
              // Header Transparente
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: const Color(0xFF6A11CB), size: 24)
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scale(duration: 2000.ms, begin: const Offset(1, 1), end: const Offset(1.2, 1.2))
                        .fadeIn(),
                    const SizedBox(width: 12),
                    Text(
                      'Onze AI', 
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold, 
                        fontSize: 20,
                        color: Colors.white,
                        letterSpacing: 1.0,
                      )
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70), 
                      onPressed: () => Navigator.pop(context)
                    ),
                  ],
                ),
              ),

              // Chat List
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(20),
                  itemCount: _messages.length + (_isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Center(
                          child: SizedBox(
                            width: 20, 
                            height: 20, 
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withOpacity(0.5))
                          )
                        ),
                      );
                    }

                    final msg = _messages[index];
                    final isUser = msg['role'] == 'user';
                    
                    return Align(
                      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                        decoration: BoxDecoration(
                          // User: Gradient Roxo/Azul
                          // AI: Glass White
                          gradient: isUser 
                              ? const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)])
                              : null,
                          color: isUser 
                              ? null 
                              : Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isUser ? 20 : 4),
                            bottomRight: Radius.circular(isUser ? 4 : 20),
                          ),
                          border: isUser 
                              ? null 
                              : Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        child: Text(
                          msg['text']!,
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(isUser ? 1 : 0.9),
                            fontSize: 15,
                            height: 1.4,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ).animate().fadeIn().slideY(begin: 0.1, end: 0, duration: 300.ms);
                  },
                ),
              ),

              // Input Area Floating
              Padding(
                padding: EdgeInsets.only(
                  left: 20, 
                  right: 20, 
                  top: 10, 
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF6A11CB).withOpacity(0.1), blurRadius: 15)
                    ]
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          style: GoogleFonts.inter(color: Colors.white),
                          cursorColor: const Color(0xFF6A11CB),
                          decoration: InputDecoration(
                            hintText: 'Digite sua dúvida financeira...',
                            hintStyle: GoogleFonts.inter(color: Colors.white38),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)]),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
                            onPressed: _sendMessage,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
