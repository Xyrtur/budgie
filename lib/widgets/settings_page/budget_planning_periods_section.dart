import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/month_year_picker.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class BudgetPeriodsSection extends StatelessWidget {
  const BudgetPeriodsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsBloc, SettingsState>(
      listener: (context, state) {
        if (state is SettingsPeriodsUpdated) {
          context.read<BudgetSettingsBloc>().add(BudgetSettingsRefresh());
          context.read<SpendingOverviewBloc>().add(BudgetPeriodsUpdated());
        }
      },
      buildWhen: (previous, current) => current is SettingsInitial || current is SettingsPeriodsUpdated,
      builder: (_, settingsState) {
        List<BudgetPeriod> allPeriods = settingsState.availablePeriods;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Edit Budget Periods", style: Centre.semiTitleText),
            SizedBox(height: 0.5.h),

            Divider(),
            Text(
              "Tap to change start and end dates of each period",
              style: Centre.listText.copyWith(fontSize: 15.sp, fontStyle: FontStyle.italic),
            ),
            SizedBox(height: 2.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < allPeriods.length; i++)
                      Container(
                        margin: EdgeInsets.only(left: 15.w),
                        padding: EdgeInsets.symmetric(vertical: 1.h),
                        width: 60.w,
                        decoration: BoxDecoration(
                          color: i % 2 == 0 ? Centre.dialogBgColor : Centre.navBarColor,
                          border: i != 2
                              ? Border(
                                  bottom: BorderSide(color: Centre.buttonBorderColor, width: 0.1.h),
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            MonthYearEditingRangeButton(
                              periodId: allPeriods[i].id,
                              isStartDate: true,
                              date: allPeriods[i].startDate,
                            ),
                            SizedBox(width: 5.w),
                            MonthYearEditingRangeButton(
                              periodId: allPeriods[i].id,
                              isStartDate: false,
                              date: allPeriods[i].endDate,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.max,
                  spacing: 1.5.h,
                  children: [
                    for (int i = 0; i < allPeriods.length; i++)
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(30),
                          onTap: () {
                            showDialog<bool>(
                              context: context,
                              builder: (BuildContext _) {
                                return BlocProvider.value(
                                  value: context.read<SettingsBloc>(),
                                  child: DeleteConfirmationDialog(
                                    type: DeletingFrom.budgetPeriods,
                                    id: allPeriods[i].id,
                                  ),
                                );
                              },
                            );
                          },

                          child: Padding(
                            padding: EdgeInsets.only(left: 4.w),
                            child: Ink(
                              child: Padding(
                                padding: EdgeInsets.all(2.w),
                                child: Icon(Icons.delete, size: 5.w, color: Centre.primaryColor),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),

            SizedBox(height: 1.5.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Spacer(),

                MonthYearAddingRangeButton(isStartDate: true),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2.w),
                  child: Icon(Icons.chevron_right, size: 5.w, color: Centre.offWhite),
                ),
                MonthYearAddingRangeButton(isStartDate: false),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 5.w),
                      child: CustomIconButton(
                        onTap: () {
                          final List<DateTime?> dates = context.read<AddingDateRangeCubit>().state;
                          if (dates.first != null && dates.last != null) {
                            if (dates.last!.isAfter(dates.first!)) {
                              context.read<SettingsBloc>().add(
                                AddEditPeriod(
                                  period: BudgetPeriodsCompanion(
                                    startDate: Value(dates.first!),
                                    endDate: Value(dates.last!),
                                  ),
                                ),
                              );
                              context.read<AddingDateRangeCubit>().clear();
                            } else {
                              final snackBar = SnackBar(
                                content: Text('End date must occur after start date', style: Centre.listText),
                                backgroundColor: const Color.fromARGB(255, 128, 75, 75),

                                margin: EdgeInsets.only(bottom: 2.h, left: 4.w, right: 4.w),
                                behavior: SnackBarBehavior.floating,
                              );

                              ScaffoldMessenger.of(context).showSnackBar(snackBar);
                            }
                          } else {
                            final snackBar = SnackBar(
                              content: Text('Please select both dates', style: Centre.listText),
                              backgroundColor: const Color.fromARGB(255, 128, 75, 75),

                              margin: EdgeInsets.only(bottom: 2.h, left: 4.w, right: 4.w),
                              behavior: SnackBarBehavior.floating,
                            );

                            ScaffoldMessenger.of(context).showSnackBar(snackBar);
                          }
                        },
                        child: Icon(Icons.add, size: 5.w, color: Centre.primaryColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
