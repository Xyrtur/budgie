import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/models/expense_plan_models.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/dialogs/dialog_textfield.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/choose_color_button.dart';
import 'package:budgie/widgets/settings_page/month_year_picker.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class EditPlanEntryDialog extends StatelessWidget {
  final ExpensePlanEntry? record;
  final String? title;
  final int? planId;
  EditPlanEntryDialog.entry({super.key, required this.record}) : title = null, planId = null;
  EditPlanEntryDialog.titleInfo({super.key, required this.title, required this.planId}) : record = null;

  final formKey = GlobalKey<FormState>();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final ValueNotifier<DateTime?> startDateResult = ValueNotifier<DateTime?>(null);
  final ValueNotifier<DateTime?> endDateResult = ValueNotifier<DateTime?>(null);

  @override
  Widget build(BuildContext context) {
    nameController.text = record?.entry.name ?? title!;
    amountController.text = (record?.entry.amount ?? 0).toStringAsFixed(2);

    startDateResult.addListener(() {
      context.read<DatesSelectedCubit>().updateStart(date: startDateResult.value);
    });
    endDateResult.addListener(() {
      context.read<DatesSelectedCubit>().updateEnd(date: endDateResult.value);
    });

    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      backgroundColor: Centre.dialogBgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      elevation: 1,
      insetPadding: EdgeInsets.symmetric(horizontal: record != null ? 0 : 15.w),
      content: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (_, settingsState) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: ConditionalWarmFilter(
              enabled: settingsState.appSetting.warmModeToggled,
              child: Material(
                color: Centre.dialogBgColor,
                borderRadius: BorderRadius.circular(30),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 3.w),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 4.w),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF232536),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: DialogInfoTextField(isName: true, controller: nameController),
                                ),
                              ),
                              if (record != null) ...[
                                SizedBox(width: 3.w),
                                CustomIconButton(
                                  onTap: () {
                                    showDialog<bool>(
                                      context: context,
                                      builder: (BuildContext _) {
                                        return BlocProvider.value(
                                          value: context.read<ExpensePlanBloc>(),
                                          child: DeleteConfirmationDialog(
                                            type: DeletingFrom.transactions,
                                            id: record!.entry.id,
                                            secondId: record!.entry.planId,
                                          ),
                                        );
                                      },
                                    ).then((val) {
                                      if (val ?? false) {
                                        if (!context.mounted) return;
                                        Navigator.pop(context);
                                      }
                                    });
                                  },
                                  child: Icon(Icons.delete, size: 6.w, color: Centre.primaryColor),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: record?.entry.recordType == RecordType.sectionTitle ? 1.h : 3.h),
                        if (title != null) ...[
                          DatePickerRow(startDateResult: startDateResult, endDateResult: endDateResult, isTitle: true),
                        ],
                        if (record != null) ...[
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5.w),
                            child: Row(
                              children: [
                                Text("Colors:", style: Centre.semiTitleText),
                                SizedBox(width: 3.w),
                                Container(
                                  padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 3.w),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF232536),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: ChooseColorBtn(
                                    inExpensePlansPage: true,
                                    planId: record?.entry.planId,
                                    editingEntryColors: true,
                                    entryId: record?.entry.id,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 1.h),

                          DatePickerRow(
                            startDateResult: startDateResult,
                            endDateResult: endDateResult,
                            isTitle: title != null,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.5.h),
                            child: Row(
                              children: [
                                Text("Amount:", style: Centre.semiTitleText),
                                SizedBox(width: 3.w),

                                Container(
                                  padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 3.w),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF232536),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  width: 27.w,
                                  child: DialogInfoTextField(isName: false, controller: amountController),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (record?.entry.recordType == RecordType.sectionTitle) ...[
                                CustomIconButton(
                                  onTap: () {
                                    context.read<ExpensePlanBloc>().add(
                                      PlanEntryDelete(entryId: record!.entry.id, planId: record!.entry.planId),
                                    );
                                    Navigator.pop(context);
                                  },
                                  child: Icon(Icons.delete, size: 6.w, color: Centre.primaryColor),
                                ),
                                Spacer(),
                              ],
                              CustomIconButton(
                                onTap: () {
                                  Navigator.pop(context);
                                },
                                child: Icon(Icons.close, size: 6.w, color: Centre.primaryColor),
                              ),
                              SizedBox(width: 3.w),

                              CustomIconButton(
                                onTap: () {
                                  if (formKey.currentState!.validate()) {
                                    if (title != null) {
                                      if (context.read<DatesSelectedCubit>().dates.first == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Please choose starting date', style: Centre.listText),
                                            behavior: SnackBarBehavior.floating, // Makes it float like a toast
                                            duration: const Duration(seconds: 2), // Auto-dismisses
                                          ),
                                        );
                                        return;
                                      }
                                      context.read<ExpensePlanBloc>().add(
                                        PlanEdit(
                                          planId: planId!,
                                          name: nameController.text,
                                          startDate: context.read<DatesSelectedCubit>().dates.first!,
                                          endDate:
                                              context.read<DatesSelectedCubit>().dates.last ??
                                              context.read<DatesSelectedCubit>().dates.first!,
                                        ),
                                      );
                                    } else {
                                      context.read<ExpensePlanBloc>().add(
                                        PlanEntryEdit(
                                          entry: PlanEntry(
                                            id: record!.entry.id,
                                            name: nameController.text,
                                            amount: (double.parse(amountController.text) * 100).round(),
                                            startDate: context.read<DatesSelectedCubit>().dates.first,
                                            endDate: context.read<DatesSelectedCubit>().dates.last,
                                            position: record!.entry.position,
                                            recordType: record!.entry.recordType,
                                            planId: record!.entry.planId,
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: Icon(Icons.check, size: 6.w, color: Centre.primaryColor),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

class DatePickerRow extends StatelessWidget {
  final ValueNotifier<DateTime?> startDateResult;
  final ValueNotifier<DateTime?> endDateResult;
  final bool isTitle;
  const DatePickerRow({super.key, required this.startDateResult, required this.endDateResult, required this.isTitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 5.w),
      padding: EdgeInsets.symmetric(vertical: 1.5.h),
      decoration: isTitle
          ? null
          : BoxDecoration(color: const Color(0xFF232536), borderRadius: BorderRadius.circular(7)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                children: [
                  isTitle ? SizedBox() : Text("Start Date", style: Centre.semiTitleText),
                  CustomIconButton(
                    onTap: () async {
                      if (isTitle) {
                        // Stops focus from going back to text fields after dialog closes
                        FocusManager.instance.primaryFocus?.unfocus();

                        showDialog(
                          context: context,
                          builder: (_) => BlocProvider<SettingsBloc>.value(
                            value: context.read<SettingsBloc>(),
                            child: CustomMonthPicker(dateSelected: context.read<DatesSelectedCubit>().state.first),
                          ),
                        ).then((date) {
                          startDateResult.value = date;
                        });
                      } else {
                        // Stops focus from going back to text fields after dialog closes
                        FocusManager.instance.primaryFocus?.unfocus();

                        List<DateTime?>? results = await showCalendarDatePicker2Dialog(
                          dialogBackgroundColor: Centre.dialogBgColor,
                          barrierColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(40),
                          context: context,
                          config: CalendarDatePicker2WithActionButtonsConfig(
                            weekdayLabelTextStyle: Centre.semiTitle2Text.copyWith(color: Centre.accentColor),
                            controlsTextStyle: Centre.semiTitle2Text,
                            gapBetweenCalendarAndButtons: 0,
                            closeDialogOnCancelTapped: true,
                            cancelButtonTextStyle: Centre.semiTitle2Text,
                            okButton: Container(
                              margin: EdgeInsets.only(right: 3.w),
                              child: Text("OK", style: Centre.semiTitle2Text),
                            ),
                            dayTextStyle: Centre.listText,
                            calendarType: CalendarDatePicker2Type.single,
                            centerAlignModePicker: true,
                            modePickerBuilder:
                                ({
                                  required DateTime monthDate,
                                  required CalendarDatePicker2Mode viewMode,
                                  bool? isMonthPicker,
                                }) {
                                  if (isMonthPicker ?? false) {
                                    return Center(
                                      child: Text(DateFormat('   MMMM').format(monthDate), style: Centre.semiTitleText),
                                    );
                                  }

                                  return const SizedBox.shrink();
                                },
                            firstDate: DateTime.now().subtract(Duration(days: 365)),
                            lastDate: DateTime.now().add(Duration(days: 365)),
                            currentDate: DateTime.now(),
                            selectedDayTextStyle: Centre.listText.copyWith(color: Colors.black),
                            selectedDayHighlightColor: Centre.primaryColor,
                          ),
                          dialogSize: Size(85.w, 53.h),
                          value: [context.read<DatesSelectedCubit>().state.last],
                        );
                        startDateResult.value = results?.first;
                      }
                    },
                    child: Icon(Icons.calendar_month, size: 6.w, color: Centre.primaryColor),
                  ),
                  SizedBox(height: 0.5.h),
                  BlocBuilder<DatesSelectedCubit, List<DateTime?>>(
                    builder: (_, dateChosen) {
                      return Text(
                        dateChosen.first != null
                            ? DateFormat(isTitle ? 'MMM, y' : 'MMM d').format(dateChosen.first!)
                            : "N/A",
                        style: Centre.semiTitle2Text,
                      );
                    },
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.w),
                child: Icon(Icons.chevron_right, size: 6.w, color: Centre.offWhite),
              ),
              Column(
                children: [
                  isTitle ? SizedBox() : Text("End Date", style: Centre.semiTitleText),
                  CustomIconButton(
                    onTap: () async {
                      if (isTitle) {
                        // Stops focus from going back to text fields after dialog closes
                        FocusManager.instance.primaryFocus?.unfocus();

                        showDialog(
                          context: context,
                          builder: (_) => BlocProvider<SettingsBloc>.value(
                            value: context.read<SettingsBloc>(),
                            child: CustomMonthPicker(dateSelected: context.read<DatesSelectedCubit>().state.last),
                          ),
                        ).then((date) {
                          endDateResult.value = date;
                        });
                      } else {
                        // Stops focus from going back to text fields after dialog closes
                        FocusManager.instance.primaryFocus?.unfocus();

                        List<DateTime?>? results = await showCalendarDatePicker2Dialog(
                          dialogBackgroundColor: Centre.dialogBgColor,
                          barrierColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(40),
                          context: context,
                          config: CalendarDatePicker2WithActionButtonsConfig(
                            weekdayLabelTextStyle: Centre.semiTitle2Text.copyWith(color: Centre.accentColor),
                            controlsTextStyle: Centre.semiTitle2Text,
                            gapBetweenCalendarAndButtons: 0,
                            closeDialogOnCancelTapped: true,
                            cancelButtonTextStyle: Centre.semiTitle2Text,
                            okButton: Container(
                              margin: EdgeInsets.only(right: 3.w),
                              child: Text("OK", style: Centre.semiTitle2Text),
                            ),
                            dayTextStyle: Centre.listText,
                            calendarType: CalendarDatePicker2Type.single,
                            centerAlignModePicker: true,
                            modePickerBuilder:
                                ({
                                  required DateTime monthDate,
                                  required CalendarDatePicker2Mode viewMode,
                                  bool? isMonthPicker,
                                }) {
                                  if (isMonthPicker ?? false) {
                                    return Center(
                                      child: Text(DateFormat('   MMMM').format(monthDate), style: Centre.semiTitleText),
                                    );
                                  }

                                  return const SizedBox.shrink();
                                },
                            firstDate: DateTime.now().subtract(Duration(days: 365)),
                            lastDate: DateTime.now().add(Duration(days: 365)),
                            currentDate: DateTime.now(),
                            selectedDayTextStyle: Centre.listText.copyWith(color: Colors.black),
                            selectedDayHighlightColor: Centre.primaryColor,
                          ),
                          dialogSize: Size(85.w, 53.h),
                          value: [context.read<DatesSelectedCubit>().state.last],
                        );
                        endDateResult.value = results?.first;
                      }
                    },
                    child: Icon(Icons.calendar_month, size: 6.w, color: Centre.primaryColor),
                  ),
                  SizedBox(height: 0.5.h),
                  BlocBuilder<DatesSelectedCubit, List<DateTime?>>(
                    builder: (_, dateChosen) {
                      return Text(
                        dateChosen.last != null
                            ? DateFormat(isTitle ? 'MMM, y' : 'MMM d').format(dateChosen.last!)
                            : "N/A",
                        style: Centre.semiTitle2Text,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              splashColor: Centre.bgSplashColor,
              borderRadius: BorderRadius.circular(30),
              onTap: () {
                endDateResult.value = null;
                startDateResult.value = null;
              },

              child: Ink(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 1.5.w, vertical: 2.w),
                  child: Text("Clear Dates", style: Centre.listText),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
