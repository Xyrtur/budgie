import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/models/expense_plan_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/custom_delayed_drag_listener.dart';
import 'package:budgie/utils/repository.dart';
import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class DraggableRecord extends StatelessWidget {
  final ExpensePlanEntry record;
  final List<Widget> contents;

  final void Function() onTap;

  const DraggableRecord({super.key, required this.record, required this.onTap, required this.contents});

  @override
  Widget build(BuildContext context) {
    return DragTarget<PlanEntriesCompanion>(
      onAcceptWithDetails: (details) {
        context.read<ExpensePlanBloc>().add(
          PlanEntryAdd(entry: details.data.copyWith(position: Value(record.entry.position + 1)), toEndOfList: false),
        );
      },
      builder: (context, candidateData, rejectedData) {
        return GestureDetector(
          onTap: onTap,
          child: CustomDelayedDragStartListener(
            index: record.entry.position,
            child: Container(
              margin: EdgeInsets.symmetric(vertical: 1.h, horizontal: 2.w),
              padding: EdgeInsets.symmetric(horizontal: record.entry.recordType == RecordType.entry ? 3.w : 0),
              decoration: record.entry.recordType == RecordType.entry
                  ? BoxDecoration(
                      border: record.colors.isNotEmpty ? BoxBorder.all(color: Color(record.colors[0])) : null,
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,

              child: Stack(
                children: [
                  record.entry.recordType == RecordType.entry
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int colorInt in record.colors.sublist(record.colors.length > 1 ? 1 : 0))
                              Container(
                                margin: EdgeInsets.only(
                                  top: record.entry.startDate == null ? 0.8.h : 1.3.h,
                                  right: 2.w,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(colorInt),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                height: 0.4.h,
                                width: 8.w,
                              ),
                          ],
                        )
                      : SizedBox(),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: record.entry.recordType == RecordType.entry ? 1.5.h : 1.h),
                    child: Row(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(minWidth: record.entry.recordType == RecordType.entry ? 20.w : 0),
                          child: Text(record.entry.name, style: Centre.semiTitle2Text),
                        ),

                        ...contents,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
