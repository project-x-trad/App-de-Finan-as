import 'package:flutter/foundation.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// TransactionService - Supabase PostgreSQL Implementation (Full API)
class TransactionService extends ChangeNotifier {
  AuthService? _authService;
  List<TransactionItem> _transactions = [];
  List<TransactionItem> _filteredTransactions = [];
  bool _isLoading = false;
  String? _lastError;
  bool _isJointView = false;
  String _searchQuery = '';

  // Getters
  List<TransactionItem> get transactions => _searchQuery.isEmpty 
      ? _transactions 
      : _filteredTransactions;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  bool get isJointView => _isJointView;

  // Balance Calculations
  double get currentBalance => balance;
  double get balance {
    double total = 0;
    for (final t in _transactions) {
      if (t.isIncome) {
        total += t.amount;
      } else {
        total -= t.amount;
      }
    }
    return total;
  }

  double get totalIncome => _transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpenses => _transactions
      .where((t) => !t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);
  
  double get totalExpense => totalExpenses;

  // Couple Mode Calculations
  double get userExpenseAmount {
    final userId = _authService?.userId;
    if (userId == null) return 0;
    return _transactions
        .where((t) => !t.isIncome && t.userId == userId)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get partnerExpenseAmount {
    final userId = _authService?.userId;
    if (userId == null) return 0;
    return _transactions
        .where((t) => !t.isIncome && t.userId != userId)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  void updateAuth(AuthService auth) {
    _authService = auth;
    if (auth.isAuthenticated) {
      loadTransactions();
    }
  }

  void toggleJointView() {
    _isJointView = !_isJointView;
    notifyListeners();
  }

  void search(String query) {
    _searchQuery = query.toLowerCase();
    if (_searchQuery.isEmpty) {
      _filteredTransactions = [];
    } else {
      _filteredTransactions = _transactions
          .where((t) => t.title.toLowerCase().contains(_searchQuery))
          .toList();
    }
    notifyListeners();
  }

  /// Load all transactions for current user
  Future<void> loadTransactions() async {
    final userId = _authService?.userId;
    if (userId == null || userId == 'guest_local') {
      _transactions = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final response = await SupabaseService.client
          .from('transactions')
          .select()
          .eq('user_id', userId)
          .order('date', ascending: false);

      _transactions = (response as List)
          .map((json) => _fromSupabase(json))
          .toList();
      
      debugPrint('✅ Loaded ${_transactions.length} transactions');
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Load transactions error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  TransactionItem _fromSupabase(Map<String, dynamic> json) {
    return TransactionItem(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      title: json['title'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      type: (json['is_income'] ?? false) ? TransactionType.income : TransactionType.expense,
      status: TransactionStatus.realized,
      familyId: json['family_id'],
      isPrivate: json['is_private'] ?? false,
      authorName: json['author_name'] ?? 'U',
    );
  }

  Map<String, dynamic> _toSupabase(TransactionItem t, String userId) {
    return {
      if (t.id.isNotEmpty && !t.id.startsWith('local_')) 'id': t.id,
      'user_id': userId,
      'title': t.title,
      'amount': t.amount,
      'date': t.date.toIso8601String().split('T').first,
      'is_income': t.isIncome,
      'family_id': t.familyId,
      'is_private': t.isPrivate,
      'author_name': t.authorName,
    };
  }

  /// Add new transaction
  Future<bool> addTransaction(TransactionItem transaction) async {
    final userId = _authService?.userId;
    if (userId == null || userId == 'guest_local') {
      // Guest mode: local only
      _transactions.insert(0, transaction);
      _authService?.incrementGuestTransactions();
      notifyListeners();
      return true;
    }

    try {
      final data = _toSupabase(transaction, userId);
      
      final response = await SupabaseService.client
          .from('transactions')
          .insert(data)
          .select()
          .single();

      final newTransaction = _fromSupabase(response);
      _transactions.insert(0, newTransaction);
      notifyListeners();
      
      debugPrint('✅ Transaction added: ${newTransaction.id}');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Add transaction error: $e');
      return false;
    }
  }

  /// Update existing transaction
  Future<bool> updateTransaction(TransactionItem transaction) async {
    final userId = _authService?.userId;
    if (userId == null) return false;

    try {
      await SupabaseService.client
          .from('transactions')
          .update(_toSupabase(transaction, userId))
          .eq('id', transaction.id);

      final index = _transactions.indexWhere((t) => t.id == transaction.id);
      if (index != -1) {
        _transactions[index] = transaction;
        notifyListeners();
      }
      
      debugPrint('✅ Transaction updated: ${transaction.id}');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Update transaction error: $e');
      return false;
    }
  }

  /// Delete transaction
  Future<bool> deleteTransaction(String id) async {
    try {
      await SupabaseService.client
          .from('transactions')
          .delete()
          .eq('id', id);

      _transactions.removeWhere((t) => t.id == id);
      notifyListeners();
      
      debugPrint('✅ Transaction deleted: $id');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Delete transaction error: $e');
      return false;
    }
  }

  /// Get transactions for date range
  List<TransactionItem> getTransactionsForRange(DateTime start, DateTime end) {
    return _transactions.where((t) {
      return t.date.isAfter(start.subtract(const Duration(days: 1))) && 
             t.date.isBefore(end.add(const Duration(days: 1)));
    }).toList();
  }

  /// Clear all local data
  void clear() {
    _transactions = [];
    notifyListeners();
  }
}
