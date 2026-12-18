import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sizer/sizer.dart';

class DialogInfoTextField extends StatefulWidget {
  // It's either name or amount
  final bool isName;
  final bool autofocus;
  final TextEditingController controller;
  const DialogInfoTextField({super.key, required this.isName, required this.controller, this.autofocus = false});
  @override
  State<DialogInfoTextField> createState() => DialogInfoTextFieldState();
}

class DialogInfoTextFieldState extends State<DialogInfoTextField> {
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (text) {
        if (text == null || text.isEmpty) {
          return 'Can\'t be empty';
        } else if (text.length > 100) {
          return 'Too long';
        } else if (!widget.isName &&
            (double.tryParse(text) == null || !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(text))) {
          return 'Enter a number with max two decimal places';
        }
        return null;
      },
      style: widget.isName ? Centre.titleText : Centre.semiTitleText,
      keyboardType: widget.isName ? null : TextInputType.number,

      decoration: InputDecoration(
        prefixIcon: widget.isName
            ? null
            : Text('\$ ', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 14)),
        prefixIconConstraints: widget.isName ? null : BoxConstraints(minWidth: 0, minHeight: 0),
        errorStyle: Centre.listText.copyWith(fontSize: 14.sp, color: Centre.errorColor),

        hintText: widget.isName ? "Expense name" : "123.45",
        hintStyle: widget.isName
            ? Centre.titleText.copyWith(color: const Color.fromARGB(255, 181, 181, 181))
            : Centre.semiTitleText.copyWith(color: Colors.grey),
        isDense: true,
      ),
    );
  }
}
