import 'dart:ui';

import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/datetime_ext.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/dialogs/edit_plan_entry_dialog.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/choose_color_button.dart';
import 'package:budgie/widgets/expense_planning_page/draggable_expense_record.dart';
import 'package:budgie/widgets/expense_planning_page/expense_record_bucket.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class ExpensePlanningPage extends StatelessWidget {
  const ExpensePlanningPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Scaffold(
        backgroundColor: Centre.bgColor,
        body: BlocConsumer<ExpensePlanBloc, ExpensePlanState>(
          listener: (_, state) {
            if (state is AllPlansLoaded) {
              Navigator.pop(context);
            }
          },
          buildWhen: (previous, current) => current is ExpensePlanOpened,
          builder: (_, state) {
            (state as ExpensePlanOpened);
            return Stack(
              children: [
                DragTarget<PlanEntriesCompanion>(
                  onAcceptWithDetails: (details) {
                    context.read<ExpensePlanBloc>().add(
                      PlanEntryAdd(
                        entry: details.data.copyWith(position: Value(state.plan.planEntries.length)),
                        toEndOfList: true,
                      ),
                    );
                  },
                  builder: (_, candidateData, rejectedData) {
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 5.w),
                      child: SingleChildScrollView(
                        child: Stack(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 3.h),
                              child: CustomIconButton(
                                onTap: () {
                                  Navigator.pop(context);
                                },
                                child: Icon(Icons.arrow_back, size: 6.w, color: Centre.primaryColor),
                              ),
                            ),
                            Align(
                              alignment: AlignmentGeometry.topRight,
                              child: Padding(
                                padding: EdgeInsets.only(top: 3.h),
                                child: CustomIconButton(
                                  onTap: () {
                                    showDialog<bool>(
                                      context: context,
                                      builder: (BuildContext _) {
                                        return BlocProvider.value(
                                          value: context.read<ExpensePlanBloc>(),
                                          child: DeleteConfirmationDialog(
                                            type: DeletingFrom.transactions,
                                            id: state.plan.planId,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  child: Icon(Icons.delete, size: 6.w, color: Centre.primaryColor),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(height: 5.h),
                                GestureDetector(
                                  onTap: () {
                                    showDialog(
                                      context: context,
                                      builder: (_) {
                                        return MultiBlocProvider(
                                          providers: [
                                            BlocProvider<DatesSelectedCubit>(
                                              create: (context) =>
                                                  DatesSelectedCubit(dates: [state.plan.startDate, state.plan.endDate]),
                                            ),
                                            BlocProvider.value(value: context.read<SettingsBloc>()),
                                          ],
                                          child: EditPlanEntryDialog.titleInfo(
                                            title: state.plan.name,
                                            planId: state.plan.planId,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,

                                    children: [
                                      Center(child: Text(state.plan.name, style: Centre.bigTitleText)),
                                      Center(
                                        child: Text(
                                          state.plan.startDate.isSameDate(other: state.plan.endDate)
                                              ? DateFormat('MMM, y').format(state.plan.startDate)
                                              : "${DateFormat('MMM, y').format(state.plan.startDate)} - ${DateFormat('MMM, y').format(state.plan.endDate)}",
                                          style: Centre.titleText.copyWith(color: Colors.grey),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                ReorderableListView.builder(
                                  itemCount: state.plan.planEntries.length,
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  buildDefaultDragHandles: false,
                                  proxyDecorator: (child, index, animation) {
                                    return AnimatedBuilder(
                                      animation: animation,
                                      builder: (BuildContext context, Widget? child) {
                                        final double animValue = Curves.easeInOut.transform(animation.value);
                                        final double elevation = lerpDouble(1, 6, animValue)!;
                                        final double scale = lerpDouble(1, 1.02, animValue)!;
                                        return Transform.scale(
                                          scale: scale,
                                          // Create a Card based on the color and the content of the dragged one
                                          // and set its elevation to the animated value.
                                          child: Card(elevation: elevation, color: Centre.dialogBgColor, child: child),
                                        );
                                      },
                                      child: child,
                                    );
                                  },

                                  onReorderItem: (oldIndex, newIndex) {
                                    final newList = [...state.plan.planEntries];
                                    final movedItem = state.plan.planEntries.removeAt(oldIndex);
                                    newList.insert(newIndex, movedItem);
                                    context.read<ExpensePlanBloc>().add(
                                      EntriesReorder(newList: newList, planId: state.plan.planId),
                                    );
                                  },
                                  itemBuilder: (BuildContext _, int index) {
                                    return state.plan.planEntries[index].entry.recordType == RecordType.sectionTotal
                                        ? DraggableRecord(
                                            key: ValueKey(index),

                                            record: state.plan.planEntries[index],
                                            onTap: () {
                                              showDialog(
                                                context: context,
                                                builder: (_) {
                                                  return BlocProvider.value(
                                                    value: context.read<SettingsBloc>(),
                                                    child: EditPlanEntryDialog.entry(
                                                      record: state.plan.planEntries[index],
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                            contents: [
                                              SizedBox(width: 3.w),
                                              BlocProvider<ChooseColorCubit>(
                                                create: (context) =>
                                                    ChooseColorCubit(state.plan.planEntries[index].colors),
                                                child: ChooseColorBtn(
                                                  inExpensePlansPage: true,
                                                  editingEntryColors: false,
                                                  planId: state.plan.planId,
                                                  entryId: state.plan.planEntries[index].entry.id,
                                                ),
                                              ),
                                              SizedBox(width: 3.w),
                                              Expanded(
                                                child: Container(
                                                  color: Colors.transparent,
                                                  height: 4.h,
                                                  child: Center(
                                                    child: DottedLine(dashGapLength: 1.5.w, dashColor: Colors.grey),
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                " ${(state.plan.planEntries[index].entry.amount! / 100).toStringAsFixed(2)}",
                                                style: Centre.semiTitle2Text,
                                              ),
                                            ],
                                          )
                                        : state.plan.planEntries[index].entry.recordType == RecordType.entry
                                        ? DraggableRecord(
                                            key: ValueKey(index),
                                            record: state.plan.planEntries[index],

                                            onTap: () {
                                              showDialog(
                                                context: context,
                                                builder: (BuildContext _) {
                                                  return MultiBlocProvider(
                                                    providers: [
                                                      BlocProvider<ChooseColorCubit>(
                                                        create: (context) =>
                                                            ChooseColorCubit(state.plan.planEntries[index].colors),
                                                      ),
                                                      BlocProvider<DatesSelectedCubit>(
                                                        create: (context) => DatesSelectedCubit(
                                                          dates: [
                                                            state.plan.planEntries[index].entry.startDate,
                                                            state.plan.planEntries[index].entry.endDate,
                                                          ],
                                                        ),
                                                      ),

                                                      BlocProvider.value(value: context.read<SettingsBloc>()),
                                                    ],
                                                    child: EditPlanEntryDialog.entry(
                                                      record: state.plan.planEntries[index],
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                            contents: [
                                              state.plan.planEntries[index].entry.startDate != null
                                                  ? Container(
                                                      margin: EdgeInsets.only(left: 2.w),
                                                      padding: EdgeInsetsGeometry.symmetric(
                                                        horizontal: 2.w,
                                                        vertical: 0.5.h,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        border: BoxBorder.all(
                                                          color: Color(state.plan.planEntries[index].colors[0]),
                                                        ),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Text(
                                                        "${DateFormat('MMM d').format(state.plan.planEntries[index].entry.startDate!)}${(state.plan.planEntries[index].entry.endDate == null) ? "" : " - ${DateFormat('MMM d').format(state.plan.planEntries[index].entry.endDate!)}"}",
                                                        style: Centre.listText,
                                                      ),
                                                    )
                                                  : SizedBox(),
                                              Spacer(),
                                              Text(
                                                (state.plan.planEntries[index].entry.amount! / 100).toStringAsFixed(2),
                                                style: Centre.semiTitle2Text,
                                              ),
                                            ],
                                          )
                                        : DraggableRecord(
                                            key: ValueKey(index),
                                            record: state.plan.planEntries[index],

                                            onTap: () {
                                              showDialog(
                                                context: context,
                                                builder: (_) {
                                                  return BlocProvider.value(
                                                    value: context.read<SettingsBloc>(),
                                                    child: EditPlanEntryDialog.entry(
                                                      record: state.plan.planEntries[index],
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                            contents: [
                                              SizedBox(width: 3.w),
                                              Expanded(
                                                child: Container(
                                                  color: Colors.transparent,
                                                  height: 4.h,
                                                  child: Center(
                                                    child: DottedLine(dashGapLength: 1.5.w, dashColor: Colors.grey),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                  },
                                ),
                                SizedBox(height: 30.h),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                Align(
                  alignment: AlignmentGeometry.bottomRight,
                  child: Container(
                    margin: EdgeInsets.only(right: 5.w, bottom: 5.h),
                    padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.5.h),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: BoxBorder.all(color: Centre.secondaryColor, width: 0.2.w),
                      color: Centre.cardColor,
                      boxShadow: [
                        BoxShadow(color: Centre.shadowbgColor, offset: Offset(0, 2), blurRadius: 6, spreadRadius: 0),
                      ],
                    ),
                    child: Text("Total      \$5,678.34", style: Centre.semiTitle2Text),
                  ),
                ),

                Align(
                  alignment: AlignmentGeometry.bottomLeft,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 5.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RecordBucket(
                          planId: state.plan.planId,
                          type: RecordType.sectionTotal,
                          feedback: Row(
                            children: [
                              Text("Total", style: Centre.semiTitle2Text),
                              SizedBox(width: 3.w),
                              Container(
                                margin: EdgeInsets.only(right: 2.w),
                                width: 6.w,
                                height: 6.w,
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                  borderRadius: BorderRadius.all(Radius.circular(5)),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  color: Colors.transparent,
                                  height: 4.h,
                                  child: Center(
                                    child: DottedLine(dashGapLength: 1.5.w, dashColor: Colors.grey),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          bucketName: "Total",
                        ),
                        RecordBucket(
                          planId: state.plan.planId,
                          type: RecordType.entry,
                          feedback: Row(
                            children: [
                              Text("Placeholder Entry", style: Centre.semiTitle2Text),
                              Spacer(),
                              Text("\$123.45", style: Centre.semiTitle2Text),
                            ],
                          ),
                          bucketName: "Entries",
                        ),

                        RecordBucket(
                          planId: state.plan.planId,
                          type: RecordType.sectionTitle,
                          feedback: Row(
                            children: [
                              Text("Placeholder Section", style: Centre.semiTitle2Text),
                              SizedBox(width: 3.w),

                              Expanded(
                                child: Container(
                                  color: Colors.transparent,
                                  height: 2.h,
                                  child: Center(
                                    child: DottedLine(dashGapLength: 1.5.w, dashColor: Colors.grey),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          bucketName: "Sections",
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
