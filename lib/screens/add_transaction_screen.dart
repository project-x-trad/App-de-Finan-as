import 'package:flutter/material.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/scan_service.dart';
import 'package:universal_html/html.dart' as html;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionItem? transactionToEdit;

  const AddTransactionScreen({super.key, this.transactionToEdit});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isIncome = false;
  bool _isProjected = false;
  bool _isPrivate = false;

  @override
  void initState() {
    super.initState();
    if (widget.transactionToEdit != null) {
      final item = widget.transactionToEdit!;
      _titleController.text = item.title;
      _amountController.text = item.amount.toString();
      _selectedDate = item.date;
      _isIncome = item.isIncome;
      _isProjected = item.isProjected;
    } else {
      _checkLocationContext();
    }
  }

  Future<void> _checkLocationContext() async {
    // Location disabled for Lite Version
  }

  bool _isScanning = false;

  void _scanReceipt() {
    print("Iniciando File Picker..."); // Debug Log
    
    // Web-Native File Input (No plugins required)
    final uploadInput = html.FileUploadInputElement();
    uploadInput.accept = 'image/*';
    
    // CRITICAL FIX: Append to DOM to ensure click works on all browsers/contexts
    html.document.body!.append(uploadInput);
    
    uploadInput.click();

    uploadInput.onChange.listen((e) async {
      final files = uploadInput.files;
      if (files!.length == 1) {
        final file = files[0];
        
        setState(() => _isScanning = true);
        
        try {
          // V78: Use Client-side Compression
          final base64Image = await ScanService.compressImage(file);
          
          final data = await ScanService.analyzeReceipt(base64Image);
          
          if (mounted) {
            setState(() {
              // Auto-fill fields
              if (data['amount'] != null) {
                _amountController.text = data['amount'].toString().replaceAll('.', ',');
              }
              if (data['title'] != null) {
                _titleController.text = data['title'].toString();
              }
              if (data['date'] != null) {
                final parsedDate = DateTime.tryParse(data['date']);
                if (parsedDate != null) _selectedDate = parsedDate;
              }
              
              _isIncome = false; // Receipts are defaults to expense
              _isScanning = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Comprovante lido com sucesso!', style: GoogleFonts.inter())),
            );
          }
        } catch (e) {
          if (mounted) {
             setState(() => _isScanning = false); // Stop loading
             debugPrint('Scan error: $e');
             ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Erro na análise: $e', style: GoogleFonts.inter())),
             );
          }
        }
      }
      uploadInput.remove(); // Cleanup DOM
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submitData() async {
    if (_formKey.currentState!.validate()) {
      final double? enteredAmount = double.tryParse(_amountController.text.replaceAll(',', '.'));
      
      if (enteredAmount == null || enteredAmount <= 0) {
        return;
      }

      final service = Provider.of<TransactionService>(context, listen: false);
      final theme = Theme.of(context);

      final auth = Provider.of<AuthService>(context, listen: false);
      final authorName = (auth.email != null && auth.email!.isNotEmpty) 
          ? auth.email![0].toUpperCase() 
          : 'U';

      try {
        if (widget.transactionToEdit != null) {
          final updatedItem = widget.transactionToEdit!.copyWith(
            title: _titleController.text,
            amount: enteredAmount,
            date: _selectedDate,
            type: _isIncome ? TransactionType.income : TransactionType.expense,
            status: _isProjected ? TransactionStatus.projected : TransactionStatus.realized,
            // V67 Updates
            isPrivate: _isPrivate,
            familyId: auth.householdId,
            authorName: authorName,
          );
          await service.updateTransaction(updatedItem);
        } else {
          final newItem = TransactionItem(
            id: const Uuid().v4(),
            userId: '', // Service overrides this
            title: _titleController.text,
            amount: enteredAmount,
            date: _selectedDate,
            type: _isIncome ? TransactionType.income : TransactionType.expense,
            status: _isProjected ? TransactionStatus.projected : TransactionStatus.realized,
            certaintyScore: _isProjected ? 0.7 : 1.0, 
            // V67 New Fields
            isPrivate: _isPrivate,
            familyId: auth.householdId,
            authorName: authorName,
          );
          await service.addTransaction(newItem);
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [theme.primaryColor, theme.colorScheme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.white), 
                    const SizedBox(width: 12),
                    Text(
                      "Transação salva com sucesso!", 
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)
                    )
                  ],
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.of(context).pop();
        }
      } catch (e) {
         if (mounted) {
           showDialog(
             context: context,
             builder: (ctx) => AlertDialog(
               title: const Text('⚠️ Falha Crítica'),
               content: Text('Não foi possível salvar a transação.\n\nDetalhes:\n$e'),
               actions: [
                 TextButton(
                   child: const Text('OK'), 
                   onPressed: () => Navigator.of(ctx).pop()
                 )
               ],
             ),
           );
         }
      }
    }
  }

  void _presentDatePicker() {
    showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    ).then((pickedDate) {
      if (pickedDate == null) {
        return;
      }
      setState(() {
        _selectedDate = pickedDate;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = _isIncome ? colorScheme.primary : colorScheme.error;
    final isEditing = widget.transactionToEdit != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Transação' : 'Nova Transação', style: TextStyle(fontFamily: 'RobotoMono', color: theme.textTheme.headlineSmall?.color)),
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.cardColor,
        iconTheme: IconThemeData(color: theme.iconTheme.color),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.camera_alt, color: colorScheme.primary),
            onPressed: _scanReceipt,
            tooltip: 'Escanear Cupom',
          ),
          IconButton(
            icon: Icon(Icons.check, color: colorScheme.primary),
            onPressed: _submitData,
          )
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Toggle Income/Expense
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isIncome = true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isIncome ? colorScheme.primary.withOpacity(0.2) : Colors.transparent,
                              border: Border.all(color: _isIncome ? colorScheme.primary : Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                'Receita',
                                style: TextStyle(
                                  color: _isIncome ? colorScheme.primary : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isIncome = false),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isIncome ? colorScheme.error.withOpacity(0.2) : Colors.transparent,
                              border: Border.all(color: !_isIncome ? colorScheme.error : Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                'Despesa',
                                style: TextStyle(
                                  color: !_isIncome ? colorScheme.error : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Scanner Card
                  GestureDetector(
                    onTap: _scanReceipt,
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _isScanning ? theme.primaryColor : Colors.grey.withOpacity(0.3),
                          width: _isScanning ? 2 : 1
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0,4))
                        ]
                      ),
                      child: Center(
                        child: _isScanning 
                        ? CircularProgressIndicator(color: theme.primaryColor)
                        : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt_rounded, size: 32, color: theme.primaryColor),
                            const SizedBox(height: 8),
                            Text(
                              "Escanear Comprovante",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: theme.textTheme.bodyLarge?.color?.withOpacity(0.7)
                              ),
                            ),
                            Text(
                              "Use IA para preencher",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Título', 
                      labelStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryColor)),
                    ),
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    validator: (val) => val!.isEmpty ? 'Insira um título' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _amountController,
                    decoration: InputDecoration(
                      labelText: 'Valor (R\$)',
                      labelStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: primaryColor)),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color),
                    validator: (val) => val!.isEmpty ? 'Insira um valor' : null,
                  ),
                  const SizedBox(height: 24),
                  
                  // Date Picker
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Data: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}',
                          style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color),
                        ),
                      ),
                      TextButton(
                        onPressed: _presentDatePicker,
                        child: Text('Selecionar Data', style: TextStyle(color: colorScheme.primary)),
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Projected Toggle
                  SwitchListTile(
                    title: Text('Transação Projetada?', style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
                    subtitle: const Text('Marque se for uma previsão futura', style: TextStyle(color: Colors.grey)),
                    value: _isProjected,
                    onChanged: (val) => setState(() => _isProjected = val),
                    activeColor: colorScheme.primary,
                  ),

                  // V67: Private Expense Toggle
                  SwitchListTile(
                    title: Text('Gasto Privado 🔒', style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
                    subtitle: const Text('Ocultar do parceiro (Modo Conjunto)', style: TextStyle(color: Colors.grey)),
                    value: _isPrivate,
                    onChanged: (val) => setState(() => _isPrivate = val),
                     activeColor: colorScheme.error, // Red to signal secrecy
                  ),
                  
                  const SizedBox(height: 32),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [theme.primaryColor, theme.colorScheme.secondary],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: theme.primaryColor.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))],
                    ),
                    child: ElevatedButton(
                      onPressed: _submitData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(isEditing ? 'Salvar Alterações' : 'Salvar Transação', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Loading Overlay
          if (_isScanning)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      "Analisando comprovante... 🤖",
                      style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold),
                    )
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
