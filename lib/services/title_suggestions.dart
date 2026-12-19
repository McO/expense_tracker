import '../models/category.dart';
import '../models/transaction.dart';

/// One offer in the Add transaction title autocomplete: a title used before,
/// with the category it was last used with.
class TitleSuggestion {
  final String title;
  final Category category;

  const TitleSuggestion({required this.title, required this.category});
}

/// Suggestions for the title field, drawn from earlier transactions of one
/// account (cash-ledger-y6fbc).
///
/// - Only transactions of [accountId] count; transactions in
///   [excludedCategoryIds] (the ledger categories) never contribute.
/// - A title matches when it contains [query], case-insensitively. An empty
///   query matches every title.
/// - Titles are compared case-insensitively and each appears once, shown in
///   the spelling of its most recent use, with the category of that use.
/// - Ordered most recently used first, then by how often it was used.
List<TitleSuggestion> suggestTitles({
  required List<Transaction> history,
  required String accountId,
  required String query,
  Set<String> excludedCategoryIds = const {},
}) {
  final needle = query.trim().toLowerCase();
  final groups = <String, _TitleGroup>{};

  for (final t in history) {
    if (t.accountId != accountId) continue;
    if (excludedCategoryIds.contains(t.category.id)) continue;
    final title = t.title.trim();
    if (title.isEmpty) continue;

    final key = title.toLowerCase();
    final group = groups[key];
    if (group == null) {
      groups[key] = _TitleGroup(
        title: title,
        category: t.category,
        lastUsed: t.date,
        count: 1,
      );
    } else {
      group.count++;
      if (t.date.isAfter(group.lastUsed)) {
        group.title = title;
        group.category = t.category;
        group.lastUsed = t.date;
      }
    }
  }

  final matches = groups.entries
      .where((e) => e.key.contains(needle))
      .map((e) => e.value)
      .toList()
    ..sort((a, b) {
      final byRecency = b.lastUsed.compareTo(a.lastUsed);
      if (byRecency != 0) return byRecency;
      final byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });

  return [
    for (final g in matches) TitleSuggestion(title: g.title, category: g.category),
  ];
}

class _TitleGroup {
  String title;
  Category category;
  DateTime lastUsed;
  int count;

  _TitleGroup({
    required this.title,
    required this.category,
    required this.lastUsed,
    required this.count,
  });
}
