import 'dart:convert';

class CategoryRule {
  const CategoryRule({required this.keyword, required this.categoryId});

  final String keyword;
  final String categoryId;

  Map<String, String> toJson() => <String, String>{
    'keyword': keyword,
    'categoryId': categoryId,
  };

  static CategoryRule fromJson(Map<String, dynamic> json) => CategoryRule(
    keyword: (json['keyword'] as String?) ?? '',
    categoryId: (json['categoryId'] as String?) ?? '',
  );

  static List<CategoryRule> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(CategoryRule.fromJson)
          .where(
            (rule) =>
                rule.keyword.trim().isNotEmpty && rule.categoryId.isNotEmpty,
          )
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static String encodeList(List<CategoryRule> rules) =>
      jsonEncode(rules.map((rule) => rule.toJson()).toList());
}
