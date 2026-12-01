import 'package:budgie/blocs/spending_overview_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class ToggleGraphviewButton extends StatelessWidget {
  const ToggleGraphviewButton({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomIconButton(
      onTap: () {
        context.read<SpendingOverviewBloc>().add(ListToGraphToggle());
      },
      child: BlocBuilder<SpendingOverviewBloc, SpendingOverviewState>(
        builder: (_, state) {
          return state is ListLoadingState || state is ListOverviewState
              ? Icon(Icons.auto_graph_sharp, color: Centre.primaryColor, size: 6.w)
              : Icon(Icons.list, color: Centre.primaryColor, size: 6.w);
        },
      ),
    );
  }
}
