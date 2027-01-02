import 'dart:ui';

import 'package:budgie/blocs/budget_settings_bloc.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/custom_delayed_drag_listener.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:budgie/widgets/settings_page/category_textfields.dart';
import 'package:budgie/widgets/settings_page/choose_color_button.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class ManageCategoriesSection extends StatefulWidget {
  //TODO: maybe revert to stateless widget if possible
  final GlobalKey<FormState> formKey;
  const ManageCategoriesSection({super.key, required this.formKey});

  @override
  State<ManageCategoriesSection> createState() => _ManageCategoriesSectionState();
}

class _ManageCategoriesSectionState extends State<ManageCategoriesSection> {
  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsBloc, SettingsState>(
      listener: (context, state) {
        if (state is SettingsCategoriesUpdated) {
          context.read<BudgetSettingsBloc>().add(BudgetBlocCategoriesUpdated());
          context.read<SpendingOverviewBloc>().add(OverviewBlocCategoriesUpdated());
        }
      },
      buildWhen: (previous, current) => current is SettingsInitial || current is SettingsCategoriesUpdated,
      builder: (_, settingsState) {
        // Sort the categories
        List<Category> expenseCategories = [];
        List<Category> incomeCategories = [];
        List<Category> archivedCategories = [];
        for (final Category category in settingsState.categories.toList()) {
          if (category.isArchived) {
            archivedCategories.add(category);
          } else if (category.isExpense) {
            expenseCategories.add(category);
          } else {
            incomeCategories.add(category);
          }
        }

        return BlocBuilder<SettingsEditingTextCubit, String>(
          builder: (_, editingName) {
            return Form(
              key: widget.formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Manage Categories", style: Centre.semiTitleText),
                  SizedBox(height: 0.5.h),
                  Divider(),
                  SizedBox(height: 1.h),
                  Text("Expense Categories", style: Centre.semiTitle2Text),
                  SizedBox(height: 1.h),
                  ReorderableList(
                    categories: expenseCategories,
                    isExpense: true,
                    editingName: editingName,
                    formKey: widget.formKey,
                    positionAddTextField: expenseCategories.isEmpty ? 0 : expenseCategories.last.position + 1,
                  ),

                  SizedBox(height: 2.h),
                  Text("Income Categories", style: Centre.semiTitle2Text),
                  SizedBox(height: 1.h),
                  ReorderableList(
                    categories: incomeCategories,
                    editingName: editingName,
                    isExpense: false,
                    formKey: widget.formKey,
                    positionAddTextField: incomeCategories.isEmpty
                        ? (expenseCategories.isEmpty ? 0 : expenseCategories.last.position + 1)
                        : incomeCategories.last.position + 1,
                  ),

                  SizedBox(height: 2.h),
                  Text("Archived Categories", style: Centre.semiTitle2Text),
                  SizedBox(height: 1.h),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      archivedCategories.isEmpty
                          ? Text(
                              "No categories are archived.",
                              style: Centre.semiTitle2Text.copyWith(color: const Color.fromARGB(255, 150, 150, 150)),
                            )
                          : ListView.builder(
                              itemCount: archivedCategories.length,
                              physics: NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemBuilder: (context, index) {
                                final category = archivedCategories[index];
                                return Padding(
                                  padding: EdgeInsets.symmetric(vertical: 0.6.h, horizontal: 4.w),
                                  child: Row(
                                    children: [
                                      Container(
                                        margin: EdgeInsets.only(right: 3.w),
                                        width: 5.w,
                                        height: 5.w,
                                        decoration: BoxDecoration(
                                          color: Color(category.color),

                                          borderRadius: BorderRadius.all(Radius.circular(40)),
                                        ),
                                      ),
                                      Expanded(child: Text(category.name, style: Centre.listText)),

                                      CustomIconButton(
                                        onTap: () {
                                          context.read<SettingsBloc>().add(
                                            AddEditCategory(
                                              category: CategoriesCompanion(
                                                id: Value(category.id),
                                                isExpense: Value(category.isExpense),
                                                isArchived: Value(false),
                                              ),
                                            ),
                                          );
                                        },
                                        child: Icon(Icons.unarchive_outlined, size: 5.w, color: Centre.primaryColor),
                                      ),
                                      SizedBox(width: 3.w),

                                      CustomIconButton(
                                        onTap: () {
                                          // Confirm the decision in a dialog
                                          showDialog(
                                            context: context,
                                            builder: (_) {
                                              return BlocProvider.value(
                                                value: context.read<SettingsBloc>(),
                                                child: DeleteCategoryDialog(
                                                  categoryName: category.name,
                                                  categoryId: category.id,
                                                  isExpense: category.isExpense,
                                                ),
                                              );
                                            },
                                          );
                                        },
                                        child: Icon(Icons.delete, size: 5.w, color: Centre.primaryColor),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class ReorderableList extends StatelessWidget {
  final List<Category> categories;
  final bool isExpense;
  final String editingName;
  final GlobalKey<FormState> formKey;
  final int positionAddTextField;
  ReorderableList({
    super.key,
    required this.categories,
    required this.editingName,
    required this.formKey,
    required this.positionAddTextField,
    required this.isExpense,
  });

  // Defined inside of CategoryTextField
  late TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReorderableListView.builder(
          scrollDirection: Axis.vertical,
          itemCount: categories.length,
          physics: NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          onReorderStart: (_) {
            // Unfocus the textfield when dragging starts
            FocusManager.instance.primaryFocus?.unfocus();
          },
          buildDefaultDragHandles: false,
          proxyDecorator: (child, index, animation) {
            return AnimatedBuilder(
              animation: animation,
              builder: (BuildContext context, Widget? child) {
                final double animValue = Curves.easeInOut.transform(animation.value);
                final double elevation = lerpDouble(1, 6, animValue)!;
                final double scale = lerpDouble(1, 1.02, animValue)!;
                return Transform.scale(
                  scale: scale,
                  // Create a Card based on the color and the content of the dragged one
                  // and set its elevation to the animated value.
                  child: Card(elevation: elevation, color: Centre.dialogBgColor, child: child),
                );
              },
              child: child,
            );
          },
          itemBuilder: (context, index) {
            final category = categories[index];
            return CustomDelayedDragStartListener(
              index: index,
              key: ValueKey(category),
              child: BlocProvider<ChooseColorCubit>(
                create: (context) => ChooseColorCubit([category.color]),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: category.name == (isExpense ? "Other Expenses" : "Other Incomes") ? 1.4.h : 0.6.h,
                    horizontal: 4.w,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.drag_handle, size: 4.w, color: Centre.offWhite),
                      SizedBox(width: 4.w),

                      if (editingName != category.name)
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (formKey.currentState!.validate()) {
                                context.read<SettingsEditingTextCubit>().editing(name: category.name);
                              }
                            },
                            child: Text(category.name, style: Centre.listText),
                          ),
                        )
                      else ...[
                        CategoryTextField(
                          existingCategories: categories.map((item) => item.name).toList()..remove(category.name),
                          previousText: category.name,
                          controller: controller,
                        ),
                        Spacer(),
                      ],
                      ChooseColorBtn(categoryId: category.id),

                      SizedBox(width: 3.w),
                      category.name == (isExpense ? "Other Expenses" : "Other Incomes")
                          ? SizedBox(width: 9.5.w)
                          : editingName == category.name
                          ? CustomIconButton(
                              onTap: () {
                                if (formKey.currentState!.validate()) {
                                  context.read<SettingsEditingTextCubit>().editing(name: "");
                                  context.read<SettingsBloc>().add(
                                    AddEditCategory(
                                      category: CategoriesCompanion(
                                        id: Value(category.id),
                                        name: Value(controller.text),
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Icon(Icons.check, size: 5.w, color: Centre.primaryColor),
                            )
                          : CustomIconButton(
                              onTap: () {
                                context.read<SettingsBloc>().add(
                                  AddEditCategory(
                                    category: CategoriesCompanion(id: Value(category.id), isArchived: Value(true)),
                                  ),
                                );
                              },
                              child: Icon(Icons.archive_outlined, size: 5.w, color: Centre.primaryColor),
                            ),
                    ],
                  ),
                ),
              ),
            );
          },
          onReorderItem: (oldIndex, newIndex) {
            final movedItem = categories.removeAt(oldIndex);
            categories.insert(newIndex, movedItem);
            context.read<SettingsBloc>().add(CategoriesReorder(reorderedList: categories));
          },
        ),

        SizedBox(height: 0.6.h),
        BlocProvider<ChooseColorCubit>(
          create: (context) => ChooseColorCubit([]),
          child: AddCategoryTextField(
            existingCategories: context.read<SettingsBloc>().categories.map((item) => item.name).toList(),
            positionToInsert: positionAddTextField,
            isExpense: isExpense,
          ),
        ),
      ],
    );
  }
}
