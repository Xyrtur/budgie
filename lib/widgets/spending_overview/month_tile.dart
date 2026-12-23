import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/screens/monthly_spending_overview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/datetime_ext.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/spending_overview/bar_graphs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class MonthTile extends StatelessWidget {
  final MonthTransactions monthInfo;
  final double perDollarWidth;

  const MonthTile({super.key, required this.monthInfo, required this.perDollarWidth});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
      child: Ink(
        decoration: BoxDecoration(
          color: Centre.cardColor,
          borderRadius: BorderRadius.circular(8),
          border: DateTime.now().isSameDate(other: DateTime(monthInfo.year, monthInfo.month))
              ? Border.all(color: Centre.colors[1], width: 0.5.w)
              : null,

          // Outer depth
          boxShadow: [BoxShadow(color: Centre.shadowbgColor, offset: Offset(0, 2), blurRadius: 6, spreadRadius: 0)],
        ),

        child: InkWell(
          splashColor: Centre.bgSplashColor,
          highlightColor: Centre.bgSplashColor,
          borderRadius: BorderRadius.circular(8),

          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RepositoryProvider<BudgieDatabase>.value(
                  value: context.read<BudgieDatabase>(),
                  child: MultiBlocProvider(
                    providers: [
                      BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                      BlocProvider<SpendingOverviewBloc>.value(value: context.read<SpendingOverviewBloc>()),
                    ],
                    child: ConditionalWarmFilter(
                      enabled: context.read<SettingsBloc>().state.appSetting.warmModeToggled,
                      child: MonthlySpendingOverview(monthNum: monthInfo.month, yearNum: monthInfo.year),
                    ),
                  ),
                ),
              ),
            );
          },

          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 1.5.h, horizontal: 3.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('MMMM').format(DateTime(2000, monthInfo.month)),
                      style: Centre.semiTitleText.copyWith(fontSize: 16.sp),
                    ),

                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: const Color.fromARGB(255, 97, 202, 101), width: 0.2.h),
                            ),
                          ),
                          child: Text("\$${(monthInfo.totalIncome / 100).toStringAsFixed(2)}", style: Centre.listText),
                        ),
                        SizedBox(width: 3.w),
                        Container(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: const Color.fromARGB(255, 224, 77, 84), width: 0.2.h),
                            ),
                          ),
                          child: Text(
                            "\$${(monthInfo.totalExpenses / 100).toStringAsFixed(2)}",
                            style: Centre.listText,
                          ),
                        ),
                        SizedBox(width: 3.w),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 1.5.h),
                monthInfo.totalMoneyWidth == 0
                    ? Text(
                        "No data added. Add categories and budget periods in Settings, then set your budget.",
                        style: Centre.listText.copyWith(fontSize: 14.5.sp, color: Colors.blueGrey),
                      )
                    : BarGraphBoxes(monthInfo: monthInfo, perDollarWidth: perDollarWidth),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
