import 'package:flutter/foundation.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// CommunityService - Supabase PostgreSQL Implementation (Full API)
class CommunityService extends ChangeNotifier {
  AuthService? _authService;
  List<Suggestion> _suggestions = [];
  bool _isLoading = false;

  List<Suggestion> get suggestions => _suggestions;
  bool get isLoading => _isLoading;

  void updateAuth(AuthService auth) {
    _authService = auth;
    loadSuggestions();
  }

  /// Alias for loadSuggestions (backwards compat)
  Future<void> fetchSuggestions() => loadSuggestions();

  /// Load all suggestions
  Future<void> loadSuggestions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await SupabaseService.client
          .from('suggestions')
          .select()
          .order('votes', ascending: false);

      _suggestions = (response as List)
          .map((json) => Suggestion.fromSupabase(json))
          .toList();
      
      debugPrint('✅ Loaded ${_suggestions.length} suggestions');
    } catch (e) {
      debugPrint('❌ Load suggestions error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Add new suggestion
  Future<bool> addSuggestion(String title, String description) async {
    final userId = _authService?.userId;
    if (userId == null) return false;

    try {
      await SupabaseService.client.from('suggestions').insert({
        'user_id': userId,
        'title': title,
        'description': description,
        'voted_by': [userId],
      });

      await loadSuggestions();
      return true;
    } catch (e) {
      debugPrint('❌ Add suggestion error: $e');
      return false;
    }
  }

  /// Toggle vote for suggestion
  Future<bool> toggleVote(Suggestion suggestion, String userId) async {
    try {
      List<String> newVotedBy = List<String>.from(suggestion.votedBy);
      
      if (newVotedBy.contains(userId)) {
        newVotedBy.remove(userId);
      } else {
        newVotedBy.add(userId);
      }

      await SupabaseService.client
          .from('suggestions')
          .update({
            'votes': newVotedBy.length,
            'voted_by': newVotedBy,
          })
          .eq('id', suggestion.id);

      // Update local
      final index = _suggestions.indexWhere((s) => s.id == suggestion.id);
      if (index != -1) {
        _suggestions[index] = suggestion.copyWith(
          votes: newVotedBy.length,
          votedBy: newVotedBy,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      debugPrint('❌ Toggle vote error: $e');
      return false;
    }
  }

  /// Vote for suggestion (alias)
  Future<bool> voteSuggestion(String id) async {
    final userId = _authService?.userId;
    if (userId == null) return false;
    
    final suggestion = _suggestions.firstWhere(
      (s) => s.id == id,
      orElse: () => throw Exception('Suggestion not found'),
    );
    
    return toggleVote(suggestion, userId);
  }

  /// Update suggestion status (admin)
  Future<bool> updateStatus(Suggestion suggestion, String newStatus) async {
    try {
      await SupabaseService.client
          .from('suggestions')
          .update({'status': newStatus})
          .eq('id', suggestion.id);

      final index = _suggestions.indexWhere((s) => s.id == suggestion.id);
      if (index != -1) {
        _suggestions[index] = suggestion.copyWith(status: newStatus);
        notifyListeners();
      }

      return true;
    } catch (e) {
      debugPrint('❌ Update status error: $e');
      return false;
    }
  }

  /// Delete suggestion
  Future<bool> deleteSuggestion(Suggestion suggestion) async {
    try {
      await SupabaseService.client
          .from('suggestions')
          .delete()
          .eq('id', suggestion.id);

      _suggestions.removeWhere((s) => s.id == suggestion.id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Delete suggestion error: $e');
      return false;
    }
  }
}

/// Suggestion Model
class Suggestion {
  final String id;
  final String userId;
  final String title;
  final String description;
  final int votes;
  final String status;
  final List<String> votedBy;
  final DateTime createdAt;

  Suggestion({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.votes,
    required this.status,
    required this.votedBy,
    required this.createdAt,
  });

  factory Suggestion.fromSupabase(Map<String, dynamic> json) {
    return Suggestion(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      votes: json['votes'] ?? 0,
      status: json['status'] ?? 'pending',
      votedBy: List<String>.from(json['voted_by'] ?? []),
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  Suggestion copyWith({
    int? votes, 
    String? status,
    List<String>? votedBy,
  }) {
    return Suggestion(
      id: id,
      userId: userId,
      title: title,
      description: description,
      votes: votes ?? this.votes,
      status: status ?? this.status,
      votedBy: votedBy ?? this.votedBy,
      createdAt: createdAt,
    );
  }
}
