import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/screens/landing_pageview.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/dialogs/dialog_textfield.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/month_year_picker.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

class AddEditExpenseDialog extends StatelessWidget {
  final Transaction? editingExpense;
  final List<Category> expenseCategories;
  final List<Category> incomeCategories;

  AddEditExpenseDialog({
    super.key,
    required this.editingExpense,
    required this.expenseCategories,
    required this.incomeCategories,
  });

  final formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  late final TextEditingController amountController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final ValueNotifier<List<DateTime?>> dateResult = ValueNotifier<List<DateTime?>>([]);

  @override
  Widget build(BuildContext context) {
    nameController.text = editingExpense?.title ?? "";
    amountController.text = editingExpense == null ? "" : (editingExpense!.value / 100).toStringAsFixed(2);

    dateResult.addListener(() {
      context.read<DatesSelectedCubit>().updateSingle(date: dateResult.value.first!);
    });

    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      elevation: 1,

      content: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (_, settingsState) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: ConditionalWarmFilter(
              enabled: settingsState.appSetting.warmModeToggled,
              child: Material(
                borderRadius: BorderRadius.circular(30),
                color: Centre.dialogBgColor,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 3.w),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Row(
                            children: [
                              Expanded(
                                child: DialogInfoTextField(
                                  isName: true,
                                  controller: nameController,
                                  autofocus: editingExpense == null ? true : false,
                                ),
                              ),
                              SizedBox(width: editingExpense != null ? 5.w : 0),
                              editingExpense != null
                                  ? CustomIconButton(
                                      onTap: () {
                                        showDialog<bool>(
                                          context: context,
                                          builder: (BuildContext _) {
                                            return BlocProvider.value(
                                              value: context.read<SpendingOverviewBloc>(),
                                              child: DeleteConfirmationDialog(
                                                type: DeletingFrom.transactions,
                                                id: editingExpense!.id,
                                              ),
                                            );
                                          },
                                        ).then((val) {
                                          if (val ?? false) {
                                            if (!context.mounted) return;
                                            Navigator.pop(context);
                                          }
                                        });
                                      },
                                      child: Icon(Icons.delete, size: 5.w, color: Centre.primaryColor),
                                    )
                                  : SizedBox(),
                            ],
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Container(
                          margin: EdgeInsets.symmetric(horizontal: 2.w),
                          padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 3.w),
                          decoration: BoxDecoration(
                            color: const Color(0xFF232536),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: RawScrollbar(
                            padding: EdgeInsets.symmetric(horizontal: 4.w),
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
                              child: BlocBuilder<IsIncomeToggleCubit, bool>(
                                builder: (_, isIncome) {
                                  return BlocBuilder<AddExpenseCategoryBtnsCubit, int>(
                                    builder: (_, categorySelected) {
                                      return Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          for (Category category in isIncome ? incomeCategories : expenseCategories)
                                            GestureDetector(
                                              onTap: () {
                                                context.read<AddExpenseCategoryBtnsCubit>().update(id: category.id);
                                              },
                                              child: Container(
                                                constraints: BoxConstraints(minWidth: 18.w),
                                                margin: EdgeInsets.only(bottom: 1.5.h),
                                                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: categorySelected == category.id
                                                      ? Border.all(color: Color(category.color))
                                                      : null,
                                                ),
                                                child: Text(category.name.toString()),
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Row(
                            children: [
                              Text("Amount", style: Centre.semiTitleText),
                              SizedBox(width: 3.w),

                              SizedBox(
                                width: 23.w,
                                child: DialogInfoTextField(isName: false, controller: amountController),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  context.read<IsIncomeToggleCubit>().toggle();
                                  context.read<AddExpenseCategoryBtnsCubit>().update(
                                    id: context.read<IsIncomeToggleCubit>().state
                                        ? incomeCategories.first.id
                                        : expenseCategories.first.id,
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Centre.shadowbgColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: EdgeInsets.all(1.h),
                                  margin: EdgeInsets.only(right: 1.w),
                                  child: BlocBuilder<IsIncomeToggleCubit, bool>(
                                    builder: (_, isIncome) {
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(milliseconds: 250),
                                            curve: Curves.easeInOut,
                                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                                            decoration: BoxDecoration(
                                              color: isIncome ? Centre.secondaryColor : Colors.transparent,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text("Income", style: Centre.semiTitle2Text),
                                          ),

                                          SizedBox(height: 1.h),
                                          AnimatedContainer(
                                            duration: const Duration(milliseconds: 250),
                                            curve: Curves.easeInOut,
                                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                                            decoration: BoxDecoration(
                                              color: !isIncome ? Centre.secondaryColor : Colors.transparent,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text("Expense", style: Centre.semiTitle2Text),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),

                              Spacer(),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CustomIconButton(
                                        onTap: () {
                                          // Stops focus from going back to text fields after dialog closes
                                          FocusManager.instance.primaryFocus?.unfocus();

                                          showDialog(
                                            context: context,
                                            builder: (_) => BlocProvider<SettingsBloc>.value(
                                              value: context.read<SettingsBloc>(),
                                              child: CustomMonthPicker(
                                                dateSelected: context.read<DatesSelectedCubit>().state.first,
                                              ),
                                            ),
                                          ).then((date) {
                                            if (date != null) {
                                              dateResult.value = date;
                                            }
                                          });
                                        },
                                        child: Icon(Icons.calendar_month, size: 6.w, color: Centre.primaryColor),
                                      ),
                                      SizedBox(width: 2.w),
                                      BlocBuilder<DatesSelectedCubit, List<DateTime?>>(
                                        builder: (_, dateChosen) {
                                          return Text(
                                            dateChosen.first != null
                                                ? DateFormat('MMM, y').format(dateChosen.first!)
                                                : "",
                                            style: Centre.semiTitle2Text,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 2.h),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      CustomIconButton(
                                        onTap: () {
                                          Navigator.pop(context);
                                        },
                                        child: Icon(Icons.close, size: 6.w, color: Centre.primaryColor),
                                      ),
                                      SizedBox(width: 3.w),
                                      CustomIconButton(
                                        onTap: () {
                                          if (formKey.currentState!.validate()) {
                                            context.read<SpendingOverviewBloc>().add(
                                              TxnAddEdit(
                                                txn: TransactionsCompanion(
                                                  id: editingExpense == null
                                                      ? const Value.absent()
                                                      : Value(editingExpense!.id),
                                                  title: Value(nameController.text),
                                                  value: Value((double.parse(amountController.text) * 100).round()),
                                                  categoryId: Value(context.read<AddExpenseCategoryBtnsCubit>().state),
                                                  date: Value(context.read<DatesSelectedCubit>().state.first!),
                                                ),
                                              ),
                                            );
                                            Navigator.pop(context);
                                          }
                                        },
                                        child: Icon(Icons.check, size: 6.w, color: Centre.primaryColor),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 1.h),
                      ],
                    ),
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
