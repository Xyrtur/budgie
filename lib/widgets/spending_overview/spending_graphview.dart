import 'package:auto_size_text/auto_size_text.dart';
import 'package:budgie/models/graph_totals.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/repository.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sizer/sizer.dart';

class SpendingGraph extends StatelessWidget {
  final bool isPortrait;
  final List<YearTotals> yeartotals;
  final List<int> yearsSelected;
  final Map<String, bool> categoriesToggled;
  final Map<String, Category> categories;
  final PageController pageController;
  final void Function() toggleLandscapeOnPressed;

  const SpendingGraph({
    super.key,
    required this.isPortrait,
    required this.yearsSelected,
    required this.yeartotals,
    required this.toggleLandscapeOnPressed,
    required this.pageController,
    required this.categoriesToggled,
    required this.categories,
  });

  double getChartInterval(double maxValue) {
    if (maxValue <= 60) {
      return 10;
    } else if (maxValue <= 100) {
      return 20;
    } else if (maxValue <= 200) {
      return 40;
    } else if (maxValue <= 400) {
      return 50;
    } else if (maxValue <= 1000) {
      return 100;
    } else if (maxValue <= 2000) {
      return 200;
    } else if (maxValue <= 4000) {
      return 500;
    }
    return 1000;
  }

  FlBorderData get borderData => FlBorderData(
    show: true,
    border: Border(
      bottom: BorderSide(color: Centre.graphLinesColor),
      left: BorderSide(color: Centre.graphLinesColor),
      right: const BorderSide(color: Colors.transparent),
      top: BorderSide(color: Centre.graphLinesColor),
    ),
  );

  SideTitles get bottomTitles =>
      SideTitles(showTitles: true, reservedSize: 32, interval: 1, getTitlesWidget: bottomTitleWidgets);

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    const style = TextStyle(fontWeight: FontWeight.w600, fontSize: 14);
    String text = switch (value.toInt()) {
      1 => 'Feb',
      3 => 'Apr',
      5 => 'Jun',
      7 => 'Aug',
      9 => 'Oct',
      11 => 'Dec',
      _ => '',
    };

