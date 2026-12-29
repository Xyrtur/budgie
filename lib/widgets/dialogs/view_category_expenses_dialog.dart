import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/add_edit_expense_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class ViewCategoryExpensesDialog extends StatelessWidget {
  final String categoryName;
  final int monthNum;
  final int index;
  const ViewCategoryExpensesDialog({
    super.key,
    required this.categoryName,
    required this.monthNum,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: EdgeInsets.symmetric(vertical: 3.h, horizontal: 8.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      backgroundColor: Centre.dialogBgColor,
      insetPadding: EdgeInsets.symmetric(horizontal: 10.w),
      elevation: 1,
      content: BlocConsumer<SpendingOverviewBloc, SpendingOverviewState>(
        listener: (_, state) {
          if (state is ListOverviewState && state.monthTransactions[monthNum - 1].categories.isEmpty) {
            Navigator.pop(context);
          }
        },
        buildWhen: (previous, current) => current is ListOverviewState,
        builder: (_, state) {
          List<CategoryTransactions> catTxns = (state as ListOverviewState).monthTransactions[monthNum - 1].categories;
          List<Transaction> expenseList = catTxns.isEmpty || index > catTxns.length - 1
              ? []
              : catTxns.where((cat) => cat.category.isExpense).toList()[index].transactions;
          return Container(
            constraints: BoxConstraints(minHeight: 25.h, maxHeight: 50.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("$categoryName List", style: Centre.semiTitleText),
                SizedBox(height: 0.5.h),
                Divider(height: 0.2.h, color: Color.fromARGB(255, 73, 77, 107)),
                SizedBox(height: 0.5.h),

                Text(
                  "Select an expense to edit",
                  style: Centre.listText.copyWith(fontSize: 14.sp, fontStyle: FontStyle.italic),
                ),
                Align(
                  alignment: AlignmentGeometry.centerEnd,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      splashColor: Centre.bgSplashColor,
                      borderRadius: BorderRadius.circular(7),

                      onTap: () {
                        context.read<CategoryIsDescendingCubit>().toggle();
                      },

                      child: Ink(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 2.5.w),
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
                                        child: Icon(Icons.south, size: 3.5.w, color: Centre.offWhite),
                                      ),
                                      Positioned(
                                        left: 3.w,
                                        child: Icon(Icons.sort, size: 4.w, color: Centre.offWhite),
                                      ),
                                      SizedBox(width: 8.w),
                                    ],
                                  );
                                },
                              ),

                              Text("Amount", style: Centre.listText),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                Flexible(
                  child: RawScrollbar(
                    crossAxisMargin: -3.w,
                    interactive: false,
                    scrollbarOrientation: ScrollbarOrientation.left,
                    trackVisibility: true,
                    thumbVisibility: true,
                    thumbColor: Centre.graphLinesColor.withAlpha(200),
                    radius: const Radius.circular(8),
                    thickness: 0.3.h,
                    child: SingleChildScrollView(
                      physics: BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 0.2.h,
                            width: double.infinity,
                            child: ColoredBox(color: Color.fromARGB(255, 42, 45, 63)),
                          ),
                          for (int i = 0; i < expenseList.length; i++) ...[
                            GestureDetector(
                              onTap: () async {
                                List<Category> categories = await context.read<BudgieDatabase>().fetchCategories();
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
                                          create: (context) => AddExpenseCategoryBtnsCubit(expenseList[i].categoryId),
                                        ),
                                        BlocProvider<DatesSelectedCubit>(
                                          create: (context) => DatesSelectedCubit(dates: [expenseList[i].date]),
                                        ),
                                        BlocProvider<IsIncomeToggleCubit>(
                                          create: (context) => IsIncomeToggleCubit(isIncome: false),
                                        ),
                                        BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                                        BlocProvider.value(value: context.read<SpendingOverviewBloc>()),
                                      ],
                                      child: AddEditExpenseDialog(
                                        editingExpense: expenseList[i],
                                        expenseCategories: expenseCategories,
                                        incomeCategories: incomeCategories,
                                      ),
                                    );
                                  },
                                );
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 1.8.h, horizontal: 8.w),
                                color: i % 2 == 0 ? Centre.dialogBgColor : Centre.navBarColor,

                                child: Row(
                                  children: [
                                    Text(expenseList[i].title, style: Centre.listText.copyWith(fontSize: 15.sp)),
                                    Spacer(),
                                    Text(
                                      "\$${(expenseList[i].value / 100).toStringAsFixed(2)}",
                                      style: Centre.listText.copyWith(fontSize: 15.sp),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(
                              height: 0.2.h,
                              width: double.infinity,
                              child: ColoredBox(color: Color.fromARGB(255, 42, 45, 63)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
