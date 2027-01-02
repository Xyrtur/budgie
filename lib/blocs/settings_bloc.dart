import 'package:budgie/utils/repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();
  @override
  List<Object> get props => [];
}

class AddEditCategory extends SettingsEvent {
  final CategoriesCompanion category;
  const AddEditCategory({required this.category});
}

class DeleteCategory extends SettingsEvent {
  final int id;
  final int? transferToCategoryId;
  const DeleteCategory({required this.id, this.transferToCategoryId});
}

class CategoriesReorder extends SettingsEvent {
  final List<Category> reorderedList;
  const CategoriesReorder({required this.reorderedList});
}

class AddEditPeriod extends SettingsEvent {
  final BudgetPeriodsCompanion period;
  const AddEditPeriod({required this.period});
}

class DeletePeriod extends SettingsEvent {
  final int id;
  const DeletePeriod({required this.id});
}

class AddEditAccount extends SettingsEvent {
  final AccountBalancesCompanion account;
  const AddEditAccount({required this.account});
}

class DeleteAccount extends SettingsEvent {
  final int id;
  const DeleteAccount({required this.id});
}

class AccountsReorder extends SettingsEvent {
  final List<AccountBalance> accounts;
  const AccountsReorder({required this.accounts});
}

class ExpenseAccountToggled extends SettingsEvent {
  final int accountId;
  const ExpenseAccountToggled({required this.accountId});
}

class ShowSavingsToggled extends SettingsEvent {}

class IncludeFixedCostsToggled extends SettingsEvent {}

class WarmModeToggled extends SettingsEvent {}

class SettingsInitiate extends SettingsEvent {}

class RefreshAccountBalance extends SettingsEvent {}

abstract class SettingsState extends Equatable {
  final List<AccountBalance> accounts;
  final List<Category> categories;
  final List<BudgetPeriod> availablePeriods;
  final AppSetting appSetting;

  const SettingsState({
    required this.accounts,
    required this.categories,
    required this.availablePeriods,
    required this.appSetting,
  });
  @override
  List<Object> get props => [accounts, categories, availablePeriods, appSetting];
}

class SettingsLoading extends SettingsState {
  const SettingsLoading({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsInitial extends SettingsState {
  const SettingsInitial({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsCategoriesUpdated extends SettingsState {
  const SettingsCategoriesUpdated({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsPeriodsUpdated extends SettingsState {
  const SettingsPeriodsUpdated({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsAccountBalancesUpdated extends SettingsState {
  const SettingsAccountBalancesUpdated({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsTogglesUpdated extends SettingsState {
  const SettingsTogglesUpdated({
    required super.accounts,
    required super.categories,
    required super.availablePeriods,
    required super.appSetting,
  });
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final BudgieDatabase db;
  List<AccountBalance> accounts = [];
  List<Category> categories = [];
  List<BudgetPeriod> availablePeriods = [];
  late AppSetting appSetting;

  Future<void> refreshCategories(Emitter<SettingsState> emit) async {
    categories = await db.fetchCategories();
    emit(
      SettingsCategoriesUpdated(
        accounts: accounts,
        categories: categories,
        availablePeriods: availablePeriods,
        appSetting: appSetting,
      ),
    );
  }

  Future<void> refreshPeriods(Emitter<SettingsState> emit) async {
    availablePeriods = await db.fetchAllBudgetPeriods();
    emit(
      SettingsPeriodsUpdated(
        accounts: accounts,
        categories: categories,
        availablePeriods: availablePeriods,
        appSetting: appSetting,
      ),
    );
  }

  Future<void> refreshAccounts(Emitter<SettingsState> emit) async {
    accounts = await db.fetchAccountBalances();
    emit(
      SettingsAccountBalancesUpdated(
        accounts: accounts,
        categories: categories,
        availablePeriods: availablePeriods,
        appSetting: appSetting,
      ),
    );
  }

  Future<void> refreshAppSettings(Emitter<SettingsState> emit) async {
    appSetting = await db.fetchAppSettings();
    emit(
      SettingsTogglesUpdated(
        accounts: accounts,
        categories: categories,
        availablePeriods: availablePeriods,
        appSetting: appSetting,
      ),
    );
  }

  SettingsBloc({required this.db})
    : super(
        SettingsLoading(
          accounts: [],
          categories: [],
          availablePeriods: [],
          appSetting: AppSetting(id: 1, includeFixedCosts: false, warmModeToggled: false, showSavingsToggled: false),
        ),
      ) {
    on<SettingsInitiate>((event, emit) async {
      accounts = await db.fetchAccountBalances();
      categories = await db.fetchCategories();
      availablePeriods = await db.fetchAllBudgetPeriods();
      appSetting = await db.fetchAppSettings();
      emit(
        SettingsInitial(
          accounts: accounts,
          categories: categories,
          availablePeriods: availablePeriods,
          appSetting: appSetting,
        ),
      );
    });

    on<AddEditCategory>((event, emit) async {
      await db.addEditCategory(event.category);
      await refreshCategories(emit);
    });

    on<DeleteCategory>((event, emit) async {
      await db.deleteCategory(event.id, event.transferToCategoryId);
      await refreshCategories(emit);
    });

    on<CategoriesReorder>((event, emit) async {
      await db.reorderCategories(event.reorderedList);
      await refreshCategories(emit);
    });

    on<AddEditPeriod>((event, emit) async {
      await db.addEditBudgetPeriod(event.period);
      await refreshPeriods(emit);
    });

    on<DeletePeriod>((event, emit) async {
      await db.deleteBudgetPeriod(event.id);
      await refreshPeriods(emit);
    });

    on<AddEditAccount>((event, emit) async {
      await db.addEditAccount(event.account);
      await refreshAccounts(emit);
    });

    on<DeleteAccount>((event, emit) async {
      await db.deleteAccount(event.id);
      await refreshAccounts(emit);
    });

    on<AccountsReorder>((event, emit) async {
      await db.reorderAccounts(event.accounts);
      await refreshAccounts(emit);
    });

    on<ExpenseAccountToggled>((event, emit) async {
      await db.toggleExpenseAccount(event.accountId);
      await refreshAccounts(emit);
    });

    on<RefreshAccountBalance>((event, emit) async {
      await refreshAccounts(emit);
    });

    on<ShowSavingsToggled>((event, emit) async {
      await db.toggleShowSavings();
      await refreshAppSettings(emit);
    });

    on<IncludeFixedCostsToggled>((event, emit) async {
      await db.includeFixedCosts();
      await refreshAppSettings(emit);
    });

    on<WarmModeToggled>((event, emit) async {
      await db.toggleWarmMode();
      await refreshAppSettings(emit);
    });

    add(SettingsInitiate());
  }
}
