import 'package:budgie/utils/repository.dart';

class BudgetPeriodInfo {
  final List<FixedCostLimit> fixedCostLimits;
  final List<CategoryLimit> categoryLimitCosts;
  final BudgetPeriod info;
  BudgetPeriodInfo({required this.info, required this.fixedCostLimits, required this.categoryLimitCosts});
}

class FixedCostLimit {
  final String name;
  final int limit;
  FixedCostLimit({required this.name, required this.limit});
}

class CategoryLimit {
  final int categoryBudgetLimitId;
  final String name;
  final int color;
  final int limit;
  final bool isArchived;
  CategoryLimit({
    required this.categoryBudgetLimitId,
    required this.name,
    required this.color,
    required this.limit,
    required this.isArchived,
  });
}
