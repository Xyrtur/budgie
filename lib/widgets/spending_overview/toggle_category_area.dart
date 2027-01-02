import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class ToggleCategoryArea extends StatefulWidget {
  final bool isPortrait;

  const ToggleCategoryArea({super.key, required this.isPortrait});

  @override
  State<ToggleCategoryArea> createState() => _ToggleCategoryAreaState();
}

class _ToggleCategoryAreaState extends State<ToggleCategoryArea> {
  final ScrollController categoryScrollController = ScrollController();

  @override
  void dispose() {
    categoryScrollController.dispose();
    super.dispose();
  }

  Color rippleColor(Color color, bool isSplash) {
    final hsl = HSLColor.fromColor(color);

    return hsl
        .withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation * 0.9).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: isSplash ? 0.45 : 0.20);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: ScrollbarTheme(
        data: ScrollbarThemeData(
          thumbColor: WidgetStateProperty.all(Centre.graphLinesColor),
          trackBorderColor: WidgetStateProperty.all(Centre.scrollTrackColor),
          thickness: WidgetStateProperty.all(4.0),
          radius: const Radius.circular(8),
          trackColor: WidgetStateProperty.all(Centre.scrollTrackColor),
        ),
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: Scrollbar(
            controller: categoryScrollController,
            trackVisibility: true,
            thumbVisibility: true,
            scrollbarOrientation: ScrollbarOrientation.left,
            child: SingleChildScrollView(
              controller: categoryScrollController,

              child: Column(
                children: [
                  SizedBox(height: widget.isPortrait ? 0 : 2.h),
                  BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
                    builder: (_, state) {
                      (state as GraphOverviewState);

                      List<Category> sortedCategories = [state.categories["Total Expenses"]!];
                      final sortedSublist =
                          state.categories.values.where((category) => category.name != "Total Expenses").toList()
                            ..sort((a, b) => a.position.compareTo(b.position));
                      sortedCategories.addAll(sortedSublist);

                      return Wrap(
                        direction: widget.isPortrait ? Axis.horizontal : Axis.vertical,
                        alignment: widget.isPortrait ? WrapAlignment.center : WrapAlignment.start,
                        runSpacing: 1.5.h,
                        spacing: widget.isPortrait ? 5.w : 3.w,
                        children: [
                          for (Category category in sortedCategories)
                            Ink(
                              decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.9),
                                    offset: const Offset(3, 4),
                                    blurRadius: 15,
                                  ),
                                  state.categoriesToggled[category.name]!
                                      ? BoxShadow(
                                          color: Color(category.color).withValues(alpha: 0.1),
                                          offset: const Offset(3, 3),
                                          blurRadius: 15,
                                        )
                                      : BoxShadow(),
                                ],
                                color: state.categoriesToggled[category.name]!
                                    ? Color(category.color).withValues(alpha: 0.9)
                                    : Color(category.color).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(30),
                                border: BoxBorder.all(color: Color(category.color), width: 0.4.w),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(30),
                                radius: 20,
                                splashColor: state.categoriesToggled[category.name]!
                                    ? Centre.bgSplashColor
                                    : rippleColor(Color(category.color), true),

                                highlightColor: state.categoriesToggled[category.name]!
                                    ? Centre.bgSplashColor
                                    : rippleColor(Color(category.color), false),

                                onTap: () {
                                  context.read<SpendingOverviewBloc>().add(
                                    GraphOverviewToggleCategory(categoryName: category.name),
                                  );
                                },

                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),

                                  child: Text(
                                    category.name,
                                    style: Centre.listText.copyWith(
                                      fontSize: widget.isPortrait ? 15.sp : 14.5.sp,
                                      fontWeight: FontWeight.bold,
                                      color: state.categoriesToggled[category.name]!
                                          ? Centre.bgColor
                                          : Color(category.color),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: widget.isPortrait ? 5.h : 2.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
