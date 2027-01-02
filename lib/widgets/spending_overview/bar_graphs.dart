import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/models/transaction_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:sizer/sizer.dart';

class BarGraphBoxes extends StatefulWidget {
  final int month;

  const BarGraphBoxes({super.key, required this.month});

  @override
  State<BarGraphBoxes> createState() => _BarGraphBoxesState();
}

class _BarGraphBoxesState extends State<BarGraphBoxes> with TickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    duration: const Duration(milliseconds: 1000),
    vsync: this,
  );
  late final Animation<double> animation = CurvedAnimation(parent: controller, curve: Curves.fastLinearToSlowEaseIn);
  late final bool includeFixedCosts;

  @override
  void initState() {
    super.initState();
    includeFixedCosts = context.read<SettingsBloc>().state.appSetting.includeFixedCosts;
    controller.forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
      buildWhen: (previous, current) => current is ListOverviewState,
      builder: (_, state) {
        MonthTransactions monthInfo = (state as ListOverviewState).monthTransactions[widget.month - 1];
        List<CategoryTransactions> sortedExpenseCategories =
            [...monthInfo.categories].where((cat) => cat.category.isExpense).toList()
              ..sort((a, b) => a.category.position.compareTo(b.category.position));
        double perDollarWidth = state.perDollarWidth;
        return Column(
          children: [
            AnimatedBuilder(
              animation: animation,
              builder: (context, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width:
                        (monthInfo.totalMoneyWidth * perDollarWidth > Centre.listViewBarGraphWidth
                            ? Centre.maxBarGraphWidth
                            : Centre.listViewBarGraphWidth) *
                        animation.value,
                    child: child,
                  ),
                );
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (includeFixedCosts)
                    for (int i = 0; i < (monthInfo.fixedCosts?.length ?? 0); i++)
                      Container(
                        height: 1.8.h,
                        width: monthInfo.fixedCosts![i].amount * perDollarWidth,
                        color: Centre.greyPalette[i % Centre.greyPalette.length],
                      ),

                  for (var i = 0; i < sortedExpenseCategories.length; i++)
                    Builder(
                      builder: (context) {
                        final categoryInfo = sortedExpenseCategories[i];
                        final isLast = i == sortedExpenseCategories.length - 1;
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.only(
                                topRight: Radius.circular(
                                  (categoryInfo.total > categoryInfo.limit && categoryInfo.limit != 0 ||
                                          categoryInfo.limit == 0)
                                      ? isLast
                                            ? 8
                                            : 0
                                      : 8,
                                ),
                                bottomRight: Radius.circular(
                                  (categoryInfo.total > categoryInfo.limit && categoryInfo.limit != 0 ||
                                          categoryInfo.limit == 0)
                                      ? isLast
                                            ? 8
                                            : 0
                                      : 8,
                                ),
                              ),

                              child: Container(
                                height: 1.8.h,
                                width:
                                    (categoryInfo.total > categoryInfo.limit && categoryInfo.limit != 0
                                        ? categoryInfo.limit
                                        : categoryInfo.total) *
                                    perDollarWidth,

                                color: Color(categoryInfo.category.color),
                                child: categoryInfo.total > categoryInfo.limit && categoryInfo.limit != 0
                                    ? CustomPaint(
                                        painter: DiagonalStripesPainter(
                                          color: const Color.fromARGB(255, 195, 7, 20),
                                          spacing: 13,
                                          lineWidth: 1.5,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            ClipRRect(
                              borderRadius: BorderRadius.only(
                                topRight: Radius.circular(categoryInfo.total < categoryInfo.limit && isLast ? 8 : 0),
                                bottomRight: Radius.circular(categoryInfo.total < categoryInfo.limit && isLast ? 8 : 0),
                              ),
                              child: Container(
                                height: 1.8.h,
                                width:
                                    (categoryInfo.total >= categoryInfo.limit
                                        ? 0
                                        : categoryInfo.limit - categoryInfo.total) *
                                    perDollarWidth,
                                color: Color(categoryInfo.category.color).withValues(alpha: 0.05),
                                child: CustomPaint(
                                  painter: DotPatternPainter(dotColor: Color(categoryInfo.category.color)),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
            SizedBox(height: 1.h),
            SizedBox(
              width: 90.w,
              child: Wrap(
                spacing: 3.w,
                runSpacing: 0.4.h,
                children: [
                  if (includeFixedCosts)
                    for (int i = 0; i < (monthInfo.fixedCosts?.length ?? 0); i++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 0.6.h,
                            width: 0.6.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(9),
                              color: Centre.greyPalette[i % Centre.greyPalette.length],
                            ),

                            margin: EdgeInsets.only(right: 1.w),
                          ),
                          Text("\$${(monthInfo.fixedCosts![i].amount / 100).toStringAsFixed(2)}"),
                        ],
                      ),
                  for (CategoryTransactions categoryInfo in sortedExpenseCategories)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 0.6.h,
                          width: 0.6.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            color: Color(categoryInfo.category.color),
                          ),

                          margin: EdgeInsets.only(right: 1.w),
                        ),
                        Text("\$${(categoryInfo.total / 100).toStringAsFixed(2)}"),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class DotPatternPainter extends CustomPainter {
  const DotPatternPainter({required this.dotColor, this.spacing = 5, this.radius = 1.3});
  final Color dotColor;
  final double spacing;
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dotColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    var row = 0;
    for (double y = spacing / 2 - 1; y < size.height; y += spacing, row++) {
      final xOffset = row.isEven ? 0.0 : spacing / 4;
      var column = 0;
      for (double x = (spacing + 2) / 2 + xOffset - 3; x < size.width; x += spacing + 2, column++) {
        if ((row + column).isEven) {
          canvas.drawCircle(Offset(x, y), radius, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant DotPatternPainter oldDelegate) =>
      dotColor != oldDelegate.dotColor || spacing != oldDelegate.spacing || radius != oldDelegate.radius;
}

class DiagonalStripesPainter extends CustomPainter {
  const DiagonalStripesPainter({required this.color, this.spacing = 16, this.lineWidth = 2});
  final Color color;
  final double spacing;
  final double lineWidth;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = lineWidth;
    for (double x = -size.height; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant DiagonalStripesPainter oldDelegate) =>
      color != oldDelegate.color || spacing != oldDelegate.spacing || lineWidth != oldDelegate.lineWidth;
}
