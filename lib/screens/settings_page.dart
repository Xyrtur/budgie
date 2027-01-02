import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/widgets/settings_page/budget_planning_periods_section.dart';
import 'package:budgie/widgets/settings_page/manage_categories_section.dart';
import 'package:budgie/widgets/settings_page/account_balances_section.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final GlobalKey<FormState> categoriesFormKey = GlobalKey<FormState>();
  final accountBalancesController = TextEditingController();
  final GlobalKey<FormState> savingsFormKey = GlobalKey<FormState>();

  @override
  void dispose() {
    accountBalancesController.dispose();
    super.dispose();
  }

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
              body: Builder(
                builder: (context) {
                  return SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 3.h),
                      child: Column(
                        children: [
                          Text("Settings", style: Centre.titleText),
                          SizedBox(height: 0.5.h),
                          Divider(),
                          GestureDetector(
                            onTap: () {
                              context.read<SettingsBloc>().add(IncludeFixedCostsToggled());
                              context.read<SpendingOverviewBloc>().add(IncludeFixedCostsToggle());
                            },
                            child: Padding(
                              padding: EdgeInsets.only(top: 1.h),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Transform.scale(
                                    scale: 0.8,
                                    child: Switch(
                                      thumbIcon: Centre.thumbIcon,
                                      thumbColor: Centre.thumbColor,
                                      trackColor: Centre.trackColor,
                                      trackOutlineColor: Centre.trackOutlineColor,

                                      value: settingsState.appSetting.includeFixedCosts,
                                      onChanged: (bool value) {
                                        context.read<SettingsBloc>().add(IncludeFixedCostsToggled());
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 3.w),
                                  Text("Include Fixed Costs in Bar Graphs", style: Centre.semiTitle2Text),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              context.read<SettingsBloc>().add(WarmModeToggled());
                            },
                            child: Padding(
                              padding: EdgeInsets.only(bottom: 2.h),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Transform.scale(
                                    scale: 0.8,
                                    child: Switch(
                                      thumbIcon: Centre.thumbIcon,
                                      thumbColor: Centre.thumbColor,
                                      trackColor: Centre.trackColor,
                                      trackOutlineColor: Centre.trackOutlineColor,

                                      value: settingsState.appSetting.warmModeToggled,
                                      onChanged: (bool value) {
                                        context.read<SettingsBloc>().add(WarmModeToggled());
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 3.w),
                                  Text("Toggle warm mode", style: Centre.semiTitle2Text),
                                ],
                              ),
                            ),
                          ),
                          ManageCategoriesSection(formKey: categoriesFormKey),
                          SizedBox(height: 4.h),

                          BudgetPeriodsSection(),
                          SizedBox(height: 4.h),

                          AccountBalancesSection(formKey: savingsFormKey, controller: accountBalancesController),
                          SizedBox(height: 15.h),
                        ],
                      ),
                    ),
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
