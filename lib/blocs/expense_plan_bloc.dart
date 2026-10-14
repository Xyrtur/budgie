import 'package:budgie/models/expense_plan_models.dart';
import 'package:budgie/utils/repository.dart';
import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class ExpensePlanEvent extends Equatable {
  const ExpensePlanEvent();
  @override
  List<Object> get props => [];
}

class AllExpensePlansInitiate extends ExpensePlanEvent {}

class SortAscendingDescending extends ExpensePlanEvent {}

class PlanAdd extends ExpensePlanEvent {
  const PlanAdd();
}

class PlanTapped extends ExpensePlanEvent {
  final int id;
  const PlanTapped({required this.id});
}

class PlanEdit extends ExpensePlanEvent {
  final ExpensePlan plan;
  const PlanEdit({required this.plan});
}

class PlanDelete extends ExpensePlanEvent {
  final int id;
  const PlanDelete({required this.id});
}

class PlanEntryAddEdit extends ExpensePlanEvent {
  final PlanEntriesCompanion entry;
  const PlanEntryAddEdit({required this.entry});
}

class PlanEntryDelete extends ExpensePlanEvent {
  final int entryId;
  final int planId;
  const PlanEntryDelete({required this.entryId, required this.planId});
}

class EntriesReorder extends ExpensePlanEvent {
  final List<PlanEntry> newList;
  final int planId;
  const EntriesReorder({required this.newList, required this.planId});
}

abstract class ExpensePlanState extends Equatable {
  const ExpensePlanState();
  @override
  List<Object> get props => [];
}

class PlansLoadingState extends ExpensePlanState {}

class AllPlansLoaded extends ExpensePlanState {
  final List<Plan> plansList;
  final bool isAscending;
  const AllPlansLoaded(this.plansList, this.isAscending);

  @override
  List<Object> get props => [plansList];
}

class ExpensePlanAdded extends ExpensePlanState {
  final ExpensePlan plan;
  const ExpensePlanAdded(this.plan);

  @override
  List<Object> get props => [plan];
}

class ExpensePlanUpdated extends ExpensePlanState {
  final ExpensePlan plan;
  const ExpensePlanUpdated(this.plan);

  @override
  List<Object> get props => [plan];
}

class ExpensePlanOpened extends ExpensePlanState {
  final ExpensePlan plan;
  const ExpensePlanOpened(this.plan);

  @override
  List<Object> get props => [plan];
}

class ExpensePlanDeleted extends ExpensePlanState {}

class ExpensePlanBloc extends Bloc<ExpensePlanEvent, ExpensePlanState> {
  final BudgieDatabase db;

  ExpensePlanBloc({required this.db}) : super(PlansLoadingState()) {
    on<AllExpensePlansInitiate>((event, emit) async {
      final plansList = await db.fetchAllPlans();
      emit(AllPlansLoaded(plansList, false));
    });

    on<SortAscendingDescending>((event, emit) {
      final newList = (state as AllPlansLoaded).plansList.reversed.toList();
      emit(AllPlansLoaded(newList, !(state as AllPlansLoaded).isAscending));
    });

    on<PlanAdd>((event, emit) async {
      int planId = await db.addEditPlan(
        PlansCompanion(name: Value("Plan A"), startDate: Value(DateTime.now()), endDate: Value(DateTime.now())),
      );
      emit(
        ExpensePlanAdded(
          ExpensePlan(
            planId: planId,
            name: "Plan A",
            startDate: DateTime.now(),
            endDate: DateTime.now(),
            planEntries: [],
          ),
        ),
      );
    });

    on<PlanTapped>((event, emit) async {
      final plan = await db.fetchExpensePlan(event.id);
      emit(ExpensePlanOpened(plan));
    });

    on<PlanEdit>((event, emit) async {
      await db.addEditPlan(
        PlansCompanion(
          id: Value(event.plan.planId),
          name: Value(event.plan.name),
          startDate: Value(event.plan.startDate),
          endDate: Value(event.plan.endDate),
        ),
      );
      emit(ExpensePlanUpdated(event.plan));
    });

    on<PlanDelete>((event, emit) async {
      await db.deletePlan(event.id);
      emit(ExpensePlanDeleted());
    });

    on<PlanEntryAddEdit>((event, emit) async {
      await db.addEditPlanEntry(event.entry);
      final plan = await db.fetchExpensePlan(event.entry.planId.value);
      emit(ExpensePlanUpdated(plan));
    });

    on<PlanEntryDelete>((event, emit) async {
      await db.deletePlanEntry(event.entryId);
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanUpdated(plan));
    });

    on<EntriesReorder>((event, emit) async {
      await db.reorderPlanEntries(event.newList);
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanUpdated(plan));
    });

    add(AllExpensePlansInitiate());
  }
}