    return SideTitleWidget(
      meta: meta,
      space: 10,
      child: Text(text, style: style),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currYear = DateTime.now().year;
    final sortedCategoriesByYear = {
      for (final yearInfo in yeartotals)
        yearInfo.year: yearInfo.categoryTotals.values.toList()
          ..sort((a, b) => categories[a.name]!.position.compareTo(categories[b.name]!.position)),
    };

    final lineBars = [
      for (YearTotals yearInfo in yeartotals)
        for (CategoryTotals catInfo in sortedCategoriesByYear[yearInfo.year]!)
          if (categoriesToggled[catInfo.name]!)
            LineChartBarData(
              color: Color(catInfo.color).withValues(
                alpha: currYear - yearInfo.year <= 0 ? 1.0 : (1.0 - (currYear - yearInfo.year) * 0.2).clamp(0.2, 0.8),
              ),
              dashArray: yearInfo.year == currYear ? null : [4, 3 + (currYear - yearInfo.year) * 5],
              isStrokeCapRound: true,
              barWidth: 2.5,
              spots: [for (int i = 0; i < 12; i++) FlSpot(i.toDouble(), catInfo.monthTotals[i] / 100)],
            ),
    ];
    if (categoriesToggled["Total Expenses"]!) {
      for (YearTotals yearInfo in yeartotals) {
        lineBars.add(
          LineChartBarData(
            color: Centre.primaryColor.withValues(
              alpha: currYear - yearInfo.year <= 0 ? 1.0 : (1.0 - (currYear - yearInfo.year) * 0.2).clamp(0.2, 0.8),
            ),
            dashArray: yearInfo.year == currYear ? null : [4, 3 + (currYear - yearInfo.year) * 5],
            isStrokeCapRound: true,
            barWidth: 2.5,
            spots: [for (int i = 0; i < 12; i++) FlSpot(i.toDouble(), yearInfo.totalExpenses[i] / 100)],
          ),
        );
      }
    }

    // Set maximum value for chart intervals
    double maxValue;
    if (categoriesToggled["Total Expenses"]!) {
      maxValue = yeartotals.isEmpty
          ? 0
          : (yeartotals.expand((y) => y.totalExpenses).reduce((a, b) => a > b ? a : b)).toDouble() / 100;
    } else {
      maxValue = categoriesToggled.values.every((val) => !val) || yeartotals.isEmpty
          ? 0.0
          : (yeartotals
                        .expand((y) => y.categoryTotals.values)
                        .where((c) => categoriesToggled[c.name]!)
                        .expand((c) => c.monthTotals)
                        .reduce((a, b) => a > b ? a : b))
                    .toDouble() /
                100;
    }

    return Padding(
      padding: isPortrait ? EdgeInsets.zero : EdgeInsets.only(bottom: 2.h, left: 1.w, top: 1.h),
      child: Stack(
        children: [
          categoriesToggled.values.every((val) => !val) || yeartotals.isEmpty
              ? Container(
                  margin: EdgeInsets.only(left: 9.5.w, bottom: 3.h),
                  decoration: BoxDecoration(
                    border: BoxBorder.fromLTRB(
                      left: BorderSide(color: Centre.graphLinesColor),
                      bottom: BorderSide(color: Centre.graphLinesColor),
                    ),
                  ),
                  child: Center(child: Text("No data", style: Centre.semiTitleText)),
                )
              : LineChart(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  LineChartData(
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideVertically: true,
                        fitInsideHorizontally: true,
                        maxContentWidth: 30.w,
                        getTooltipColor: (touchedSpot) => Centre.bgColor.withValues(alpha: 0.8),
                        getTooltipItems: (List<LineBarSpot> touchedSpots) {
                          return touchedSpots.map((spot) {
                            List<String> sortedCategories = categoriesToggled["Total Expenses"]!
                                ? ["Total Expenses"]
                                : [];
                            final sortedSublist =
                                categories.values
                                    .where(
                                      (category) =>
                                          category.name != "Total Expenses" && categoriesToggled[category.name]!,
                                    )
                                    .toList()
                                  ..sort((a, b) => a.position.compareTo(b.position));
                            sortedCategories.addAll(sortedSublist.map((e) => e.name));
                            final categoryName = sortedCategories[spot.barIndex % categories.entries.length];

                            return LineTooltipItem(
                              categoriesToggled.values.where((value) => value).length == 1 ? '' : '$categoryName: ',
                              TextStyle(color: Color(categories[categoryName]!.color), fontWeight: FontWeight.bold),
                              children: [
                                TextSpan(
                                  text: spot.y.toStringAsFixed(2),
                                  style: TextStyle(
                                    color: Color(categories[categoryName]!.color),
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              ],
                            );
                          }).toList();
                        },
                      ),
                      handleBuiltInTouches: true,
                      getTouchedSpotIndicator: (LineChartBarData barData, List<int> spotIndexes) {
                        return spotIndexes.map((spotIndex) {
                          return TouchedSpotIndicatorData(
                            FlLine(
                              color: barData.color?.withValues(alpha: 0.5) ?? Colors.grey,
                              strokeWidth: 2,
                              dashArray: [5, 5], // dashed line
                            ),
                            FlDotData(show: true),
                          );
                        }).toList();
                      },
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: getChartInterval(maxValue),
                      getDrawingHorizontalLine: (value) {
                        return FlLine(color: Centre.graphLinesColor, strokeWidth: 1);
                      },
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(sideTitles: bottomTitles),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          getTitlesWidget: (double value, TitleMeta meta) {
                            const style = TextStyle(fontWeight: FontWeight.w500, fontSize: 13);

                            return SideTitleWidget(
                              meta: meta,
                              child: AutoSizeText(
                                value.toInt().toString(),
                                style: style,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            );
                          },
                          showTitles: true,
                          interval: getChartInterval(maxValue),
                          reservedSize: 11.5.w,
                        ),
                      ),
                    ),
                    borderData: borderData,
                    lineBarsData: lineBars,
                    minX: 0,
                    maxX: 12,
                    maxY:
                        (maxValue / getChartInterval(maxValue)).ceil() * getChartInterval(maxValue) +
                        getChartInterval(maxValue),
                    minY: 0,
                  ),
                ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              style: IconButton.styleFrom(backgroundColor: Centre.dialogBgColor),
              onPressed: toggleLandscapeOnPressed,
              iconSize: 5.w,

              icon: Icon(Icons.screen_rotation_alt, color: Centre.colors[33]),
            ),
          ),
        ],
      ),
    );
  }
}
