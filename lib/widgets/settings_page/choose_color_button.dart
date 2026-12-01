import 'package:aligned_dialog/aligned_dialog.dart';
import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/expense_plan_bloc.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/choose_color_dialog.dart';
import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class ChooseColorBtn extends StatelessWidget {
  final int? categoryId;
  final bool? editingEntryColors;
  final int? planId;
  final int? entryId;
  final bool inExpensePlansPage;
  const ChooseColorBtn({
    super.key,
    this.categoryId,
    this.inExpensePlansPage = false,
    this.editingEntryColors,
    this.planId,
    this.entryId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChooseColorCubit, List<int>>(
      builder: (_, colorList) {
        return Builder(
          builder: (context) {
            return !inExpensePlansPage
                ? GestureDetector(
                    onTap: () {
                      showAlignedDialog(
                        followerAnchor: Alignment.topRight,
                        targetAnchor: Alignment.bottomRight,
                        barrierColor: Colors.transparent,
                        offset: Offset(0, 1.h),
                        context: context,
                        builder: (BuildContext dialogContext) {
                          return MultiBlocProvider(
                            providers: [
                              BlocProvider<ChooseColorCubit>.value(value: context.read<ChooseColorCubit>()),
                              BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                            ],
                            child: ChooseColorDialog(colorsToChooseFrom: Centre.colors, inSettingsPage: true),
                          );
                        },
                      ).then((_) {
                        if (!context.mounted) return;

                        if (context.read<ChooseColorCubit>().state.isNotEmpty) {
                          // If editing category colors, send to settings bloc
                          // If for a category that will be added, do nothing because adding a category checks CHooseColorCubit directly
                          if (categoryId != null) {
                            context.read<SettingsBloc>().add(
                              AddEditCategory(
                                category: CategoriesCompanion(
                                  id: Value(categoryId!),
                                  color: Value(context.read<ChooseColorCubit>().state.first),
                                ),
                              ),
                            );
                          }
                        }
                      });
                    },
                    child: Container(
                      margin: EdgeInsets.only(right: 2.w),
                      width: 6.w,
                      height: 6.w,
                      decoration: BoxDecoration(
                        color: colorList.isEmpty ? Colors.transparent : Color(colorList[0]),
                        border: Border.all(color: Colors.white, width: 1.5),
                        borderRadius: BorderRadius.all(Radius.circular(40)),
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () async {
                      // Stops focus from going back to text fields after dialog closes
                      FocusManager.instance.primaryFocus?.unfocus();

                      List<Color> colorsToChooseFrom = [];
                      if (editingEntryColors!) {
                        colorsToChooseFrom = Centre.colors;
                      } else {
                        colorsToChooseFrom = (await context.read<BudgieDatabase>().fetchEntryColorsForPlan(
                          planId!,
                        )).map((value) => Color(value)).toList();
                      }
                      if (!context.mounted) return;

                      showAlignedDialog(
                        followerAnchor: Alignment.topLeft,
                        targetAnchor: Alignment.bottomLeft,
                        barrierColor: Colors.transparent,
                        offset: Offset(0, 1.h),
                        context: context,
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider<ChooseColorCubit>.value(value: context.read<ChooseColorCubit>()),
                            BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
                          ],
                          child: ChooseColorDialog(colorsToChooseFrom: colorsToChooseFrom, inSettingsPage: false),
                        ),
                      ).then((_) {
                        if (!context.mounted) return;

                        context.read<ExpensePlanBloc>().add(
                          EntryColorsChanged(
                            entryId: entryId!,
                            planId: planId!,
                            newColors: context.read<ChooseColorCubit>().state,
                          ),
                        );
                      });
                    },
                    child: colorList.isEmpty
                        ? Container(
                            width: 6.w,
                            height: 6.w,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              border: Border.all(color: Colors.white, width: 1.5),
                              borderRadius: BorderRadius.all(Radius.circular(5)),
                            ),
                          )
                        : Row(
                            spacing: 2.w,
                            children: [
                              for (int color in colorList)
                                Container(
                                  width: 6.w,
                                  height: 6.w,
                                  decoration: BoxDecoration(
                                    color: Color(color),
                                    border: Border.all(color: Colors.white, width: 1.5),
                                    borderRadius: BorderRadius.all(Radius.circular(5)),
                                  ),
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
