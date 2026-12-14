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
  final int planId;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  const PlanEdit({required this.planId, required this.name, required this.startDate, required this.endDate});
}

class PlanDelete extends ExpensePlanEvent {
  final int id;
  const PlanDelete({required this.id});
}

class PlanEntryAdd extends ExpensePlanEvent {
  final PlanEntriesCompanion entry;
  final bool toEndOfList;
  const PlanEntryAdd({required this.entry, required this.toEndOfList});
}

class PlanEntryEdit extends ExpensePlanEvent {
  final PlanEntry entry;
  const PlanEntryEdit({required this.entry});
}

class PlanEntryDelete extends ExpensePlanEvent {
  final int entryId;
  final int planId;
  const PlanEntryDelete({required this.entryId, required this.planId});
}

class EntriesReorder extends ExpensePlanEvent {
  final List<ExpensePlanEntry> newList;

  final int planId;

  const EntriesReorder({required this.newList, required this.planId});
}

class EntryColorsChanged extends ExpensePlanEvent {
  final int entryId;
  final int planId;
  final List<int> newColors;

  const EntryColorsChanged({required this.entryId, required this.planId, required this.newColors});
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
  List<Object> get props => [plansList, isAscending];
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
        ExpensePlanOpened(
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
          id: Value(event.planId),
          name: Value(event.name),
          startDate: Value(event.startDate),
          endDate: Value(event.endDate),
        ),
      );
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanOpened(plan));
    });

    on<PlanDelete>((event, emit) async {
      await db.deletePlan(event.id);
      final plansList = await db.fetchAllPlans();
      emit(AllPlansLoaded(plansList, false));
    });

    on<PlanEntryAdd>((event, emit) async {
      await db.addPlanEntry(event.entry, event.toEndOfList);

      final plan = await db.fetchExpensePlan(event.entry.planId.value);
      emit(ExpensePlanOpened(plan));
    });

    on<PlanEntryEdit>((event, emit) async {
      await db.editPlanEntry(event.entry);
      final plan = await db.fetchExpensePlan(event.entry.planId);
      emit(ExpensePlanOpened(plan));
    });

    on<PlanEntryDelete>((event, emit) async {
      await db.deletePlanEntry(event.entryId);
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanOpened(plan));
    });

    on<EntriesReorder>((event, emit) async {
      await db.reorderPlanEntries(
        event.newList.asMap().entries.map((e) => e.value.entry.copyWith(position: e.key)).toList(),
      );
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanOpened(plan));
    });

    on<EntryColorsChanged>((event, emit) async {
      await db.editEntryColorsRecalculateTotals(event.planId, event.entryId, event.newColors);
      final plan = await db.fetchExpensePlan(event.planId);
      emit(ExpensePlanOpened(plan));
    });

    add(AllExpensePlansInitiate());
  }
}
