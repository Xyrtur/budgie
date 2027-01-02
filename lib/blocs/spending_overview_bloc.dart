import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/models/graph_totals.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class SpendingOverviewEvent extends Equatable {
  const SpendingOverviewEvent();
  @override
  List<Object> get props => [];
}

class SpendingOverviewInitiate extends SpendingOverviewEvent {}

class TxnAddEdit extends SpendingOverviewEvent {
  final TransactionsCompanion txn;
  const TxnAddEdit({required this.txn});
}

class TxnDelete extends SpendingOverviewEvent {
  final int id;
  const TxnDelete({required this.id});
}

class ListOverviewYearChange extends SpendingOverviewEvent {
  final int year;
  const ListOverviewYearChange({required this.year});
}

class GraphOverviewUpdateTogglableYears extends SpendingOverviewEvent {
  final List<int> yearsSelected;
  const GraphOverviewUpdateTogglableYears({required this.yearsSelected});
}

class GraphOverviewToggleYear extends SpendingOverviewEvent {
  final int year;
  const GraphOverviewToggleYear({required this.year});
}

class GraphOverviewToggleCategory extends SpendingOverviewEvent {
  final String categoryName;
  const GraphOverviewToggleCategory({required this.categoryName});
}

class ListToGraphToggle extends SpendingOverviewEvent {}

class IncludeFixedCostsToggle extends SpendingOverviewEvent {}

class OverviewBlocCategoriesUpdated extends SpendingOverviewEvent {}

class BudgetPeriodsUpdated extends SpendingOverviewEvent {}

abstract class SpendingOverviewState extends Equatable {
  final int startTxnYear;
  final int finalTxnYear;
  const SpendingOverviewState(this.startTxnYear, this.finalTxnYear);
  @override
  List<Object> get props => [startTxnYear, finalTxnYear];
}

class ListOverviewState extends SpendingOverviewState {
  final List<MonthTransactions> monthTransactions;
  final double perDollarWidth;

  final int yearSelected;
  const ListOverviewState(
    this.monthTransactions,
    this.yearSelected,
    this.perDollarWidth,
    super.startTxnYear,
    super.finalTxnYear,
  );

  @override
  List<Object> get props => [...super.props, monthTransactions, yearSelected];
}

class ListLoadingState extends SpendingOverviewState {
  const ListLoadingState(super.startTxnYear, super.finalTxnYear);
}

class GraphLoadingState extends SpendingOverviewState {
  const GraphLoadingState(super.startTxnYear, super.finalTxnYear);
}

class GraphOverviewState extends SpendingOverviewState {
  final Map<int, YearTotals> yearTotals;
  final Map<int, bool> yearsSelected;
  final Map<String, bool> categoriesToggled;
  final Map<String, Category> categories;

  const GraphOverviewState(
    this.yearTotals,
    this.yearsSelected,
    this.categoriesToggled,
    this.categories,
    super.startTxnYear,
    super.finalTxnYear,
  );

  @override
  List<Object> get props => [...super.props, yearTotals, yearsSelected, categoriesToggled];
}

class SpendingOverviewBloc extends Bloc<SpendingOverviewEvent, SpendingOverviewState> {
  final BudgieDatabase db;
  int currentYearListView = DateTime.now().year;
  int startingYear = DateTime.now().year - 1;
  int finalYear = DateTime.now().year + 1;
  Map<int, bool> togglableYears = {DateTime.now().year: true};
  Map<String, bool> categoriesToggled = {};
  Map<String, Category> categories = {};

  Future<void> refresh(Emitter<SpendingOverviewState> emit) async {
    final currentState = state;
    startingYear = (await db.getFirstTxnDate())?.year ?? DateTime.now().year;
    finalYear = (await db.getLastTxnDate())?.year ?? DateTime.now().year;
    if (currentState is ListOverviewState) {
      final monthTransactions = await db.fetchTransactionsForYear(currentYearListView);
      startingYear = (await db.getFirstTxnDate())?.year ?? DateTime.now().year;
      finalYear = (await db.getLastTxnDate())?.year ?? DateTime.now().year;
      emit(
        ListOverviewState(
          monthTransactions,
          currentYearListView,
          calculatePerDollarLength(monthTransactions),
          startingYear,
          finalYear,
        ),
      );
    } else if (currentState is GraphOverviewState) {
      List<Category> expenseCategories = (await db.fetchCategories()).where((category) => category.isExpense).toList();
      categoriesToggled = {for (final category in expenseCategories) category.name: true};
      categories = {for (final category in expenseCategories) category.name: category};
      categoriesToggled.addAll({"Total Expenses": false});
      categories.addAll({
        "Total Expenses": Category(
          id: 999,
          name: "Total Expenses",
          color: Centre.primaryColor.toARGB32(),
          position: 0,
          isExpense: true,
          isArchived: false,
        ),
      });
      emit(
        GraphOverviewState(
          await db.fetchTransactionsForGraphview(yearsSelected: yearsSelected()),
          togglableYears,
          categoriesToggled,
          categories,
          startingYear,
          finalYear,
        ),
      );
    }
  }

