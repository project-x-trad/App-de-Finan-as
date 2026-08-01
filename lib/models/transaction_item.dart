enum TransactionType { income, expense }
enum TransactionStatus { realized, projected }

class TransactionItem {
  final String id;
  final String userId;
  final String title;
  final double amount;
  final DateTime date;
  final TransactionType type;
  final TransactionStatus status;
  final double certaintyScore;
  // V67: Couple Suite Fields
  final String? familyId;
  final bool isPrivate;
  final String authorName;

  TransactionItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.status,
    this.certaintyScore = 1.0,
    this.familyId,
    this.isPrivate = false,
    this.authorName = 'U',
  });

  // Backward compatibility getters
  bool get isIncome => type == TransactionType.income;
  bool get isProjected => status == TransactionStatus.projected;

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      id: json['id'],
      userId: json['userId'] ?? '',
      title: json['title'],
      amount: json['amount'],
      date: DateTime.parse(json['date']),
      type: TransactionType.values.firstWhere((e) => e.toString() == json['type'], orElse: () => json['isIncome'] == true ? TransactionType.income : TransactionType.expense),
      status: TransactionStatus.values.firstWhere((e) => e.toString() == json['status'], orElse: () => json['isProjected'] == true ? TransactionStatus.projected : TransactionStatus.realized),
      certaintyScore: json['certaintyScore'] ?? 1.0,
      familyId: json['familyId'],
      isPrivate: json['isPrivate'] ?? false,
      authorName: json['authorName'] ?? 'U',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'type': type.toString(),
      'status': status.toString(),
      'certaintyScore': certaintyScore,
      'familyId': familyId,
      'isPrivate': isPrivate,
      'authorName': authorName,
    };
  }
  
  TransactionItem copyWith({
    String? id,
    String? userId,
    String? title,
    double? amount,
    DateTime? date,
    TransactionType? type,
    TransactionStatus? status,
    double? certaintyScore,
    String? familyId,
    bool? isPrivate,
    String? authorName,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      type: type ?? this.type,
      status: status ?? this.status,
      certaintyScore: certaintyScore ?? this.certaintyScore,
      familyId: familyId ?? this.familyId,
      isPrivate: isPrivate ?? this.isPrivate,
      authorName: authorName ?? this.authorName,
    );
  }
}
