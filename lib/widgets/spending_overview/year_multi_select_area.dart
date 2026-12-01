import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/widgets/dialogs/multi_year_picker_dialog.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class YearMultiSelectArea extends StatefulWidget {
  final bool isPortrait;
  final Map<int, bool> yearsSelected;
  final bool expandWithinRow;
  const YearMultiSelectArea({
    super.key,
    required this.isPortrait,
    required this.expandWithinRow,
    required this.yearsSelected,
  });

  @override
  State<YearMultiSelectArea> createState() => _YearMultiSelectAreaState();
}

class _YearMultiSelectAreaState extends State<YearMultiSelectArea> {
  final ScrollController yearScrollController = ScrollController();

  @override
  void dispose() {
    yearScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Wanted to return both icon button and scrolling area in one widget, so had to wrap with expanded + row
    return Expanded(
      flex: widget.expandWithinRow ? 1 : 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomIconButton(
            onTap: () {
              showDialog(
                context: context,
                builder: (_) => MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: context.read<SpendingOverviewBloc>()),
                    BlocProvider.value(value: context.read<SettingsBloc>()),
                  ],
                  child: MultiYearPickerDialog(
                    startYear: 2025,
                    endYear: 2035,
                    initialYears: widget.yearsSelected.keys.toList(), // pre-selected items
                    isPortrait: widget.isPortrait,
                  ),
                ),
              );
            },
            child: Icon(Icons.calendar_month, size: 6.w, color: Centre.primaryColor),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: ScrollbarTheme(
              data: ScrollbarThemeData(
                thumbColor: WidgetStateProperty.all(Centre.dialogBgColor),
                trackBorderColor: WidgetStateProperty.all(Centre.scrollTrackColor),
                thickness: WidgetStateProperty.all(4.0),
                radius: const Radius.circular(8),
                trackColor: WidgetStateProperty.all(Centre.scrollTrackColor),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.w),
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: Scrollbar(
                    thumbVisibility: true,
                    trackVisibility: true,

                    controller: yearScrollController,
                    child: SingleChildScrollView(
                      controller: yearScrollController,
                      scrollDirection: Axis.horizontal,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: widget.isPortrait ? 2.h : 1.5.h),
                        child: Row(
                          spacing: 5.w,

                          children: [
                            for (MapEntry<int, bool> e in widget.yearsSelected.entries)
                              GestureDetector(
                                onTap: () =>
                                    context.read<SpendingOverviewBloc>().add(GraphOverviewToggleYear(year: e.key)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(e.key.toString(), style: Centre.listText),

                                    Container(
                                      height: 4.5.w,
                                      width: 4.5.w,
                                      margin: EdgeInsets.only(top: 0.5.h),
                                      decoration: BoxDecoration(
                                        color: e.value ? Centre.secondaryColor : Colors.transparent,
                                        borderRadius: BorderRadius.circular(3),
                                        border: BoxBorder.all(width: 1.5, color: Centre.secondaryColor),
                                      ),
                                      child: e.value ? Icon(Icons.check, size: 4.w, color: Centre.offWhite) : null,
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
