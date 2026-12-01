import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/models/budget_period_models.dart';
import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class CategoryBox extends StatefulWidget {
  final GlobalKey<CategoryBoxState> textFieldKey;
  final CategoryLimit categoryLimitInfo;

  const CategoryBox({super.key, required this.textFieldKey, required this.categoryLimitInfo});

  @override
  State<CategoryBox> createState() => CategoryBoxState();
}

class CategoryBoxState extends State<CategoryBox> {
  final TextEditingController controller = TextEditingController();
  final FocusNode focusNode = FocusNode();
  String previousCost = '';

  void updateBudgetTotal(double value) {
    double budget = context.read<LiveBudgetTotalTrackerCubit>().state;
    budget -= double.tryParse(previousCost) ?? 0;
    context.read<LiveBudgetTotalTrackerCubit>().updateTotal(value: budget + value);
    previousCost = value.toString();
  }

  @override
  void initState() {
    super.initState();
    controller.text = (widget.categoryLimitInfo.limit / 100).toStringAsFixed(2);
    previousCost = (widget.categoryLimitInfo.limit / 100).toStringAsFixed(2);
    focusNode.addListener(() {
      if (!focusNode.hasFocus) {
        updateBudgetTotal(double.tryParse(controller.text) ?? 0);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28.w,
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: Centre.cardColor,
        borderRadius: BorderRadius.circular(6),

        boxShadow: [BoxShadow(color: Centre.shadowbgColor, offset: Offset(0, 2), blurRadius: 6, spreadRadius: 0)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
            decoration: BoxDecoration(
              color: Centre.cardColor,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: Color.lerp(const Color(0xff363B56), Color(widget.categoryLimitInfo.color), 0.4)!,
              ),
            ),

            child: Text(widget.categoryLimitInfo.name),
          ),
          //TODO: use isArchived to make the box look grayed out and fix up text aesthetic
          widget.categoryLimitInfo.isArchived
              ? Text("\$ $previousCost")
              : TextFormField(
                  key: widget.textFieldKey,
                  controller: controller,
                  focusNode: focusNode,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixIcon: Text(
                      '\$ ',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 14),
                    ),
                    prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
                  ),
                  onFieldSubmitted: (value) {
                    updateBudgetTotal(double.tryParse(value) ?? 0);
                  },
                ),
        ],
      ),
    );
  }
}
