import 'dart:io';

import 'package:budgie/models/budget_period_models.dart';
import 'package:budgie/models/expense_plan_models.dart';
import 'package:budgie/models/graph_totals.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/utils/datetime_ext.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide Column, Table;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

part 'repository.g.dart';
part 'tables.dart';

@DriftDatabase(
  tables: [
    Transactions,
    Categories,
    FixedCosts,
    BudgetPeriods,
    CategoryBudgetLimits,
    Plans,
    PlanEntries,
    PlanEntryColors,
    AccountBalances,
    AppSettings,
  ],
)
class BudgieDatabase extends _$BudgieDatabase {
  BudgieDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'budgie',
      native: DriftNativeOptions(
        databasePath: () async {
          final dir = await getApplicationSupportDirectory();
          return '${dir.path}/budgie.db';
        },
      ),
    );
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(categories).insert(
        CategoriesCompanion.insert(name: 'Other Expenses', position: 0, color: Colors.grey.toARGB32(), isExpense: true),
      );
      await into(categories).insert(
        CategoriesCompanion.insert(name: 'Other Incomes', position: 0, color: Colors.grey.toARGB32(), isExpense: false),
      );
      await into(appSettings).insert(
        const AppSettingsCompanion(
          id: Value(1),
          includeFixedCosts: Value(false),
          warmModeToggled: Value(false),
          showSavingsToggled: Value(false),
        ),
      );
    },
  );

  Future<DateTime?> getFirstTxnDate() async =>
      (await (select(transactions)
                ..orderBy([(t) => OrderingTerm.asc(t.date), (t) => OrderingTerm.asc(t.id)])
                ..limit(1))
              .getSingleOrNull())
          ?.date;
  Future<DateTime?> getLastTxnDate() async =>
      (await (select(transactions)
                ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)])
                ..limit(1))
              .getSingleOrNull())
          ?.date;

  // Get all transactions within current year > sort according to month and their category
  // sort it all into one big List<MonthTransactions> for the spending overview bloc

  Future<List<MonthTransactions>> fetchTransactionsForYear(int year) async {
    DateTime yearStart = DateTime(year, 1, 1);
    DateTime nextYearStart = DateTime(year + 1, 1, 1);

    final bool includeFixedCosts = (await select(appSettings).getSingle()).includeFixedCosts;

    final query = select(transactions).join([innerJoin(categories, categories.id.equalsExp(transactions.categoryId))])
      ..where(transactions.date.isBiggerOrEqualValue(yearStart) & transactions.date.isSmallerThanValue(nextYearStart));

    final rows = await query.get();
    // Group transactions by year, month, and category.
    final grouped = <int, Map<int, List<Transaction>>>{};
    final categoryById = <int, Category>{};

    for (final row in rows) {
      final transaction = row.readTable(transactions);
      final category = row.readTable(categories);
      final monthKey = transaction.date.month;
      grouped.putIfAbsent(monthKey, () => {}).putIfAbsent(transaction.categoryId, () => []).add(transaction);
      categoryById[category.id] = category;
    }

    // Load all budget periods that overlap the requested year.
    final budgetPeriods =
        await (select(this.budgetPeriods)..where(
              (period) =>
                  period.startDate.isSmallerThanValue(nextYearStart) & period.endDate.isBiggerThanValue(yearStart),
            ))
            .get();

    // Load all category limits that coincide with loaded budget periods
    final limitRows = await (select(
      categoryBudgetLimits,
    )..where((row) => row.planningPeriodId.isIn(budgetPeriods.map((period) => period.id).toList()))).get();
    final categoryLimits = <(int, int), int>{
      for (final limit in limitRows) (limit.planningPeriodId, limit.categoryId): limit.amount,
    };

    final limitCategoryIds = limitRows.map((limit) => limit.categoryId).toSet();

    final limitCategories = await (select(categories)..where((category) => category.id.isIn(limitCategoryIds))).get();
    for (final category in limitCategories) {
      categoryById[category.id] = category;
    }

    List<FixedCost> fixedCostRows = [];

    if (includeFixedCosts) {
      fixedCostRows = await (select(
        fixedCosts,
      )..where((row) => row.planningPeriodId.isIn(budgetPeriods.map((period) => period.id).toList()))).get();
    }

    final result = <MonthTransactions>[];
    for (var month = 1; month <= 12; month++) {
      final int? periodID = getBudgetPeriodIDForMonth(monthYear: DateTime(year, month), periodList: budgetPeriods);

      final transactionsByCategory = grouped[month];
      final categoryGroups = <CategoryTransactions>[];
      final addedCategoryIds = <int>{};

      int totalExpenses = 0;
      int totalLimit = 0;
      int totalIncome = 0;
      double totalMoneyWidth = 0;
      for (MapEntry<int, List<Transaction>> entry in transactionsByCategory?.entries ?? []) {
        final categoryId = entry.key;
        final categoryTransactions = entry.value;
        final category = categoryById[categoryId]!;
        int total = 0;
        bool isExpense = categoryById[categoryId]!.isExpense;
        for (final transaction in categoryTransactions) {
          total += transaction.value;
          if (isExpense) {
            totalExpenses += transaction.value;
          } else {
            totalIncome += transaction.value;
          }
        }

        final categoryLimit = categoryLimits[(periodID, categoryId)] ?? 0;

        if (isExpense) {
          totalMoneyWidth += total > categoryLimit ? total : categoryLimit;
        }

        categoryGroups.add(
          CategoryTransactions(
            category: category,
            transactions: categoryTransactions,
            total: total,
            limit: categoryLimit,
          ),
        );
        addedCategoryIds.add(categoryId);
        totalLimit += categoryLimit;
      }

      // Add categories with no transactions
      for (final entry in categoryLimits.entries) {
        final (limitPeriodId, categoryId) = entry.key;
        if (limitPeriodId != periodID || addedCategoryIds.contains(categoryId) || entry.value == 0) {
          continue;
        }
        final category = categoryById[categoryId]!;
        categoryGroups.add(
          CategoryTransactions(category: category, transactions: <Transaction>[], total: 0, limit: entry.value),
        );
        addedCategoryIds.add(categoryId);
        totalLimit += entry.value;
        if (category.isExpense) {
          totalMoneyWidth += entry.value;
        }
      }

      List<FixedCost>? fixedCostsForMonth;
      if (includeFixedCosts) {
        fixedCostsForMonth = [];
        for (final cost in fixedCostRows) {
          if (cost.planningPeriodId == periodID) {
            totalExpenses += cost.amount;
            totalLimit += cost.amount;
            totalMoneyWidth += cost.amount;
            fixedCostsForMonth.add(cost);
          }
        }
      }

      result.add(
        MonthTransactions(
          year: year,
          month: month,
          categories: List.unmodifiable(categoryGroups),
          totalExpenses: totalExpenses,
          totalIncome: totalIncome,
          totalLimit: totalLimit,
          fixedCosts: fixedCostsForMonth,
          totalMoneyWidth: totalMoneyWidth,
        ),
      );
    }
    return result;
  }

  int? getBudgetPeriodIDForMonth({required DateTime monthYear, required List<BudgetPeriod> periodList}) {
    int? shortestPeriodIndex;
    if (periodList.isEmpty) return null;
    for (int i = 0; i < periodList.length; i++) {
      if (monthYear.isWithinPeriod(period: periodList[i])) {
        if (shortestPeriodIndex == null) {
          shortestPeriodIndex = i;
        } else if ((periodList[shortestPeriodIndex].endDate)
                .difference(periodList[shortestPeriodIndex].startDate)
                .inDays >
            (periodList[i].endDate).difference(periodList[i].startDate).inDays) {
          shortestPeriodIndex = i;
        }
      }
    }
    if (shortestPeriodIndex == null) return null;

    return periodList[shortestPeriodIndex].id;
  }

  Future<BudgetPeriod?> getBudgetPeriodForToday() async {
    final now = DateTime.now();
    final periods = await (select(
      budgetPeriods,
    )..where((p) => p.startDate.isSmallerOrEqualValue(now) & p.endDate.isBiggerOrEqualValue(now))).get();
    return periods.firstOrNull;
  }

  // Given years selected, provide List<YearTotals>
  Future<Map<int, YearTotals>> fetchTransactionsForGraphview({required List<int> yearsSelected}) async {
    // if (yearsSelected.isEmpty) return [];
    final result = <int, YearTotals>{};
    final total = transactions.value.sum();

    for (final year in yearsSelected) {
      result[year] = YearTotals(year: year, categoryTotals: {}, totalExpenses: List.filled(12, 0));
    }

    final rows =
        await (selectOnly(transactions).join([innerJoin(categories, categories.id.equalsExp(transactions.categoryId))])
              ..addColumns([transactions.date, categories.id, categories.name, categories.color, total])
              ..where(transactions.date.year.isIn(yearsSelected) & categories.isExpense.equals(true))
              ..groupBy([transactions.date, categories.id])
              ..orderBy([OrderingTerm.asc(transactions.date)]))
            .get();

    for (final row in rows) {
      final year = row.read(transactions.date)!.year;
      final month = row.read(transactions.date)!.month;
      final categoryId = row.read(categories.id)!;
      final categoryTotal = row.read(total)!;

      final categoryTotals = result[year]!.categoryTotals.putIfAbsent(
        categoryId,
        () => CategoryTotals(
          name: row.read(categories.name)!,
          color: row.read(categories.color)!,
          monthTotals: List.filled(12, 0),
        ),
      );

      categoryTotals.monthTotals[month - 1] = categoryTotal;
      result[year]!.totalExpenses[month - 1] += categoryTotal;
    }

    List<Category> allCategoriesList = await (select(categories)..where((row) => row.isExpense)).get();
    for (final year in result.keys) {
      for (final category in allCategoriesList) {
        result[year]!.categoryTotals.putIfAbsent(
          category.id,
          () => CategoryTotals(name: category.name, color: category.color, monthTotals: List.filled(12, 0)),
        );
      }
    }

    return result;
  }

  // Add transaction
  // Returns true if an expense account is toggled
  Future<bool> addEditTransaction(TransactionsCompanion txn) async {
    return transaction(() async {
      if (!txn.id.present) {
        await into(transactions).insert(txn);

        // Take from expense toggled account if one is toggled
        AccountBalance? account = await (select(
          accountBalances,
        )..where((account) => account.isExpenseAccount.equals(true))).getSingleOrNull();
        if (account != null) {
          final isExpense = (await (select(
            categories,
          )..where((c) => c.id.equals(txn.categoryId.value))).getSingle()).isExpense;
          await (update(accountBalances)..where((c) => c.id.equals(account.id))).write(
            account.copyWith(total: account.total + (isExpense ? -1 : 1) * txn.value.value),
          );
        }
        return account != null;
      } else {
        // Update expense toggled account if one is toggled
        AccountBalance? account = await (select(
          accountBalances,
        )..where((account) => account.isExpenseAccount.equals(true))).getSingleOrNull();

        if (account != null) {
          final oldTxn = (await (select(transactions)..where((c) => c.id.equals(txn.id.value))).getSingle());
          final oldTxnIsExpense = (await (select(
            categories,
          )..where((c) => c.id.equals(txn.categoryId.value))).getSingle()).isExpense;

          final isExpense = (await (select(
            categories,
          )..where((c) => c.id.equals(txn.categoryId.value))).getSingle()).isExpense;
          final newTotal =
              account.total + (oldTxnIsExpense ? 1 : -1) * oldTxn.value + (isExpense ? -1 : 1) * txn.value.value;
          await (update(
            accountBalances,
          )..where((c) => c.id.equals(account.id))).write(account.copyWith(total: newTotal));
        }

        // Update txn in transactions table
        await (update(transactions)..where((c) => c.id.equals(txn.id.value))).write(txn);

        return account != null;
      }
    });
  }

  // Delete transaction
  Future<int> deleteTransaction(int id) {
    return (delete(transactions)..where((row) => row.id.equals(id))).go();
  }

  // Provide List<Plan> for expense planning page
  Future<List<Plan>> fetchAllPlans() {
    return (select(plans)..orderBy([(t) => OrderingTerm(expression: t.startDate, mode: OrderingMode.desc)])).get();
  }

  // Provide ExpensePlan with all entries onSelect
  Future<ExpensePlan> fetchExpensePlan(int id) async {
    final selectedPlan = await (select(plans)..where((row) => row.id.equals(id))).getSingle();
    final rows =
        await (select(
                planEntries,
              ).join([leftOuterJoin(planEntryColors, planEntryColors.entryId.equalsExp(planEntries.id))])
              ..where(planEntries.planId.equals(id))
              ..orderBy([OrderingTerm(expression: planEntries.position)]))
            .get();

    final selectedEntries = <int, ExpensePlanEntry>{};
    for (final row in rows) {
      // Creates a row per color, so if an entry appears multiple times due to having multiple colors, putIfAbsent
      final entry = row.readTable(planEntries);
      final color = row.readTableOrNull(planEntryColors);
      final result = selectedEntries.putIfAbsent(entry.id, () => ExpensePlanEntry(entry: entry, colors: <int>[]));
      if (color != null) {
        result.colors.add(color.color);
      }
    }

    return ExpensePlan(
      planId: selectedPlan.id,
      name: selectedPlan.name,
      startDate: selectedPlan.startDate,
      endDate: selectedPlan.endDate,
      planEntries: selectedEntries.values.toList(),
    );
  }

  // Add Expense plan
  Future<int> addEditPlan(PlansCompanion plan) async {
    if (!plan.id.present) {
      return await into(plans).insert(plan);
    } else {
      return await (update(plans)..where((c) => c.id.equals(plan.id.value))).write(plan);
    }
  }

  // Delete Expense plan
  Future<int> deletePlan(int id) {
    return (delete(plans)..where((row) => row.id.equals(id))).go();
  }

  // Add PlanEntry
  Future<int> addPlanEntry(PlanEntriesCompanion planEntry, bool toEndOfList) {
    if (toEndOfList) {
      return into(planEntries).insert(planEntry);
    } else {
      return transaction(() async {
        await (update(planEntries)..where(
              (e) =>
                  e.planId.equals(planEntry.planId.value) & e.position.isBiggerOrEqualValue(planEntry.position.value),
            ))
            .write(PlanEntriesCompanion.custom(position: planEntries.position + const Constant(1)));
        return into(planEntries).insert(planEntry);
      });
    }
  }

  Future<bool> editPlanEntry(PlanEntry planEntry) {
    return update(planEntries).replace(planEntry);
  }

  // Reorder plan entries
  Future<void> reorderPlanEntries(List<PlanEntry> updatedList) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(planEntries, updatedList);
    });
  }

  // Delete PlanEntry
  Future<int> deletePlanEntry(int id) {
    return (delete(planEntries)..where((row) => row.id.equals(id))).go();
  }

  Future<List<int>> fetchEntryColorsForPlan(int planId) {
    final query = selectOnly(planEntryColors)
      ..addColumns([planEntryColors.color])
      ..join([innerJoin(planEntries, planEntries.id.equalsExp(planEntryColors.entryId))])
      ..where(planEntries.planId.equals(planId))
      ..groupBy([planEntryColors.color]);

    return query.map((row) => row.read(planEntryColors.color)!).get();
  }

  Future<void> editEntryColorsRecalculateTotals(int planId, int entryId, List<int> newEntryColors) {
    // transaction() ensures this method cannot partially fail. if colors get edited successfully and totals get recalculated then success.
    // if one part fails, everything fails
    return transaction(() async {
      // Remove all old colors for entry
      await (delete(planEntryColors)..where((c) => c.entryId.equals(entryId))).go();

      // Insert new colors for entry
      for (final color in newEntryColors) {
        await into(planEntryColors).insert(PlanEntryColorsCompanion.insert(entryId: entryId, color: color));
      }

      // Recalculate totals
      await customStatement(
        '''      
        UPDATE plan_entries AS total      
        SET amount = COALESCE((        
          SELECT SUM(entry.amount)        
          FROM plan_entries AS entry        
          WHERE entry.plan_id = total.plan_id          
            AND entry.record_type = ?          
            AND entry.position < total.position
            AND EXISTS ( 
              SELECT 1  
              FROM plan_entry_colors AS total_color  
              WHERE total_color.entry_id = total.id
            )
            AND NOT EXISTS (            
              SELECT 1            
              FROM plan_entry_colors AS total_color            
              WHERE total_color.entry_id = total.id              
                AND NOT EXISTS (                
                  SELECT 1               
                  FROM plan_entry_colors AS entry_color                
                  WHERE entry_color.entry_id = entry.id                  
                    AND entry_color.color = total_color.color              
                )         
            )      
        ), 0)      
        WHERE total.plan_id = ?       
        AND total.record_type = ?    
        ''',
        [RecordType.entry.index, planId, RecordType.sectionTotal.index],
      );
    });
  }

  // Fetch all budget periods
  Future<List<BudgetPeriod>> fetchAllBudgetPeriods() {
    return (select(budgetPeriods)..orderBy([(t) => OrderingTerm.asc(t.startDate)])).get();
  }

  // Add budget period
  Future<void> addEditBudgetPeriod(BudgetPeriodsCompanion budgetPeriod) async {
    if (!budgetPeriod.id.present) {
      await transaction(() async {
        final periodId = await into(budgetPeriods).insert(budgetPeriod);
        final periodIdExpr = Constant<int>(periodId);
        const zeroExpr = Constant<int>(0);
        final query = selectOnly(categories)
          ..addColumns([categories.id, periodIdExpr, zeroExpr])
          ..where(categories.isExpense.equals(true));
        await into(categoryBudgetLimits).insertFromSelect(
          query,
          columns: {
            categoryBudgetLimits.categoryId: categories.id,
            categoryBudgetLimits.planningPeriodId: periodIdExpr,
            categoryBudgetLimits.amount: zeroExpr,
          },
        );
      });
    } else {
      await (update(budgetPeriods)..where((c) => c.id.equals(budgetPeriod.id.value))).write(budgetPeriod);
    }
  }

  // Delete budget period
  Future<int> deleteBudgetPeriod(int id) {
    return (delete(budgetPeriods)..where((row) => row.id.equals(id))).go();
  }

  // Get budget period info
  Future<BudgetPeriodInfo> getBudgetPeriodInfo(int periodId) {
    return transaction(() async {
      final period = await (select(budgetPeriods)..where((p) => p.id.equals(periodId))).getSingleOrNull();

      final fixedCostRows = await (select(fixedCosts)..where((c) => c.planningPeriodId.equals(periodId))).get();

      final categoryRows =
          await (select(
                  categoryBudgetLimits,
                ).join([innerJoin(categories, categories.id.equalsExp(categoryBudgetLimits.categoryId))])
                ..where(categoryBudgetLimits.planningPeriodId.equals(periodId))
                ..orderBy([OrderingTerm.asc(categories.position)]))
              .get();

      return BudgetPeriodInfo(
        info: period!,
        fixedCostLimits: fixedCostRows.map((row) => FixedCostLimit(name: row.name, limit: row.amount)).toList(),
        categoryLimitCosts: categoryRows.map((row) {
          final limit = row.readTable(categoryBudgetLimits);
          final category = row.readTable(categories);
          return CategoryLimit(
            categoryBudgetLimitId: limit.id,
            name: category.name,
            isArchived: category.isArchived,
            color: category.color,
            limit: limit.amount,
          );
        }).toList(),
      );
    });
  }

  // Update fixed costs
  Future<void> updateFixedCosts(int periodId, List<FixedCostLimit> limits) async {
    await transaction(() async {
      await (delete(fixedCosts)..where((cost) => cost.planningPeriodId.equals(periodId))).go();
      if (limits.isEmpty) return;
      await batch((batch) {
        batch.insertAll(
          fixedCosts,
          limits
              .map(
                (item) => FixedCostsCompanion.insert(name: item.name, planningPeriodId: periodId, amount: item.limit),
              )
              .toList(),
        );
      });
    });
  }

  // Delete Fixed Cost
  Future<int> deleteFixedCost(int id) {
    return (delete(fixedCosts)..where((row) => row.id.equals(id))).go();
  }

  // Update category limits for selected period
  Future<void> updateCategoryLimits(List<CategoryLimit> updatedList) async {
    await transaction(() async {
      for (final item in updatedList) {
        await (update(categoryBudgetLimits)..where((row) => row.id.equals(item.categoryBudgetLimitId))).write(
          CategoryBudgetLimitsCompanion(amount: Value(item.limit)),
        );
      }
    });
  }

  // Fetch list of categories
  Future<List<Category>> fetchCategories() {
    return (select(categories)..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
  }

  // Add / Edit category
  // Also handles archiving categories
  Future<void> addEditCategory(CategoriesCompanion category) async {
    int? position;
    if (category.id.present) {
      final row = await (select(categories)..where((t) => t.id.equals(category.id.value))).getSingle();
      position = row.position;
    }

    await transaction(() async {
      if (!category.id.present || (category.isArchived.present && category.isArchived.value)) {
        // If new category, shift positions down (+1), if archiving, shift up (-1)

        await (update(categories)..where(
              (c) => c.position.isBiggerThanValue(category.position.present ? category.position.value : position!),
            ))
            .write(CategoriesCompanion.custom(position: categories.position + Constant(!category.id.present ? 1 : -1)));

        if (category.isArchived.present ? category.isArchived.value : false) {
          // Update position of the newly archived category to be the last one
          final maxPositionExpr = categories.position.max();
          final row = await (selectOnly(categories)..addColumns([maxPositionExpr])).getSingle();
          final lastPosition = (row.read(maxPositionExpr))! + 1;
          await (update(
            categories,
          )..where((c) => c.id.equals(category.id.value))).write(CategoriesCompanion(position: Value(lastPosition)));
        }
      }
      // If unarchiving
      if (category.id.present && category.isArchived.present && !category.isArchived.value) {
        final maxPosition = categories.position.max();
        final row =
            await (selectOnly(categories)
                  ..addColumns([maxPosition])
                  ..where(categories.isExpense..equals(category.isExpense.value)))
                .getSingle();
        final lastPosition = row.read(maxPosition);
        // Shift everything down 1
        await (update(categories)..where((c) => c.position.isBiggerThanValue(lastPosition!))).write(
          CategoriesCompanion.custom(position: categories.position + const Constant(1)),
        );
        // Change the unarchived categories position to be the last one in its group
        await (update(
          categories,
        )..where((c) => c.id.equals(category.id.value))).write(CategoriesCompanion(position: Value(lastPosition! + 1)));
      }

      if (!category.id.present) {
        if (!category.isExpense.value) {
          await into(categories).insert(category);
        } else {
          await transaction(() async {
            final categoryId = await into(categories).insert(category);
            final categoryIdExpr = Constant<int>(categoryId);
            const zeroExpr = Constant<int>(0);
            final query = selectOnly(budgetPeriods)..addColumns([budgetPeriods.id, categoryIdExpr, zeroExpr]);
            await into(categoryBudgetLimits).insertFromSelect(
              query,
              columns: {
                categoryBudgetLimits.categoryId: categoryIdExpr,
                categoryBudgetLimits.planningPeriodId: budgetPeriods.id,
                categoryBudgetLimits.amount: zeroExpr,
              },
            );
          });
        }
      } else {
        await (update(categories)..where((c) => c.id.equals(category.id.value))).write(category);
      }
    });
  }

  // Reorder categories
  // Ordered as [Expense, Income, Archived]
  Future<void> reorderCategories(List<Category> updatedList) async {
    if (!updatedList[0].isExpense) {
      // Add the number of expense categories to each position to offset in the list
      final countExpression = categories.id.count();
      final query = selectOnly(categories)
        ..addColumns([countExpression])
        ..where(categories.isExpense.equals(true));
      final row = await query.getSingle();

      int? numExpenseCategories = row.read(countExpression);
      for (int i = 0; i < updatedList.length; i++) {
        updatedList[i] = updatedList[i].copyWith(position: i + (numExpenseCategories ?? 0));
      }
    } else {
      for (int i = 0; i < updatedList.length; i++) {
        updatedList[i] = updatedList[i].copyWith(position: i);
      }
    }
    await batch((b) {
      b.insertAllOnConflictUpdate(categories, updatedList);
    });
  }

  // Delete category
  Future<void> deleteCategory(int id, int? transferToCategoryId) async {
    // Transfer transactions or delete them
    if (transferToCategoryId == null) {
      await (delete(transactions)..where((t) => t.categoryId.equals(id))).go();
    } else {
      transaction(() async {
        await (update(
          transactions,
        )..where((t) => t.categoryId.equals(id))).write(TransactionsCompanion(categoryId: Value(transferToCategoryId)));
      });
    }

    // Update other category positions accordingly
    return transaction(() async {
      final category = await (select(categories)..where((c) => c.id.equals(id))).getSingle();
      await (delete(categories)..where((c) => c.id.equals(id))).go();
      await customUpdate(
        'UPDATE categories SET position = position - 1 WHERE position > ?',
        variables: [Variable.withInt(category.position)],
        updates: {categories},
      );
    });
  }

  // Fetch list of account balances
  Future<List<AccountBalance>> fetchAccountBalances() {
    return (select(accountBalances)..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
  }

  // Add account
  Future<void> addEditAccount(AccountBalancesCompanion account) async {
    if (!account.id.present) {
      await into(accountBalances).insert(account);
    } else {
      await (update(accountBalances)..where((c) => c.id.equals(account.id.value))).write(account);
    }
  }

  // Toggle which account is used for expenses
  Future<void> toggleExpenseAccount(int accountId) {
    return transaction(() async {
      final account = await (select(accountBalances)..where((a) => a.id.equals(accountId))).getSingle();
      if (account.isExpenseAccount) {
        await (update(
          accountBalances,
        )..where((a) => a.id.equals(accountId))).write(const AccountBalancesCompanion(isExpenseAccount: Value(false)));
      } else {
        await update(accountBalances).write(const AccountBalancesCompanion(isExpenseAccount: Value(false)));
        await (update(
          accountBalances,
        )..where((a) => a.id.equals(accountId))).write(const AccountBalancesCompanion(isExpenseAccount: Value(true)));
      }
    });
  }

  // Delete account
  Future<int> deleteAccount(int id) {
    return (delete(accountBalances)..where((row) => row.id.equals(id))).go();
  }

  // Reorder accounts
  Future<void> reorderAccounts(List<AccountBalance> updatedList) async {
    for (int i = 0; i < updatedList.length; i++) {
      updatedList[i] = updatedList[i].copyWith(position: i);
    }
    await batch((b) {
      b.insertAllOnConflictUpdate(accountBalances, updatedList);
    });
  }

  Future<AppSetting> fetchAppSettings() {
    return (select(appSettings).getSingle());
  }

  // Toggle show savings
  Future<void> toggleShowSavings() async {
    await transaction(() async {
      final settings = await (select(appSettings)..where((s) => s.id.equals(1))).getSingle();

      await (update(appSettings)..where((t) => t.id.equals(1))).write(
        AppSettingsCompanion(showSavingsToggled: Value(!settings.showSavingsToggled)),
      );
    });
  }

  // Toggle warm mode
  Future<void> toggleWarmMode() async {
    await transaction(() async {
      final settings = await (select(appSettings)..where((s) => s.id.equals(1))).getSingle();

      await (update(
        appSettings,
      )..where((t) => t.id.equals(1))).write(AppSettingsCompanion(warmModeToggled: Value(!settings.warmModeToggled)));
    });
  }

  // Toggle include fixed costs
  Future<void> includeFixedCosts() async {
    await transaction(() async {
      final settings = await (select(appSettings)..where((s) => s.id.equals(1))).getSingle();

      await (update(appSettings)..where((t) => t.id.equals(1))).write(
        AppSettingsCompanion(includeFixedCosts: Value(!settings.includeFixedCosts)),
      );
    });
  }

  // Import data
  Future<BudgieDatabase> importData() async {
    List<PlatformFile> result = await FilePicker.pickFiles(
      dialogTitle: "Choose backup file to restore",
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    BudgieDatabase db = this;

    if (result.isNotEmpty) {
      final dir = await getApplicationSupportDirectory();
      final dbPath = '${dir.path}/budgie.db';
      final liveFile = File(dbPath);
      final tempFile = File('${liveFile.path}.importing');
      final replacementFile = File(result.single.path!);
      try {
        // Copy the selected replacement into a temp file. If copy fails, keeps existing database
        await replacementFile.copy(tempFile.path);

        // Close the db
        await close();

        // Delete the current database
        if (await liveFile.exists()) {
          await liveFile.delete();
        }
        // Move the selected file over to where the current db was
        await tempFile.rename(liveFile.path);

        db = BudgieDatabase();
      } catch (_) {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
        // Reopen the existing database if replacement failed.
        db = BudgieDatabase();
        rethrow;
      }
    }
    return db;
  }

  // Export data
  Future<void> exportData() async {
    final temp = await getTemporaryDirectory();
    final tempFile = File('${temp.path}/budgie_backup.db');
    try {
      // VACUUM INTO creates a consistent SQLite backup at this path.
      await customStatement('VACUUM INTO ?', [tempFile.path]);

      await SharePlus.instance.share(ShareParams(subject: 'Budgie backup file', files: [XFile(tempFile.path)]));
    } finally {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
