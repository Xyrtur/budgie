import 'package:aligned_dialog/aligned_dialog.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class YearPickerMenu extends StatefulWidget {
  final int initialYear;

  const YearPickerMenu({super.key, required this.initialYear});

  @override
  State<YearPickerMenu> createState() => YearPickerMenuState();
}

class YearPickerMenuState extends State<YearPickerMenu> with SingleTickerProviderStateMixin {
  late FixedExtentScrollController scrollController;

  late AnimationController controller;
  late Animation<double> heightAnimation;
  late List<int> yearsToScroll;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(duration: const Duration(milliseconds: 150), vsync: this);
    heightAnimation = CurvedAnimation(parent: controller, curve: Curves.easeInOut);
    // Generate list of years
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
      builder: (_, state) {
        int initialIndex = 0;
        if (state is! ListLoadingState) {
          yearsToScroll = List<int>.generate(
            state.finalTxnYear - state.startTxnYear + 1,
            (index) => state.startTxnYear + index,
          );
          final currentYear = DateTime.now().year;
          if (!yearsToScroll.contains(currentYear)) {
            var index = 0;
            while (index < yearsToScroll.length && yearsToScroll[index] < currentYear) {
              index++;
            }
            yearsToScroll.insert(index, currentYear);
          }

          initialIndex = yearsToScroll.indexOf((state as ListOverviewState).yearSelected);
        }

        scrollController = FixedExtentScrollController(initialItem: initialIndex);

        return Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              color: Centre.dialogBgColor,
              borderRadius: BorderRadius.circular(8),

              // Outer depth
              boxShadow: [BoxShadow(color: Centre.shadowbgColor, offset: Offset(0, 2), blurRadius: 6, spreadRadius: 0)],
            ),
            child: InkWell(
              splashColor: Centre.bgSplashColor,
              highlightColor: Centre.bgSplashColor,
              borderRadius: BorderRadius.circular(8),
              radius: 200,
              onTap: () {
                controller.forward();
                showAlignedDialog(
                  followerAnchor: Alignment.topCenter,

                  targetAnchor: Alignment.bottomCenter,

                  barrierColor: Colors.transparent,
                  offset: Offset(0, 1),
                  context: context,
                  builder: (_) {
                    return SizeTransition(
                      sizeFactor: heightAnimation,
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        margin: EdgeInsets.all(1.h),
                        width: 20.w,
                        height: 15.h,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: context.read<SettingsBloc>().state.appSetting.warmModeToggled
                              ? Color.fromARGB(255, 37, 36, 45)
                              : Centre.dialogBgColor,
                          border: context.read<SettingsBloc>().state.appSetting.warmModeToggled
                              ? Border.all(color: Color.fromARGB(255, 25, 25, 30))
                              : Border.all(color: const Color(0xff363B56)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.30),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ListWheelScrollView.useDelegate(
                          controller: scrollController,
                          itemExtent: 42, // Height of each individual year row
                          perspective: 0.005, // Subtle 3D cylinder curve effect
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(), // Snaps perfectly to items
                          onSelectedItemChanged: (index) {
                            context.read<SpendingOverviewBloc>().add(
                              ListOverviewYearChange(year: yearsToScroll[index]),
                            );
                          },

                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: yearsToScroll.length,
                            builder: (context, index) {
                              return Center(child: Text(yearsToScroll[index].toString(), style: Centre.listText));
                            },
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
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),

                child: Row(
                  children: [
                    BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
                      builder: (_, state) {
                        return state is ListLoadingState
                            ? CircularProgressIndicator()
                            : Text((state as ListOverviewState).yearSelected.toString(), style: Centre.semiTitle2Text);
                      },
                    ),
                    SizedBox(width: 3.w),
                    RotationTransition(
                      turns: Tween(begin: 0.0, end: 0.5).animate(heightAnimation),
                      child: const Icon(Icons.keyboard_arrow_down),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
