import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class MultiYearPickerDialog extends StatefulWidget {
  final List<int> initialYears;
  final bool isPortrait;
  const MultiYearPickerDialog({super.key, required this.initialYears, required this.isPortrait});

  @override
  State<MultiYearPickerDialog> createState() => _MultiYearPickerDialogState();
}

class _MultiYearPickerDialogState extends State<MultiYearPickerDialog> {
  List<int> years = [];
  final List<int> yearsSelected = [];

  @override
  void initState() {
    super.initState();
    yearsSelected.addAll(widget.initialYears);
  }

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: widget.isPortrait ? 0 : 1,
      child: AlertDialog(
        contentPadding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
        backgroundColor: Centre.dialogBgColor,
        elevation: 0,
        content: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (_, settingsState) {
            return BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
              builder: (_, state) {
                if (state is! GraphLoadingState) {
                  years = List<int>.generate(
                    state.finalTxnYear - state.startTxnYear + 1,
                    (index) => state.startTxnYear + index,
                  );
                  final currentYear = DateTime.now().year;
                  if (!years.contains(currentYear)) {
                    var index = 0;
                    while (index < years.length && years[index] < currentYear) {
                      index++;
                    }
                    years.insert(index, currentYear);
                  }
                }

                return ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: ConditionalWarmFilter(
                    enabled: settingsState.appSetting.warmModeToggled,
                    child: Material(
                      color: Centre.dialogBgColor,
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      child: Padding(
                        padding: EdgeInsets.only(left: 4.w, top: 3.h, right: 4.w, bottom: 1.h),
                        child: SizedBox(
                          width: widget.isPortrait ? 65.w : 75.w,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,

                            children: [
                              Text("View Expenses From", style: Centre.semiTitleText),
                              Divider(),
                              SizedBox(height: 2.h),
                              Wrap(
                                spacing: 5.w,
                                runSpacing: 2.h,
                                children: [
                                  for (int year in years)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      splashColor: Color(0xFF8F647F),

                                      onTap: () {
                                        setState(() {
                                          if (yearsSelected.contains(year)) {
                                            yearsSelected.remove(year);
                                          } else {
                                            yearsSelected.add(year);
                                          }
                                        });
                                      },
                                      child: Ink(
                                        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.8.h),
                                        decoration: BoxDecoration(
                                          color: yearsSelected.contains(year) ? Centre.accentColor : Colors.transparent,
                                          borderRadius: BorderRadius.circular(10),
                                          border: BoxBorder.all(color: Centre.accentColor, width: 0.4.w),
                                        ),
                                        child: Text(
                                          year.toString(),
                                          style: Centre.semiTitle2Text.copyWith(
                                            fontSize: widget.isPortrait ? 15.5.sp : 15.sp,
                                            fontWeight: FontWeight.w400,
                                            color: yearsSelected.contains(year) ? Centre.bgColor : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 1.h),

                              TextButton(
                                onPressed: () {
                                  context.read<SpendingOverviewBloc>().add(
                                    GraphOverviewUpdateTogglableYears(yearsSelected: yearsSelected),
                                  );
                                  Navigator.pop(context);
                                },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                                  child: Text("OK"),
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
            );
          },
        ),
      ),
    );
  }
}
