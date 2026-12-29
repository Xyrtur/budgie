import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';

import 'package:budgie/models/budget_period_models.dart';

import 'package:budgie/screens/all_expense_planning_page.dart';
import 'package:budgie/screens/budget_settings.dart';
import 'package:budgie/screens/settings_page.dart';
import 'package:budgie/screens/expense_planning_page.dart';
import 'package:budgie/screens/yearly_spending_overview.dart';

import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';

import 'package:budgie/widgets/bottom_nav_bar.dart';
import 'package:budgie/widgets/budget_planning/category_box.dart';
import 'package:budgie/widgets/budget_planning/fixed_formfield_row.dart';
import 'package:budgie/widgets/dialogs/add_edit_expense_dialog.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class LandingPageView extends StatefulWidget {
  const LandingPageView({super.key});

  @override
  State<LandingPageView> createState() => _LandingPageViewState();
}

class _LandingPageViewState extends State<LandingPageView> {
  PageController controller = PageController(initialPage: 0);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: MyBehavior(),
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        bottomNavigationBar: MediaQuery.of(context).viewInsets.bottom > 0
            ? null
            : BlocBuilder<SettingsBloc, SettingsState>(
                builder: (_, settingsState) {
                  return BottomAppBar(
                    height: 9.9.h,
                    color: settingsState.appSetting.warmModeToggled
                        ? Color.lerp(Color.fromARGB(255, 65, 58, 85), Colors.black, 0.35)
                        : Centre.navBarColor,
                    shape: CircularNotchedRectangle(),
                    notchMargin: 0.8.h,
                    child: BlocBuilder<NavbarCubit, PageSelected>(
                      builder: (_, pageSelected) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            navBarBtn(
                              controller,
                              PageSelected.Overview,
                              Icons.auto_graph_sharp,
                              "Overview",
                              pageSelected,
                              settingsState.appSetting.warmModeToggled,
                            ),
                            navBarBtn(
                              controller,
                              PageSelected.ExpensePlanning,
                              Icons.checklist,
                              "Trip Planning",
                              pageSelected,
                              settingsState.appSetting.warmModeToggled,
                            ),
                            SizedBox(width: 9.w),
                            navBarBtn(
                              controller,
                              PageSelected.BudgetSettings,
                              Icons.attach_money,
                              "Set Budget",
                              pageSelected,
                              settingsState.appSetting.warmModeToggled,
                            ),
                            navBarBtn(
                              controller,
                              PageSelected.UserSettings,
                              Icons.settings,
                              "Settings",
                              pageSelected,
                              settingsState.appSetting.warmModeToggled,
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
        floatingActionButton: MediaQuery.of(context).viewInsets.bottom > 0
            ? null
            : BlocListener<ExpensePlanBloc, ExpensePlanState>(
                listener: (_, state) {
                  if (state is ExpensePlanOpened) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [BlocProvider.value(value: context.read<SettingsBloc>())],
                          child: ConditionalWarmFilter(
                            enabled: context.read<SettingsBloc>().state.appSetting.warmModeToggled,
                            child: ExpensePlanningPage(),
                          ),
                        ),
                      ),
                    );
                  }
                },
                child: BlocBuilder<FABIconCubit, PageSelected>(
                  builder: (_, page) {
                    return SizedBox(
                      height: 15.w,
                      width: 15.w,
                      child: Builder(
                        builder: (_) {
                          return BlocBuilder<SettingsBloc, SettingsState>(
                            buildWhen: (previous, current) =>
                                current is SettingsInitial || current is SettingsTogglesUpdated,
                            builder: (_, settingsState) {
                              return FloatingActionButton(
                                shape: const CircleBorder(),
                                onPressed: () async {
                                  switch (page) {
                                    // Case: Spending overview page
                                    case PageSelected.Overview:
                                      {
                                        List<Category> categories = await context
                                            .read<BudgieDatabase>()
                                            .fetchCategories();
                                        List<Category> expenseCategories = categories
                                            .where((item) => item.isExpense && !item.isArchived)
                                            .toList();

                                        List<Category> incomeCategories = categories
                                            .where((item) => !item.isExpense && !item.isArchived)
                                            .toList();

                                        if (!context.mounted) return;

                                        showDialog(
                                          context: context,
                                          builder: (BuildContext dialogContext) {
                                            return MultiBlocProvider(
                                              providers: [
                                                BlocProvider<AddExpenseCategoryBtnsCubit>(
                                                  create: (context) =>
                                                      AddExpenseCategoryBtnsCubit(expenseCategories.first.id),
                                                ),
                                                BlocProvider<DatesSelectedCubit>(
                                                  create: (context) => DatesSelectedCubit(
                                                    dates: [DateTime(DateTime.now().year, DateTime.now().month, 1)],
                                                  ),
                                                ),
                                                BlocProvider<IsIncomeToggleCubit>(
                                                  create: (context) => IsIncomeToggleCubit(),
                                                ),
                                                BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                                                BlocProvider<SpendingOverviewBloc>.value(
                                                  value: context.read<SpendingOverviewBloc>(),
                                                ),
                                              ],
                                              child: AddEditExpenseDialog(
                                                editingExpense: null,
                                                expenseCategories: expenseCategories,
                                                incomeCategories: incomeCategories,
                                              ),
                                            );
                                          },
                                        );
                                      }
                                    case PageSelected.ExpensePlanning:
                                      {
                                        context.read<ExpensePlanBloc>().add(PlanAdd());
                                      }
                                    case PageSelected.BudgetSettings:
                                      {
                                        context.read<BudgetSettingsBloc>().add(BudgetSaveTapped());
                                      }
                                    case PageSelected.UserSettings:
                                  }
                                },
                                backgroundColor: settingsState.appSetting.warmModeToggled
                                    ? Color.lerp(Color.fromARGB(255, 156, 101, 137), Colors.black, 0.35)
                                    : Centre.secondaryColor,
                                elevation: 5,

                                child: Icon(
                                  page == PageSelected.Overview || page == PageSelected.ExpensePlanning
                                      ? Icons.add
                                      : page == PageSelected.BudgetSettings
                                      ? Icons.check
                                      : page == PageSelected.UserSettings
                                      ? Icons.import_export
                                      : null,
                                  color: Centre.offWhite,
                                  size: 6.w,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        body: PageView(
          physics: NeverScrollableScrollPhysics(),
          onPageChanged: (index) {
            context.read<NavbarCubit>().changePage(page: PageSelected.values[index]);
            context.read<FABIconCubit>().changeIcon(page: PageSelected.values[index]);
          },
          controller: controller,
          children: [
            MultiBlocProvider(
              providers: [BlocProvider<ToggleCubit>(create: (context) => ToggleCubit())],
              child: SpendingOverviewPage(pageController: controller),
            ),
            const AllExpensePlanningPage(),

            MultiBlocProvider(
              providers: [
                BlocProvider<LiveBudgetTotalTrackerCubit>(
                  create: (context) {
                    if (context.read<BudgetSettingsBloc>().state is NoBudgetsAvailable) {
                      return LiveBudgetTotalTrackerCubit(0);
                    }

                    final periodInfo = (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;
                    double startingTotal = 0;
                    for (FixedCostLimit fixedCost in periodInfo.fixedCostLimits) {
                      startingTotal += fixedCost.limit / 100;
                    }
                    for (CategoryLimit categoryLimit in periodInfo.categoryLimitCosts) {
                      startingTotal += categoryLimit.limit / 100;
                    }
                    return LiveBudgetTotalTrackerCubit(startingTotal);
                  },
                ),
                BlocProvider<FixedCostFieldKeysCubit>(
                  create: (context) {
                    if (context.read<BudgetSettingsBloc>().state is NoBudgetsAvailable) {
                      return FixedCostFieldKeysCubit([]);
                    }

                    final periodInfo = (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;
                    List<GlobalKey<FixedFormFieldRowState>> newList = [];
                    for (int i = 0; i < periodInfo.fixedCostLimits.length; i++) {
                      newList.add(GlobalKey<FixedFormFieldRowState>());
                    }
                    return FixedCostFieldKeysCubit(newList);
                  },
                ),
                BlocProvider<FixedLabelsAndCostsCubit>(
                  create: (context) {
                    if (context.read<BudgetSettingsBloc>().state is NoBudgetsAvailable) {
                      return FixedLabelsAndCostsCubit([]);
                    }

                    final periodInfo = (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;
                    List<String> newList = [];
                    for (FixedCostLimit fixedCost in periodInfo.fixedCostLimits) {
                      newList.addAll([fixedCost.name, (fixedCost.limit / 100).toStringAsFixed(2)]);
                    }

                    return FixedLabelsAndCostsCubit(newList);
                  },
                ),
                BlocProvider<CategoryBoxKeysCubit>(
                  create: (context) {
                    if (context.read<BudgetSettingsBloc>().state is NoBudgetsAvailable) return CategoryBoxKeysCubit([]);

                    final periodInfo = (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;
                    List<GlobalKey<CategoryBoxState>> newList = [];

                    for (int i = 0; i < periodInfo.categoryLimitCosts.length; i++) {
                      newList.add(GlobalKey<CategoryBoxState>());
                    }
                    return CategoryBoxKeysCubit(newList);
                  },
                ),
                BlocProvider<CategoryBoxTextsCubit>(
                  create: (context) {
                    if (context.read<BudgetSettingsBloc>().state is NoBudgetsAvailable) {
                      return CategoryBoxTextsCubit({});
                    }

                    final periodInfo = (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;
                    Map<String, String> newMap = {};
                    for (CategoryLimit categoryLimit in periodInfo.categoryLimitCosts) {
                      newMap[categoryLimit.name] = (categoryLimit.limit / 100).toStringAsFixed(2);
                    }
                    return CategoryBoxTextsCubit(newMap);
                  },
                ),
              ],
              child: BudgetPlanningPage(),
            ),

            MultiBlocProvider(
              providers: [
                BlocProvider<AddingDateRangeCubit>(create: (context) => AddingDateRangeCubit()),
                BlocProvider<ToggleCubit>(create: (context) => ToggleCubit()),
                BlocProvider<SettingsEditingTextCubit>(create: (context) => SettingsEditingTextCubit()),
                BlocProvider<EditingSavingsTextsCubit>(create: (context) => EditingSavingsTextsCubit()),
              ],
              child: SettingsPage(),
            ),
          ],
        ),
      ),
    );
  }
}

class MyBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

class ConditionalWarmFilter extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const ConditionalWarmFilter({super.key, required this.enabled, required this.child});
  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        0.79089,
        -0.05244,
        -0.00530,
        0,
        0,
        -0.01559,
        0.75404,
        -0.00530,
        0,
        0,
        -0.01559,
        -0.05243,
        0.80119,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          const Color.fromARGB(255, 187, 159, 168).withValues(alpha: enabled ? 0.95 : 0),
          BlendMode.softLight,
        ),
        child: child,
      ),
    );
  }
}
