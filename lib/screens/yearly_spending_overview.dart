import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

import 'package:budgie/utils/centre.dart';
import 'package:budgie/widgets/barrels/spending_overview_barrel.dart';

class SpendingOverviewPage extends StatefulWidget {
  final PageController pageController;
  const SpendingOverviewPage({super.key, required this.pageController});

  @override
  State<SpendingOverviewPage> createState() => _SpendingOverviewPageState();
}

class _SpendingOverviewPageState extends State<SpendingOverviewPage> with TickerProviderStateMixin {
  final ScrollController scrollController = ScrollController();

  bool isPortrait = true;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (_, settingsState) {
        return ConditionalWarmFilter(
          enabled: settingsState.appSetting.warmModeToggled,
          child: SafeArea(
            bottom: false,
            child: Scaffold(
              backgroundColor: Centre.bgColor,
              body: BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
                builder: (_, state) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (scrollController.hasClients) {
                      scrollController.animateTo(
                        0.0,
                        duration: const Duration(milliseconds: 40),
                        curve: Curves.fastOutSlowIn,
                      );
                    }
                  });
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      state is GraphOverviewState || state is GraphLoadingState ? SizedBox() : SpendingListviewHeader(),

                      Expanded(
                        child: ConditionalScrollView(
                          controller: scrollController,
                          enabled: isPortrait,
                          child: state is ListOverviewState
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(height: 2.h),
                                    for (MonthTransactions monthTransactions in state.monthTransactions)
                                      MonthTile(monthInfo: monthTransactions, perDollarWidth: state.perDollarWidth),
                                    SizedBox(height: 10.5.h),
                                  ],
                                )
                              : state is ListLoadingState || state is GraphLoadingState
                              ? Column(children: [Text("Loading")])
                              : RotatedBox(
                                  quarterTurns: isPortrait ? 0 : 1,
                                  child: isPortrait
                                      ? Padding(
                                          padding: EdgeInsets.only(left: 2.w, right: 4.w, bottom: 10.5.h),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              Padding(
                                                padding: EdgeInsets.symmetric(vertical: 1.5.h),
                                                child: Row(
                                                  children: [
                                                    SizedBox(width: 2.w),
                                                    Text("Spending Graphview", style: Centre.titleText),
                                                    Spacer(),

                                                    !isPortrait
                                                        ? Expanded(child: Container(color: Colors.transparent))
                                                        : ToggleGraphviewButton(),
                                                  ],
                                                ),
                                              ),
                                              YearMultiSelectArea(
                                                isPortrait: isPortrait,
                                                expandWithinRow: false,
                                                yearsSelected: (state as GraphOverviewState).yearsSelected,
                                              ),
                                              SizedBox(height: 2.h),
                                              SizedBox(
                                                height: 40.h,
                                                child: SpendingGraph(
                                                  yearsSelected: state.yearsSelected.entries
                                                      .where((entry) => entry.value)
                                                      .map((entry) => entry.key)
                                                      .toList(),
                                                  pageController: widget.pageController,
                                                  isPortrait: isPortrait,
                                                  yeartotals: state.yearTotals.values.toList()..sort((a, b) => a.year),
                                                  categoriesToggled: state.categoriesToggled,
                                                  categories: state.categories,
                                                  toggleLandscapeOnPressed: () {
                                                    setState(() {
                                                      isPortrait = !isPortrait;
                                                    });
                                                  },
                                                ),
                                              ),
                                              Padding(
                                                padding: EdgeInsets.only(left: 2.w, top: 2.h),
                                                child: Text("Toggle Categories Shown", style: Centre.semiTitleText),
                                              ),
                                              ToggleCategoryArea(
                                                isPortrait: isPortrait,
                                                categoriesToggled: state.categoriesToggled,
                                                categories: state.categories,
                                              ),
                                            ],
                                          ),
                                        )
                                      : Padding(
                                          padding: EdgeInsets.only(right: 13.h, left: 2.w),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: ToggleCategoryArea(
                                                  isPortrait: isPortrait,
                                                  categoriesToggled: (state as GraphOverviewState).categoriesToggled,
                                                  categories: state.categories,
                                                ),
                                              ),

                                              SizedBox(
                                                width: 60.h,
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.center,

                                                      children: [
                                                        Text("Spending Graphview", style: Centre.titleText),
                                                        SizedBox(width: 10.w),
                                                        YearMultiSelectArea(
                                                          isPortrait: isPortrait,
                                                          expandWithinRow: true,
                                                          yearsSelected: state.yearsSelected,
                                                        ),
                                                      ],
                                                    ),
                                                    Expanded(
                                                      child: SpendingGraph(
                                                        yearsSelected: state.yearsSelected.entries
                                                            .where((entry) => entry.value)
                                                            .map((entry) => entry.key)
                                                            .toList(),
                                                        pageController: widget.pageController,
                                                        isPortrait: isPortrait,
                                                        yeartotals: state.yearTotals.values.toList()
                                                          ..sort((a, b) => a.year),
                                                        categoriesToggled: state.categoriesToggled,
                                                        categories: state.categories,
                                                        toggleLandscapeOnPressed: () {
                                                          setState(() {
                                                            isPortrait = !isPortrait;
                                                          });
                                                        },
                                                      ),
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
