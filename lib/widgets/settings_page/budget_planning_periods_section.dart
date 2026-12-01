import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/month_year_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class BudgetPeriodsSection extends StatefulWidget {
  const BudgetPeriodsSection({super.key});

  @override
  State<BudgetPeriodsSection> createState() => _BudgetPeriodsSectionState();
}

class _BudgetPeriodsSectionState extends State<BudgetPeriodsSection> {
  // Really jank, maybe change later
  // first date is result, can be null
  // second date is a bool, whether or not dateResult is start or end, DateTime.now() or null
  final ValueNotifier<List<DateTime?>> addingYearMonthResults = ValueNotifier<List<DateTime?>>([null, null]);

  @override
  void initState() {
    super.initState();
    addingYearMonthResults.addListener(() {
      context.read<AddingDateRangeCubit>().updateDate(
        addingYearMonthResults.value.first,
        addingYearMonthResults.value.last != null,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsBloc, SettingsState>(
      listener: (context, state) {
        if (state is SettingsPeriodsUpdated) {
          context.read<BudgetSettingsBloc>().add(BudgetSettingsRefresh());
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
            for (int i = 0; i < allPeriods.length; i++)
              Container(
                padding: EdgeInsets.symmetric(vertical: 1.h),
                margin: EdgeInsets.symmetric(horizontal: 12.w),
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
                    Spacer(),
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
                                child: DeleteConfirmationDialog(type: DeletingFrom.transactions, id: allPeriods[i].id),
                              );
                            },
                          );
                        },

                        child: Ink(
                          child: Padding(
                            padding: EdgeInsets.all(2.w),
                            child: Icon(Icons.delete, size: 5.w, color: Centre.primaryColor),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            SizedBox(height: 1.5.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Spacer(),

                MonthYearAddingRangeButton(isStartDate: true, dialogResult: addingYearMonthResults),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2.w),
                  child: Icon(Icons.chevron_right, size: 5.w, color: Centre.offWhite),
                ),
                MonthYearAddingRangeButton(isStartDate: false, dialogResult: addingYearMonthResults),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 5.w),
                      child: CustomIconButton(
                        onTap: () {},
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
