import 'package:aligned_dialog/aligned_dialog.dart';
import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class DateRangeDropDownMenu extends StatefulWidget {
  final BudgetPeriod initialDateSelected;
  final List<BudgetPeriod> availablePeriods;
  const DateRangeDropDownMenu({super.key, required this.initialDateSelected, required this.availablePeriods});

  @override
  State<DateRangeDropDownMenu> createState() => _DateRangeDropDownMenuState();
}

class _DateRangeDropDownMenuState extends State<DateRangeDropDownMenu> with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> heightAnimation;
  late BudgetPeriod selectedPeriod;
  late List<BudgetPeriod> options;
  final DateFormat formatter = DateFormat('MMM yyyy');

  @override
  void initState() {
    super.initState();
    selectedPeriod = widget.initialDateSelected;

    options = widget.availablePeriods;

    controller = AnimationController(duration: const Duration(milliseconds: 150), vsync: this);
    heightAnimation = CurvedAnimation(parent: controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Centre.cardColor,
        borderRadius: BorderRadius.circular(10),

        // Outer depth
        boxShadow: [BoxShadow(color: Centre.shadowbgColor, offset: Offset(0, 2), blurRadius: 6, spreadRadius: 0)],
      ),
      child: Material(
        color: Colors.transparent,
        child: Ink(
          child: InkWell(
            splashColor: Centre.bgSplashColor,
            highlightColor: Centre.bgSplashColor,
            borderRadius: BorderRadius.circular(18),
            radius: 100,
            onTap: () {
              controller.forward();

              showAlignedDialog(
                followerAnchor: Alignment.topCenter,
                targetAnchor: Alignment.bottomCenter,
                barrierColor: Colors.transparent,
                offset: Offset(0, 4),
                context: context,
                builder: (BuildContext _) {
                  return SizeTransition(
                    sizeFactor: heightAnimation,
                    alignment: Alignment.bottomCenter,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ConditionalWarmFilter(
                        enabled: context.read<SettingsBloc>().state.appSetting.warmModeToggled,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Centre.cardColor,

                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.30),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: options.map((item) {
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedPeriod = item;
                                    context.read<BudgetSettingsBloc>().add(
                                      DateRangeChanged(periodId: selectedPeriod.id),
                                    );
                                  });
                                  controller.reset();
                                  Navigator.pop(context);
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
                                  child: Text(
                                    "${formatter.format(selectedPeriod.startDate)} - ${selectedPeriod.endDate == null ? "Current" : formatter.format(selectedPeriod.endDate!)}",
                                    style: Centre.semiTitle2Text,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ).then((_) {
                controller.reset();
              });
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${formatter.format(selectedPeriod.startDate)} - ${selectedPeriod.endDate == null ? "Current" : formatter.format(selectedPeriod.endDate!)}",
                    style: Centre.semiTitle2Text,
                  ),
                  SizedBox(width: 4.w),
                  RotationTransition(
                    turns: Tween(begin: 0.0, end: 0.5).animate(heightAnimation),
                    child: const Icon(Icons.keyboard_arrow_down),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
