import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart' show Category;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class DeleteCategoryDialog extends StatefulWidget {
  final String categoryName;
  final int categoryId;
  final bool isExpense;

  const DeleteCategoryDialog({
    super.key,
    required this.categoryName,
    required this.categoryId,
    required this.isExpense,
  });

  @override
  State<DeleteCategoryDialog> createState() => _DeleteCategoryDialogState();
}

class _DeleteCategoryDialogState extends State<DeleteCategoryDialog> {
  final ScrollController scrollController = ScrollController();
  int? transferToCategoryId;
  List<Category> categoriesToChooseFrom = [];

  @override
  void initState() {
    super.initState();
    categoriesToChooseFrom = context.read<SettingsBloc>().categories.toList();

    for (final category in context.read<SettingsBloc>().categories) {
      if (category.name == (widget.isExpense ? "Other Expenses" : "Other Incomes")) {
        transferToCategoryId = category.id;
      }
      if (category.name == widget.categoryName) {
        categoriesToChooseFrom.remove(category);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Centre.dialogBgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      elevation: 1,
      contentPadding: EdgeInsets.symmetric(horizontal: 4.w),
      insetPadding: EdgeInsets.symmetric(horizontal: 10.w),
      content: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (_, settingsState) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: ConditionalWarmFilter(
              enabled: settingsState.appSetting.warmModeToggled,
              child: Material(
                color: Centre.dialogBgColor,
                borderRadius: BorderRadius.circular(30),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 3.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text("Are you sure?", style: Centre.titleText),
                      SizedBox(height: 1.h),
                      Text("Delete \"${widget.categoryName}\"?", style: Centre.semiTitle2Text),
                      SizedBox(height: 2.h),
                      Text(
                        "Move ${widget.categoryName}'s transactions into another category?",
                        style: Centre.listText,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                      ),
                      Container(
                        margin: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                        padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 3.w),
                        decoration: BoxDecoration(
                          color: const Color(0xFF232536),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: RawScrollbar(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          interactive: false,
                          trackVisibility: true,
                          thumbVisibility: true,
                          controller: scrollController,
                          thumbColor: Centre.primaryColor.withAlpha(200),
                          radius: const Radius.circular(8),
                          thickness: 0.5.h,
                          child: SingleChildScrollView(
                            controller: scrollController,
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final category in categoriesToChooseFrom)
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          transferToCategoryId = category.id;
                                        });
                                      },
                                      splashColor: Centre.bgSplashColor,
                                      highlightColor: Centre.bgSplashColor,
                                      borderRadius: BorderRadius.circular(8),

                                      child: Padding(
                                        padding: EdgeInsets.only(bottom: 2.h),
                                        child: Ink(
                                          decoration: BoxDecoration(
                                            border: transferToCategoryId == category.id
                                                ? BoxBorder.all(color: Centre.accentColor, width: 2)
                                                : null,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.5.h),
                                          child: Text(
                                            category.name,
                                            style: Centre.listText.copyWith(color: Color(category.color)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 1.h),
                      Text("or", style: Centre.semiTitleText, textAlign: TextAlign.center),
                      SizedBox(height: 1.5.h),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              transferToCategoryId = null;
                            });
                          },

                          splashColor: Centre.bgSplashColor,
                          highlightColor: Centre.bgSplashColor,
                          borderRadius: BorderRadius.circular(8),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 34, 36, 51),

                              border: transferToCategoryId != null
                                  ? null
                                  : BoxBorder.all(color: Centre.accentColor, width: 2),
                              borderRadius: BorderRadius.circular(10),
                            ),

                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.5.h),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("Delete", style: Centre.semiTitle2Text.copyWith(color: Colors.red)),
                                  SizedBox(height: 0.5.h),

                                  Text(
                                    "Delete ${widget.categoryName}'s transactions. ",
                                    style: Centre.listText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                                  ),
                                  SizedBox(height: 0.5.h),
                                  Text(
                                    "This cannot be undone. Backup if needed",
                                    textAlign: TextAlign.center,
                                    style: Centre.listText.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 2.h),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text("Cancel"),
                          ),
                          TextButton(
                            onPressed: () {
                              context.read<SettingsBloc>().add(
                                DeleteCategory(id: widget.categoryId, transferToCategoryId: transferToCategoryId),
                              );
                              Navigator.pop(context);
                            },
                            child: Text("OK"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Transactions, Plans, Plan Entries, Budget Periods, Account Balances
enum DeletingFrom { transactions, plans, planEntries, budgetPeriods, accountBalances }

class DeleteConfirmationDialog extends StatelessWidget {
  final DeletingFrom type;
  final int id;
  final int? secondId;

  const DeleteConfirmationDialog({super.key, required this.type, required this.id, this.secondId});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(40))),
      backgroundColor: Centre.dialogBgColor,
      elevation: 5,
      content: SizedBox(
        width: 70.w,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Are you sure?", style: Centre.semiTitleText),
            SizedBox(height: 2.h),
            Text("This cannot be undone", maxLines: 2, style: Centre.listText),
            SizedBox(height: 2.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context, false);
                  },
                  child: Text("Cancel", style: Centre.semiTitle2Text),
                ),
                TextButton(
                  onPressed: () {
                    switch (type) {
                      case DeletingFrom.transactions:
                        context.read<SpendingOverviewBloc>().add(TxnDelete(id: id));

                        break;
                      case DeletingFrom.plans:
                        context.read<ExpensePlanBloc>().add(PlanDelete(id: id));

                        break;
                      case DeletingFrom.planEntries:
                        context.read<ExpensePlanBloc>().add(PlanEntryDelete(entryId: id, planId: secondId!));

                        break;
                      case DeletingFrom.budgetPeriods:
                        context.read<SettingsBloc>().add(DeletePeriod(id: id));

                        break;
                      case DeletingFrom.accountBalances:
                        context.read<SettingsBloc>().add(DeleteAccount(id: id));

                        break;
                    }

                    Navigator.pop(context, true);
                  },
                  child: Text("OK", style: Centre.semiTitle2Text),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