  double calculatePerDollarLength(List<MonthTransactions> monthTransactions) {
    List<double> totalMoneyWidths = [];
    for (MonthTransactions monthInfo in monthTransactions) {
      totalMoneyWidths.add(monthInfo.totalMoneyWidth);
    }
    totalMoneyWidths.removeWhere((n) => n == 0);
    final sorted = [...totalMoneyWidths]..sort();

    double getMedian(List<double> values) {
      final mid = values.length ~/ 2;
      return (values[mid - 1] + values[mid]) / 2;
    }

    // 3 * IQR
    List<double> removeHighOutliers(List<double> values) {
      final mid = values.length ~/ 2;

      final q1 = getMedian(sorted.sublist(0, mid));
      final q3 = getMedian(sorted.sublist(mid, values.length));
      final upperFence = q3 + 3 * (q3 - q1);
      return values.where((value) => value <= upperFence).toList()..sort();
    }

    final highestValue = sorted.isEmpty ? 0 : sorted.last;
    if (highestValue < 30000) {
      return Centre.listViewBarGraphWidth / 30000;
    } else if (totalMoneyWidths.length < 5) {
      return Centre.listViewBarGraphWidth / highestValue;
    } else {
      final trimmedList = removeHighOutliers(totalMoneyWidths);
      return Centre.listViewBarGraphWidth / trimmedList.last;
    }
  }

  List<int> yearsSelected() => togglableYears.entries.where((entry) => entry.value).map((entry) => entry.key).toList();
  // little bloc injection to let the app know if it needs to refresh the account balance in the spending header
  final SettingsBloc settingsBloc;

  SpendingOverviewBloc({required this.db, required SettingsBloc settingsBloc})
    : settingsBloc = settingsBloc,
      super(ListLoadingState(0, 0)) {
    // Start user on current year's listview
    on<SpendingOverviewInitiate>((event, emit) async {
      startingYear = (await db.getFirstTxnDate())?.year ?? DateTime.now().year;
      finalYear = (await db.getLastTxnDate())?.year ?? DateTime.now().year;
      final monthTransactions = await db.fetchTransactionsForYear(currentYearListView);
      List<Category> expenseCategories = (await db.fetchCategories()).where((category) => category.isExpense).toList();
      categoriesToggled = {for (final category in expenseCategories) category.name: true};
      categories = {for (final category in expenseCategories) category.name: category};
      categoriesToggled.addAll({"Total Expenses": false});
      categories.addAll({
        "Total Expenses": Category(
          id: 999,
          name: "Total Expenses",
          color: Centre.primaryColor.toARGB32(),
          position: 0,
          isExpense: true,
          isArchived: false,
        ),
      });

      emit(
        ListOverviewState(
          monthTransactions,
          currentYearListView,
          calculatePerDollarLength(monthTransactions),
          startingYear,
          finalYear,
        ),
      );
    });

    on<TxnAddEdit>((event, emit) async {
      bool updateAcctBalance = await db.addEditTransaction(event.txn);
      if (updateAcctBalance) settingsBloc.add(RefreshAccountBalance());

      await refresh(emit);
    });

    on<TxnDelete>((event, emit) async {
      await db.deleteTransaction(event.id);
      await refresh(emit);
    });

    on<ListOverviewYearChange>((event, emit) async {
      currentYearListView = event.year;
      final monthTransactions = await db.fetchTransactionsForYear(currentYearListView);
      emit(
        ListOverviewState(
          monthTransactions,
          currentYearListView,
          calculatePerDollarLength(monthTransactions),
          startingYear,
          finalYear,
        ),
      );
    });

    on<GraphOverviewUpdateTogglableYears>((event, emit) async {
      Map<int, bool> newMap = {};

      for (int year in event.yearsSelected) {
        newMap[year] = togglableYears[year] ?? false;
      }
      togglableYears = newMap;
      emit(
        GraphOverviewState(
          await db.fetchTransactionsForGraphview(yearsSelected: yearsSelected()),
          togglableYears,
          categoriesToggled,
          categories,
          startingYear,
          finalYear,
        ),
      );
    });

    on<GraphOverviewToggleYear>((event, emit) async {
      togglableYears[event.year] = !togglableYears[event.year]!;
      emit(
        GraphOverviewState(
          await db.fetchTransactionsForGraphview(yearsSelected: yearsSelected()),
          togglableYears,
          categoriesToggled,
          categories,
          startingYear,
          finalYear,
        ),
      );
    });

    on<ListToGraphToggle>((event, emit) async {
      final currentState = state;
      Map<int, bool> newMap = {};
      newMap[currentYearListView] = true;

      togglableYears = newMap;
      if (currentState is ListOverviewState) {
        emit(
          GraphOverviewState(
            await db.fetchTransactionsForGraphview(yearsSelected: yearsSelected()),
            togglableYears,
            categoriesToggled,
            categories,
            startingYear,
            finalYear,
          ),
        );
      } else if (currentState is GraphOverviewState) {
        final monthTransactions = await db.fetchTransactionsForYear(currentYearListView);
        emit(
          ListOverviewState(
            monthTransactions,
            currentYearListView,
            calculatePerDollarLength(monthTransactions),
            startingYear,
            finalYear,
          ),
        );
      }
    });

    on<GraphOverviewToggleCategory>((event, emit) {
      final newMap = {...categoriesToggled};
      newMap[event.categoryName] = !newMap[event.categoryName]!;
      categoriesToggled = newMap;
      emit(
        GraphOverviewState(
          (state as GraphOverviewState).yearTotals,
          togglableYears,
          newMap,
          categories,
          startingYear,
          finalYear,
        ),
      );
    });

    on<IncludeFixedCostsToggle>((event, emit) async {
      await refresh(emit);
    });
    on<OverviewBlocCategoriesUpdated>((event, emit) async {
      await refresh(emit);
    });
    on<BudgetPeriodsUpdated>((event, emit) async {
      await refresh(emit);
    });

    add(SpendingOverviewInitiate());
  }
}
