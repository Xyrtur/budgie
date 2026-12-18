import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_date_pickers/flutter_date_pickers.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class CustomMonthPicker extends StatefulWidget {
  final DateTime? dateSelected;
  final bool? isEndDate;
  const CustomMonthPicker({super.key, this.dateSelected, this.isEndDate});

  @override
  State<CustomMonthPicker> createState() => CustomMonthPickerState();
}

class CustomMonthPickerState extends State<CustomMonthPicker> {
  DateTime dateChosen = DateTime.now();

  @override
  void initState() {
    super.initState();

    dateChosen = widget.dateSelected ?? DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      backgroundColor: Centre.dialogBgColor,
      elevation: 1,
      content: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (_, settingsState) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: ConditionalWarmFilter(
              enabled: settingsState.appSetting.warmModeToggled,
              child: Material(
                borderRadius: BorderRadius.circular(30),
                color: Centre.dialogBgColor,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 30.h,
                        child: MonthPicker.single(
                          datePickerStyles: DatePickerStyles(
                            currentDateStyle: Centre.semiTitle2Text.copyWith(color: Centre.accentColor),
                            displayedPeriodTitle: Centre.semiTitle2Text,
                            defaultDateTextStyle: Centre.semiTitle2Text,
                            selectedDateStyle: Centre.semiTitle2Text,
                            selectedSingleDateDecoration: BoxDecoration(
                              color: Colors.transparent,
                              border: Border.all(color: Centre.accentColor),
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          selectedDate: dateChosen,

                          onChanged: (value) {
                            setState(() {
                              dateChosen = value;
                            });
                          },
                          firstDate: DateTime.now().subtract(Duration(days: 700)),
                          lastDate: DateTime.now().add(Duration(days: 700)),
                        ),
                      ),
                      // Return null if no change, [] empty list means until Current (only for end date option)
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context, null);
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 3.w),
                              child: Text("CANCEL", style: Centre.semiTitle2Text.copyWith(color: Centre.primaryColor)),
                            ),
                          ),
                          widget.isEndDate ?? false
                              ? TextButton(
                                  onPressed: () {
                                    Navigator.pop(context, []);
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 3.w),
                                    child: Text(
                                      "CURRENT",
                                      style: Centre.semiTitle2Text.copyWith(color: Centre.primaryColor),
                                    ),
                                  ),
                                )
                              : SizedBox(),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context, [dateChosen]);
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 3.w),
                              child: Text("OK", style: Centre.semiTitle2Text.copyWith(color: Centre.primaryColor)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MonthYearAddingRangeButton extends StatelessWidget {
  final bool isStartDate;
  final ValueNotifier<List<DateTime?>> dialogResult;
  const MonthYearAddingRangeButton({super.key, required this.isStartDate, required this.dialogResult});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddingDateRangeCubit, List<DateTime?>>(
      builder: (_, newDates) {
        return newDates[isStartDate ? 0 : 1] == null
            ? CustomIconButton(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => BlocProvider<SettingsBloc>.value(
                      value: context.read<SettingsBloc>(),
                      child: CustomMonthPicker(dateSelected: null, isEndDate: !isStartDate),
                    ),
                  ).then((date) {
                    dialogResult.value = isStartDate ? [date, DateTime.now()] : [date, null];
                  });
                },
                child: Icon(Icons.calendar_month, size: 6.w, color: Centre.primaryColor),
              )
            : GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => BlocProvider<SettingsBloc>.value(
                      value: context.read<SettingsBloc>(),
                      child: CustomMonthPicker(dateSelected: newDates[isStartDate ? 0 : 1], isEndDate: !isStartDate),
                    ),
                  ).then((date) {
                    dialogResult.value = isStartDate ? [date, DateTime.now()] : [date, null];
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isStartDate ? "Start" : "End",
                      style: Centre.listText.copyWith(fontSize: 13.5.sp),
                      textAlign: TextAlign.start,
                    ),

                    Container(
                      padding: EdgeInsets.only(left: 2.w, right: 2.w, bottom: 2.w),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: Centre.offWhite, width: 1)),
                      ),
                      child: Text(DateFormat('yMMM').format(newDates[isStartDate ? 0 : 1]!), style: Centre.listText),
                    ),
                  ],
                ),
              );
      },
    );
  }
}

class MonthYearEditingRangeButton extends StatelessWidget {
  final DateTime? date;
  final int periodId;
  final bool isStartDate;
  const MonthYearEditingRangeButton({super.key, required this.periodId, required this.isStartDate, required this.date});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => BlocProvider<SettingsBloc>.value(
            value: context.read<SettingsBloc>(),
            child: CustomMonthPicker(dateSelected: date, isEndDate: !isStartDate),
          ),
        ).then((date) {
          if (date != null) {
            if (!context.mounted) return;

            context.read<SettingsBloc>().add(
              AddEditPeriod(
                period: BudgetPeriodsCompanion(
                  id: Value(periodId),
                  startDate: isStartDate ? Value(date.first) : Value.absent(),
                  endDate: isStartDate ? Value.absent() : Value(date.isEmpty ? null : date.first),
                ),
              ),
            );
          }
        });
      },
      child: Container(
        padding: isStartDate ? EdgeInsets.only(left: 12.w) : EdgeInsets.only(right: 12.w),
        color: Colors.transparent,
        child: !isStartDate && date == null
            ? Text("Current")
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isStartDate ? "Start" : "End",
                    style: Centre.listText.copyWith(fontSize: 13.5.sp),
                    textAlign: TextAlign.start,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2.w),
                    child: Text(DateFormat('yMMM').format(date!), style: Centre.listText),
                  ),
                ],
              ),
      ),
    );
  }
}
