import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/screens/expense_planning_page.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/datetime_ext.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class AllExpensePlanningPage extends StatelessWidget {
  const AllExpensePlanningPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      buildWhen: (previous, current) => current is SettingsInitial || current is SettingsTogglesUpdated,
      builder: (_, settingsState) {
        return ConditionalWarmFilter(
          enabled: settingsState.appSetting.warmModeToggled,
          child: SafeArea(
            bottom: false,

            child: Scaffold(
              backgroundColor: Centre.bgColor,
              body: BlocConsumer<ExpensePlanBloc, ExpensePlanState>(
                listener: (_, state) {
                  if (state is ExpensePlanOpened) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(value: context.read<ExpensePlanBloc>()),
                            BlocProvider.value(value: context.read<SettingsBloc>()),
                          ],
                          child: ConditionalWarmFilter(
                            enabled: context.read<SettingsBloc>().state.appSetting.warmModeToggled,
                            child: ExpensePlanningPage(),
                          ),
                        ),
                      ),
                    );
                  }
                },
                builder: (_, state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 2.h),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Spacer(),
                          Text("Expense Planning", textAlign: TextAlign.center, style: Centre.titleText),

                          Expanded(
                            child: Padding(
                              padding: EdgeInsetsGeometry.only(left: 3.w),
                              child: Align(
                                alignment: AlignmentGeometry.bottomLeft,
                                child: CustomIconButton(
                                  onTap: () {
                                    context.read<ExpensePlanBloc>().add(SortAscendingDescending());
                                  },
                                  child: AnimatedRotation(
                                    // 0.5 turns equals exactly 180 degrees flip
                                    turns: (state as AllPlansLoaded).isAscending ? 0 : 0.5,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    child: Icon(Icons.arrow_upward, size: 6.w, color: Centre.primaryColor),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                        child: Divider(),
                      ),
                      Expanded(
                        child: ListView(
                          children: [
                            for (Plan plan in state.plansList)
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                                child: Ink(
                                  decoration: BoxDecoration(
                                    color: Centre.cardColor,
                                    borderRadius: BorderRadius.circular(8),

                                    // Outer depth
                                    boxShadow: [
                                      BoxShadow(
                                        color: Centre.shadowbgColor,
                                        offset: Offset(0, 2),
                                        blurRadius: 6,
                                        spreadRadius: 0,
                                      ),
                                    ],
                                  ),

                                  child: InkWell(
                                    splashColor: Centre.bgSplashColor,
                                    highlightColor: Centre.bgSplashColor,
                                    borderRadius: BorderRadius.circular(8),

                                    onTap: () {
                                      context.read<ExpensePlanBloc>().add(PlanTapped(id: plan.id));
                                    },

                                    child: Padding(
                                      padding: EdgeInsets.symmetric(vertical: 1.5.h, horizontal: 3.w),
                                      child: Column(
                                        children: [
                                          Text(plan.name, style: Centre.semiTitle2Text, textAlign: TextAlign.start),
                                          Text(
                                            plan.startDate.isSameDate(other: plan.endDate)
                                                ? DateFormat('MMM, y').format(plan.startDate)
                                                : "${DateFormat('MMM, y').format(plan.startDate)} - ${DateFormat('MMM, y').format(plan.endDate)}",
                                            style: Centre.listText.copyWith(color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
