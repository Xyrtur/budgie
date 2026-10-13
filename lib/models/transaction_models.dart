import 'package:budgie/utils/repository.dart';

class MonthTransactions {
  final int year;
  final int month;
  final List<CategoryTransactions> categories;
  final double totalMoneyWidth;
  final int totalExpenses;
  final int totalIncome;
  final int totalLimit;
  final List<FixedCost>? fixedCosts;
  // If fixed costs is null then user chose to not include fixed costs
  // If fixed costs is empty, then user chose to include it however none exist
  const MonthTransactions({
    required this.year,
    required this.month,
    required this.categories,
    required this.totalExpenses,
    required this.totalIncome,
    required this.totalLimit,
    required this.fixedCosts,
    required this.totalMoneyWidth,
  });
}

class CategoryTransactions {
  final Category category;
  final int total;
  final int limit;
  final List<Transaction> transactions;
  const CategoryTransactions({
    required this.category,
    required this.transactions,
    required this.total,
    required this.limit,
  });
}
