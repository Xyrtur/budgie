import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/repository.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  final repository = BudgieDatabase();

  runApp(BudgieApp(repository: repository));
}

class BudgieApp extends StatelessWidget {
  final BudgieDatabase repository;
  const BudgieApp({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, screenType) => MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en', 'GB')],
        title: "Budgie",
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Raleway'),
        home: BlocProvider(
          create: (_) => ImportCubit(db: repository),
          child: BlocBuilder<ImportCubit, BudgieDatabase>(
            builder: (_, db) {
              final settingsBloc = SettingsBloc(db: repository);
              return RepositoryProvider<BudgieDatabase>.value(
                value: db,
                child: MultiBlocProvider(
                  key: ObjectKey(db),
                  providers: [
                    BlocProvider<NavbarCubit>(create: (context) => NavbarCubit(PageSelected.Overview)),
                    BlocProvider<FABIconCubit>(create: (context) => FABIconCubit()),
                    BlocProvider<SpendingOverviewBloc>(
                      create: (context) => SpendingOverviewBloc(db: repository, settingsBloc: settingsBloc),
                    ),
                    BlocProvider<ExpensePlanBloc>(create: (context) => ExpensePlanBloc(db: repository)),
                    BlocProvider<BudgetSettingsBloc>(
                      lazy: false,
                      create: (context) => BudgetSettingsBloc(db: repository),
                    ),
                    BlocProvider<SettingsBloc>(create: (context) => settingsBloc),
                  ],

                  child: const LandingPageView(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
