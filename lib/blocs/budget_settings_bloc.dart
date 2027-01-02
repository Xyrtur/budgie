import 'package:budgie/models/budget_period_models.dart';
import 'package:budgie/utils/repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class BudgetSettingsEvent extends Equatable {
  const BudgetSettingsEvent();
  @override
  List<Object> get props => [];
}

class BudgetSettingsRefresh extends BudgetSettingsEvent {}

class DateRangeChanged extends BudgetSettingsEvent {
  final int periodId;
  const DateRangeChanged({required this.periodId});
}

// For FAB to send
class BudgetSaveTapped extends BudgetSettingsEvent {}

// Need to send from within page to access textfield keys and FAB is not within budget settings page
class BudgetInfoActualSave extends BudgetSettingsEvent {
  final BudgetPeriodInfo periodInfo;
  const BudgetInfoActualSave(this.periodInfo);

  @override
  List<Object> get props => [periodInfo];
}

class BudgetBlocCategoriesUpdated extends BudgetSettingsEvent {}

abstract class BudgetSettingsState extends Equatable {
  const BudgetSettingsState();
  @override
  List<Object> get props => [];
}

class BudgetPeriodLoading extends BudgetSettingsState {}

class BudgetPeriodSaving extends BudgetSettingsState {}

class NoBudgetsAvailable extends BudgetSettingsState {}

class BudgetPeriodOpened extends BudgetSettingsState {
  final List<BudgetPeriod> availablePeriods;
  final BudgetPeriodInfo periodInfo;
  const BudgetPeriodOpened(this.periodInfo, this.availablePeriods);

  @override
  List<Object> get props => [periodInfo, availablePeriods];
}

class BudgetSettingsBloc extends Bloc<BudgetSettingsEvent, BudgetSettingsState> {
  final BudgieDatabase db;
  List<BudgetPeriod> availablePeriods = [];
  int emissionId = 0;

  BudgetSettingsBloc({required this.db}) : super(BudgetPeriodLoading()) {
    on<BudgetSettingsRefresh>((event, emit) async {
      availablePeriods = await db.fetchAllBudgetPeriods();
      if (availablePeriods.isEmpty) {
        emit(NoBudgetsAvailable());
      } else {
        final initialPeriod = await db.getBudgetPeriodForToday();
        final initialPeriodInfo = await db.getBudgetPeriodInfo(initialPeriod?.id ?? availablePeriods.first.id);
        emit(BudgetPeriodOpened(initialPeriodInfo, availablePeriods));
      }
    });

    on<DateRangeChanged>((event, emit) async {
      final periodInfo = await db.getBudgetPeriodInfo(event.periodId);
      emit(BudgetPeriodOpened(periodInfo, availablePeriods));
    });

    on<BudgetSaveTapped>((event, emit) async {
      emit(BudgetPeriodSaving());
    });

    on<BudgetInfoActualSave>((event, emit) async {
      await db.updateFixedCosts(event.periodInfo.info.id, event.periodInfo.fixedCostLimits);
      await db.updateCategoryLimits(event.periodInfo.categoryLimitCosts);
      emit(BudgetPeriodOpened(event.periodInfo, availablePeriods));
    });

    on<BudgetBlocCategoriesUpdated>((event, emit) async {
      if (state is! BudgetPeriodOpened) {
        emit(NoBudgetsAvailable());
      } else {
        final periodInfo = await db.getBudgetPeriodInfo((state as BudgetPeriodOpened).periodInfo.info.id);
        emit(BudgetPeriodOpened(periodInfo, availablePeriods));
      }
    });

    add(BudgetSettingsRefresh());
  }
}
