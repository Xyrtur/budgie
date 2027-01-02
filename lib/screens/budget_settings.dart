/*  Set limits for each budget category, as well as any fixed costs
*/
import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/budget_period_models.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/widgets/budget_planning/category_box.dart';
import 'package:budgie/widgets/budget_planning/fixed_formfield_row.dart';
import 'package:budgie/widgets/dialogs/date_range_dropdown_menu.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class BudgetPlanningPage extends StatelessWidget {
  const BudgetPlanningPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      buildWhen: (previous, current) => current is SettingsInitial || current is SettingsTogglesUpdated,
      builder: (_, settingsState) {
        return ConditionalWarmFilter(
          enabled: settingsState.appSetting.warmModeToggled,
          child: SafeArea(
            bottom: false,
            child: Scaffold(
              resizeToAvoidBottomInset: true,
              backgroundColor: Centre.bgColor,
              body: SingleChildScrollView(
                child: BlocBuilder<BudgetSettingsBloc, BudgetSettingsState>(
                  buildWhen: (previous, current) => current is BudgetPeriodOpened || current is NoBudgetsAvailable,
                  builder: (_, budgetPeriodState) {
                    BudgetPeriodInfo? periodInfo = budgetPeriodState is NoBudgetsAvailable
                        ? null
                        : (budgetPeriodState as BudgetPeriodOpened).periodInfo;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 3.h),
                        Text("Budget Planning Period", style: Centre.titleText),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                          child: Divider(),
                        ),

                        if (budgetPeriodState is NoBudgetsAvailable)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                            child: Text(
                              "No budget periods have been set. Go to Settings to create a budget period.",
                              style: Centre.semiTitleText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                              textAlign: TextAlign.center,
                            ),
                          )
                        else ...[
                          DateRangeDropDownMenu(
                            initialDateSelected: periodInfo!.info,
                            availablePeriods: (budgetPeriodState as BudgetPeriodOpened).availablePeriods,
                          ),

                          SizedBox(height: 2.h),
                          Align(
                            alignment: Alignment.center,
                            child: Container(
                              padding: EdgeInsets.all(2.w),
                              decoration: BoxDecoration(
                                border: Border.all(color: Centre.accentColor),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: BlocBuilder<LiveBudgetTotalTrackerCubit, double>(
                                builder: (_, currentBudget) {
                                  return Text("Monthly Budget: ${currentBudget.toStringAsFixed(2)}");
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Container(
                            width: 70.w,

                            decoration: BoxDecoration(
                              border: Border.all(color: Centre.offWhite),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              children: [
                                SizedBox(height: 2.h),
                                Text("Fixed Costs", style: Centre.semiTitleText),

                                BlocBuilder<FixedLabelsAndCostsCubit, List<String>>(
                                  builder: (_, labelsCostsText) {
                                    return BlocBuilder<
                                      FixedCostFieldKeysCubit,
                                      List<GlobalKey<FixedFormFieldRowState>>
                                    >(
                                      builder: (_, fixedCostKeys) {
                                        List<Widget> fieldRows = [];
                                        for (int i = 0; i < fixedCostKeys.length; i++) {
                                          fieldRows.add(
                                            FixedFormFieldRow(
                                              key: fixedCostKeys[i],
                                              labelText: labelsCostsText[i * 2],
                                              costText: labelsCostsText[i * 2 + 1],
                                              index: i,
                                            ),
                                          );
                                        }

                                        return Column(mainAxisSize: MainAxisSize.min, children: fieldRows);
                                      },
                                    );
                                  },
                                ),
                                SizedBox(height: 2.h),
                                CustomIconButton(
                                  onTap: () {
                                    context.read<FixedCostFieldKeysCubit>().add();
                                    context.read<FixedLabelsAndCostsCubit>().add();
                                  },
                                  child: Icon(Icons.add, size: 6.w, color: Centre.primaryColor),
                                ),
                                SizedBox(height: 2.h),
                              ],
                            ),
                          ),
                          SizedBox(height: 4.h),

                          Text("Category Limits", style: Centre.titleText),
                          SizedBox(height: 0.5.h),
                          Text(
                            "For no limit, leave at zero",
                            style: Centre.listText.copyWith(fontSize: 14.sp, fontStyle: FontStyle.italic),
                          ),
                          SizedBox(height: 2.h),
                          BlocListener<BudgetSettingsBloc, BudgetSettingsState>(
                            listener: (context, state) {
                              if (state is BudgetPeriodOpened) {
                                periodInfo =
                                    (context.read<BudgetSettingsBloc>().state as BudgetPeriodOpened).periodInfo;

                                // Reset FixedLabelsAndCostsCubit
                                List<String> newList = [];
                                for (FixedCostLimit fixedCost in periodInfo!.fixedCostLimits) {
                                  newList.addAll([fixedCost.name, (fixedCost.limit / 100).toStringAsFixed(2)]);
                                }
                                context.read<FixedLabelsAndCostsCubit>().updateList(newList);

                                // Reset FixedCostFieldKeysCubit
                                List<GlobalKey<FixedFormFieldRowState>> newFixedKeysList = [];
                                for (int i = 0; i < periodInfo!.fixedCostLimits.length; i++) {
                                  newFixedKeysList.add(GlobalKey<FixedFormFieldRowState>());
                                }
                                context.read<FixedCostFieldKeysCubit>().updateList(newFixedKeysList);

                                // Reset CategoryBoxKeysCubit
                                List<GlobalKey<CategoryBoxState>> newCatKeysList = [];
                                for (int i = 0; i < periodInfo!.categoryLimitCosts.length; i++) {
                                  newCatKeysList.add(GlobalKey<CategoryBoxState>());
                                }
                                context.read<CategoryBoxKeysCubit>().updateList(newCatKeysList);

                                // Reset CategoryBoxTextsCubit
                                Map<String, String> newMap = {};
                                for (CategoryLimit categoryLimit in periodInfo!.categoryLimitCosts) {
                                  newMap[categoryLimit.name] = (categoryLimit.limit / 100).toStringAsFixed(2);
                                }
                                context.read<CategoryBoxTextsCubit>().resetMap(newMap);
                              }
                              if (state is BudgetPeriodSaving) {
                                List<FixedCostLimit> newFixedCosts = [];
                                List<CategoryLimit> newCategoryLimits = [];

                                List<GlobalKey<FixedFormFieldRowState>> fixedRowKeys = context
                                    .read<FixedCostFieldKeysCubit>()
                                    .state;
                                List<GlobalKey<CategoryBoxState>> categoryBoxKeys = context
                                    .read<CategoryBoxKeysCubit>()
                                    .state;

                                for (final key in fixedRowKeys) {
                                  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(key.currentState!.costController.text)) {
                                    //TODO: send a toast
                                  } else {
                                    newFixedCosts.add(
                                      FixedCostLimit(
                                        name: key.currentState!.labelController.text,
                                        limit: (double.parse(key.currentState!.costController.text) * 100).round(),
                                      ),
                                    );
                                  }
                                }

                                for (final key in categoryBoxKeys) {
                                  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(key.currentState!.controller.text)) {
                                    //TODO: send a toast
                                  } else {
                                    final categoryInfo = key.currentState!.widget.categoryLimitInfo;
                                    newCategoryLimits.add(
                                      CategoryLimit(
                                        categoryBudgetLimitId: categoryInfo.categoryBudgetLimitId,
                                        name: categoryInfo.name,
                                        color: categoryInfo.color,
                                        limit: (double.parse(key.currentState!.controller.text) * 100).round(),
                                        isArchived: categoryInfo.isArchived,
                                      ),
                                    );
                                  }
                                }

                                context.read<BudgetSettingsBloc>().add(
                                  BudgetInfoActualSave(
                                    BudgetPeriodInfo(
                                      info: periodInfo!.info,
                                      fixedCostLimits: newFixedCosts,
                                      categoryLimitCosts: newCategoryLimits,
                                    ),
                                  ),
                                );
                                final snackBar = SnackBar(
                                  content: Text('Budget saved', style: Centre.listText, textAlign: TextAlign.center),
                                  backgroundColor: Centre.cardColor,
                                  width: 40.w,
                                  behavior: SnackBarBehavior.floating,
                                  duration: Duration(seconds: 2),
                                );

                                ScaffoldMessenger.of(context).showSnackBar(snackBar);
                                context.read<SpendingOverviewBloc>().add(BudgetPeriodsUpdated());
                              }
                            },
                            child: BlocBuilder<CategoryBoxKeysCubit, List<GlobalKey<CategoryBoxState>>>(
                              builder: (_, categoryBoxKeys) {
                                return BlocBuilder<CategoryBoxTextsCubit, Map<String, String>>(
                                  builder: (_, categoryBoxTexts) {
                                    return Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 3.w,
                                      runSpacing: 5.h,
                                      children: [
                                        for (int i = 0; i < periodInfo!.categoryLimitCosts.length; i++)
                                          CategoryBox(
                                            key: categoryBoxKeys[i],

                                            categoryLimitInfo: periodInfo!.categoryLimitCosts[i],
                                          ),
                                      ],
                                    );
                                  },
                                );
                              },
                            ),
                          ),

                          SizedBox(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 2.h : 18.h),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
