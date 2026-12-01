import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sizer/sizer.dart';

class CustomIconButton extends StatelessWidget {
  final void Function() onTap;
  final Widget child;
  const CustomIconButton({super.key, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Centre.dialogBgColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Centre.buttonBorderColor, width: 1),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,

          child: Ink(
            child: Padding(padding: EdgeInsets.all(2.w), child: child),
          ),
        ),
      ),
    );
  }
}
