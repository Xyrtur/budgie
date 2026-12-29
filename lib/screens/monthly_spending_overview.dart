import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/add_edit_expense_dialog.dart';
import 'package:budgie/widgets/dialogs/view_category_expenses_dialog.dart';
import 'package:budgie/widgets/spending_overview/bar_graphs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';
import 'package:staggered_grid_view/flutter_staggered_grid_view.dart';

class MonthlySpendingOverview extends StatelessWidget {
  final int monthNum;
  final int yearNum;
  const MonthlySpendingOverview({super.key, required this.monthNum, required this.yearNum});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          backgroundColor: Centre.secondaryColor,
          elevation: 5,
          shape: const CircleBorder(),
          onPressed: () async {
            List<Category> categories = await context.read<BudgieDatabase>().fetchCategories();
            List<Category> expenseCategories = categories.where((item) => item.isExpense && !item.isArchived).toList();
            List<Category> incomeCategories = categories.where((item) => !item.isExpense && !item.isArchived).toList();

            if (!context.mounted) return;

            showDialog(
              context: context,
              builder: (_) {
                return MultiBlocProvider(
                  providers: [
                    BlocProvider<AddExpenseCategoryBtnsCubit>(
                      create: (context) => AddExpenseCategoryBtnsCubit(expenseCategories.first.id),
                    ),
                    BlocProvider<DatesSelectedCubit>(
                      create: (context) => DatesSelectedCubit(dates: [DateTime(yearNum, monthNum, 1)]),
                    ),
                    BlocProvider<IsIncomeToggleCubit>(create: (context) => IsIncomeToggleCubit()),
                    BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                    BlocProvider<SpendingOverviewBloc>.value(value: context.read<SpendingOverviewBloc>()),
                  ],
                  child: AddEditExpenseDialog(
                    editingExpense: null,
                    expenseCategories: expenseCategories,
                    incomeCategories: incomeCategories,
                  ),
                );
              },
            );
          },
          child: Icon(Icons.add, color: Centre.offWhite, size: 6.w),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
        backgroundColor: Centre.bgColor,
        body: BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
          buildWhen: (previous, current) => current is ListOverviewState,
          builder: (_, state) {
            MonthTransactions monthInfo = (state as ListOverviewState).monthTransactions[monthNum - 1];
            List<CategoryTransactions> sortedCategories = [...monthInfo.categories]
              ..sort((a, b) => a.category.position.compareTo(b.category.position));
            List<CategoryTransactions> sortedExpenseCategories = sortedCategories
                .where((cat) => cat.category.isExpense)
                .toList();
            double perDollarWidth = state.perDollarWidth;
            return Padding(
              padding: EdgeInsetsGeometry.symmetric(vertical: 4.h, horizontal: 4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(DateFormat('MMMM').format(DateTime(2000, monthInfo.month)), style: Centre.titleText),
                            Spacer(),
                            Container(
                              margin: EdgeInsets.only(right: 4.w),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: const Color.fromARGB(255, 224, 77, 84), width: 0.2.h),
                                ),
                              ),
                              child: Text(
                                "\$${(monthInfo.totalExpenses / 100).toStringAsFixed(2)}",
                                style: Centre.semiTitleText,
                              ),
                            ),
                            Text(
                              (monthInfo.totalLimit == 0)
                                  ? ""
                                  : "  of \$${(monthInfo.totalLimit / 100).toStringAsFixed(2)}",
                              style: Centre.semiTitleText,
                            ),
                          ],
                        ),
                        SizedBox(height: 2.5.h),

                        monthInfo.categories.isEmpty && (monthInfo.fixedCosts?.isEmpty ?? true)
                            ? Padding(
                                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                                child: Text(
                                  "No budget has been created for this month. No transactions have been recorded for this month.",
                                  style: Centre.listText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : BarGraphBoxes(month: monthInfo.month),

                        SizedBox(height: monthInfo.totalLimit == 0 ? 1.h : 3.h),

                        Padding(
                          padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                          child: monthInfo.totalLimit == 0
                              ? SizedBox()
                              : Text(
                                  "\$${(monthInfo.totalLimit - monthInfo.totalExpenses).clamp(0, double.infinity).toStringAsFixed(2)} remaining",
                                  style: Centre.listText.copyWith(fontSize: 14.5.sp, color: Colors.lightGreen),
                                ),
                        ),

                        Divider(thickness: 0.1.h, color: Colors.white),
                      ],
                    ),
                  ),

                  Expanded(
                    child: ListView(
                      children: [
                        SizedBox(height: 2.5.h),
                        if (monthInfo.fixedCosts == null)
                          SizedBox()
                        else ...[
                          Padding(
                            padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                            child: Text("Fixed Costs", style: Centre.semiTitleText),
                          ),
                          SizedBox(height: 1.h),
                          Padding(
                            padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                            child: SizedBox(
                              width: 90.w,
                              child: Wrap(
                                spacing: 3.w,
                                runSpacing: 0.4.h,
                                children: [
                                  for (FixedCost fixedCost in monthInfo.fixedCosts!)
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(color: Colors.grey, width: 0.4.w),
                                      ),
                                      child: Text(
                                        "${fixedCost.name}  \$${(fixedCost.amount / 100).toStringAsFixed(2)}",
                                        style: Centre.listText,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(height: 4.h),
                        ],

                        Padding(
                          padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Income", style: Centre.semiTitleText),
                              Container(
                                margin: EdgeInsets.only(right: 4.w),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: const Color.fromARGB(255, 97, 202, 101), width: 0.2.h),
                                  ),
                                ),
                                child: Text(
                                  "\$${(monthInfo.totalIncome / 100).toStringAsFixed(2)}",
                                  style: Centre.semiTitle2Text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 1.h),

                        Padding(
                          padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                          child: SizedBox(
                            width: 90.w,
                            child: Wrap(
                              spacing: 3.w,
                              runSpacing: 1.5.h,
                              children: [
                                if (monthInfo.categories.where((cat) => !cat.category.isExpense).toList().isEmpty)
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                                    child: Text(
                                      "No income logged this month.",
                                      style: Centre.listText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                for (CategoryTransactions categoryTransactions in sortedCategories)
                                  if (!categoryTransactions.category.isExpense)
                                    for (Transaction txn in categoryTransactions.transactions)
                                      GestureDetector(
                                        onTap: () async {
                                          List<Category> categories = await context
                                              .read<BudgieDatabase>()
                                              .fetchCategories();
                                          List<Category> expenseCategories = categories
                                              .where((item) => item.isExpense && !item.isArchived)
                                              .toList();
                                          List<Category> incomeCategories = categories
                                              .where((item) => !item.isExpense && !item.isArchived)
                                              .toList();
                                          if (!context.mounted) return;

                                          showDialog(
                                            context: context,
                                            builder: (BuildContext dialogContext) {
                                              return MultiBlocProvider(
                                                providers: [
                                                  BlocProvider<AddExpenseCategoryBtnsCubit>(
                                                    create: (context) => AddExpenseCategoryBtnsCubit(txn.categoryId),
                                                  ),
                                                  BlocProvider<DatesSelectedCubit>(
                                                    create: (context) => DatesSelectedCubit(dates: [txn.date]),
                                                  ),
                                                  BlocProvider<IsIncomeToggleCubit>(
                                                    create: (context) => IsIncomeToggleCubit(isIncome: true),
                                                  ),
                                                  BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                                                  BlocProvider.value(value: context.read<SpendingOverviewBloc>()),
                                                ],
                                                child: AddEditExpenseDialog(
                                                  editingExpense: txn,
                                                  expenseCategories: expenseCategories,
                                                  incomeCategories: incomeCategories,
                                                ),
                                              );
                                            },
                                          );
                                        },
                                        child: Container(
                                          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(7),
                                            border: Border.all(
                                              color: Color(categoryTransactions.category.color),
                                              width: 0.5.w,
                                            ),
                                          ),
                                          child: Text(
                                            "${txn.title}  \$${(txn.value / 100).toStringAsFixed(2)}",
                                            style: Centre.listText,
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Padding(
                          padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                          child: Text("Expenses", style: Centre.semiTitleText),
                        ),
                        Padding(
                          padding: EdgeInsetsGeometry.symmetric(horizontal: 2.w),
                          child: Text(
                            "Hold to edit expenses",
                            style: Centre.listText.copyWith(fontSize: 14.sp, fontStyle: FontStyle.italic),
                          ),
                        ),
                        SizedBox(height: 2.h),
                        if (monthInfo.categories.where((cat) => cat.category.isExpense).toList().isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                            child: Text(
                              "No expenses logged this month.",
                              style: Centre.listText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        StaggeredGridView.countBuilder(
                          shrinkWrap: true,
                          crossAxisCount: 2,
                          itemCount: sortedExpenseCategories.length,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 3.w,
                          mainAxisSpacing: 2.h,
                          staggeredTileBuilder: (index) => StaggeredTile.fit(1),
                          itemBuilder: (context, index) {
                            return MultiBlocProvider(
                              providers: [
                                BlocProvider<CategoryIsExpandedCubit>(create: (context) => CategoryIsExpandedCubit()),
                                BlocProvider<CategoryIsDescendingCubit>(
                                  create: (context) => CategoryIsDescendingCubit(),
                                ),
                              ],
                              child: CategoryExpenseBox(
                                categoryTransactions: sortedExpenseCategories[index],
                                monthNum: monthInfo.month,
                                index: index,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class CategoryExpenseBox extends StatelessWidget {
  final int monthNum;
  final int index;
  final CategoryTransactions categoryTransactions;

  const CategoryExpenseBox({
    super.key,
    required this.categoryTransactions,
    required this.monthNum,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        splashColor: Centre.bgSplashColor,
        highlightColor: Centre.bgSplashColor,
        onTap: () {
          if (categoryTransactions.transactions.length <= 3 &&
              context.read<CategoryIsExpandedCubit>().state == ExpandLevel.collapsed) {
            context.read<CategoryIsExpandedCubit>().toggle();
          }
          context.read<CategoryIsExpandedCubit>().toggle();
        },
        onLongPress: () {
          showDialog(
            context: context,
            builder: (BuildContext dialogContext) {
              return RepositoryProvider<BudgieDatabase>.value(
                value: context.read<BudgieDatabase>(),
                child: MultiBlocProvider(
                  providers: [
                    BlocProvider<CategoryIsDescendingCubit>(create: (context) => CategoryIsDescendingCubit()),
                    BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                    BlocProvider<SpendingOverviewBloc>.value(value: context.read<SpendingOverviewBloc>()),
                  ],
                  child: ViewCategoryExpensesDialog(
                    categoryName: categoryTransactions.category.name,
                    monthNum: monthNum,
                    index: index,
                  ),
                ),
              );
            },
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastLinearToSlowEaseIn,
          width: 44.w,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Color(categoryTransactions.category.color), width: 0.5.w),
          ),
          child: Stack(
            children: [
              Align(
                alignment: AlignmentGeometry.centerRight,
                child: BlocBuilder<CategoryIsExpandedCubit, ExpandLevel>(
                  builder: (_, expandLevel) {
                    return Padding(
                      padding: EdgeInsets.only(right: 0.6.h, top: 0.6.h),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        transitionBuilder: (child, anim) => RotationTransition(
                          turns: child.key == ValueKey('icon1')
                              ? Tween<double>(begin: 1, end: 0.75).animate(anim)
                              : Tween<double>(begin: 0.75, end: 1).animate(anim),
                          child: ScaleTransition(scale: anim, child: child),
                        ),
                        child: expandLevel == ExpandLevel.collapsed
                            ? Icon(Icons.open_in_full, size: 4.w, key: const ValueKey('icon2'))
                            : expandLevel == ExpandLevel.partial
                            ? Icon(Icons.fullscreen, size: 4.w, key: const ValueKey('icon3'))
                            : Icon(Icons.close_fullscreen, size: 4.w, key: const ValueKey('icon1')),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                child: BlocBuilder<CategoryIsExpandedCubit, ExpandLevel>(
                  builder: (_, expandLevel) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          alignment: AlignmentDirectional.center,
                          children: [
                            Center(
                              child: Text(
                                "\$${(categoryTransactions.total / 100).toStringAsFixed(2)}",
                                style: Centre.listText.copyWith(
                                  fontSize: 14.5.sp,
                                  color: const Color.fromARGB(255, 233, 117, 109),
                                ),
                              ),
                            ),
                            SizedBox(
                              height: 9.h,
                              width: 9.h,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0.0,
                                  end:
                                      ((categoryTransactions.total / categoryTransactions.limit) > 1 ||
                                          categoryTransactions.limit == 0)
                                      ? 1
                                      : categoryTransactions.total / categoryTransactions.limit,
                                ),
                                duration: const Duration(milliseconds: 3500),
                                curve: Curves.fastLinearToSlowEaseIn,
                                builder: (context, value, _) => Transform.rotate(
                                  angle: pi,
                                  child: CircularProgressIndicator(
                                    value: value,
                                    strokeWidth: 4.w,
                                    strokeCap: StrokeCap.round,
                                    color: Color(categoryTransactions.category.color),
                                    backgroundColor: Centre.navBarColor,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 1.5.h),
                        Text(categoryTransactions.category.name, style: Centre.semiTitleText),
                        categoryTransactions.limit == 0 || categoryTransactions.total > categoryTransactions.limit
                            ? SizedBox()
                            : Text(
                                "\$${((categoryTransactions.limit - categoryTransactions.total) / 100).clamp(0, double.infinity).toStringAsFixed(2)} remaining",
                                style: Centre.listText.copyWith(fontSize: 14.5.sp, color: Colors.lightGreen),
                              ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.fastLinearToSlowEaseIn,
                          child: expandLevel == ExpandLevel.collapsed
                              ? SizedBox()
                              : Padding(
                                  padding: EdgeInsets.symmetric(vertical: 1.h),
                                  child: Row(
                                    children: [
                                      Spacer(),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Centre.dialogBgColor,
                                          borderRadius: BorderRadius.circular(30),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.35),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            splashColor: Centre.bgSplashColor,
                                            borderRadius: BorderRadius.circular(30),
                                            onTap: () {
                                              context.read<CategoryIsDescendingCubit>().toggle();
                                            },

                                            child: Ink(
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(horizontal: 1.5.w, vertical: 2.w),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,

                                                  children: [
                                                    BlocBuilder<CategoryIsDescendingCubit, bool>(
                                                      builder: (_, isDescending) {
                                                        return Stack(
                                                          children: [
                                                            AnimatedRotation(
                                                              turns: isDescending ? 0 : 0.5,
                                                              duration: const Duration(milliseconds: 300),
                                                              child: Icon(
                                                                Icons.south,
                                                                size: 3.5.w,
                                                                color: Centre.offWhite,
                                                              ),
                                                            ),
                                                            Positioned(
                                                              left: 3.w,
                                                              child: Icon(
                                                                Icons.sort,
                                                                size: 4.w,
                                                                color: Centre.offWhite,
                                                              ),
                                                            ),
                                                            SizedBox(width: 8.w),
                                                          ],
                                                        );
                                                      },
                                                    ),

                                                    Text("\$\$", style: Centre.listText),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),

                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.fastLinearToSlowEaseIn,
                          child: expandLevel == ExpandLevel.collapsed
                              ? SizedBox()
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (Transaction expense in categoryTransactions.transactions.sublist(
                                      0,
                                      expandLevel == ExpandLevel.expanded
                                          ? null
                                          : categoryTransactions.transactions.length > 3
                                          ? 3
                                          : categoryTransactions.transactions.length,
                                    ))
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: AutoSizeText(
                                              expense.title,
                                              style: Centre.listText,
                                              maxLines: 1,
                                              minFontSize: 14.5.sp.roundToDouble(),
                                              maxFontSize: 15.5.sp.roundToDouble(),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),

                                          SizedBox(width: 2.w),
                                          Text((expense.value / 100).toStringAsFixed(2), style: Centre.listText),
                                        ],
                                      ),
                                    expandLevel == ExpandLevel.partial && categoryTransactions.transactions.length > 3
                                        ? Icon(Icons.more_horiz, size: 4.w)
                                        : SizedBox(),
                                  ],
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
