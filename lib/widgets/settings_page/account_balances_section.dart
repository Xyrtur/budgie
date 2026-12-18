// ignore_for_file: must_be_immutable

import 'dart:ui';

import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/blocs/settings_bloc.dart';
import 'package:budgie/utils/centre.dart';
import 'package:budgie/utils/custom_delayed_drag_listener.dart';
import 'package:budgie/utils/repository.dart';
import 'package:budgie/widgets/dialogs/delete_confirmation_dialogs.dart';
import 'package:budgie/widgets/icon_button.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sizer/sizer.dart';

class AccountBalancesSection extends StatelessWidget {
  AccountBalancesSection({super.key, required this.formKey});
  final GlobalKey<FormState> formKey;

  // Defined inside of EditingSavingsTextField
  late TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsBloc, SettingsState>(
      buildWhen: (previous, current) =>
          current is SettingsInitial || current is SettingsAccountBalancesUpdated || current is SettingsTogglesUpdated,
      builder: (_, settingsState) {
        return BlocBuilder<EditingSavingsTextsCubit, EditingState>(
          builder: (_, editingState) {
            return Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Manage Savings Balances", style: Centre.semiTitleText),
                  SizedBox(height: 0.5.h),
                  Divider(),
                  Text(
                    "Select account to take future expenses from",
                    style: Centre.listText.copyWith(fontSize: 15.sp, fontStyle: FontStyle.italic),
                  ),
                  SizedBox(height: 1.h),

                  ReorderableListView.builder(
                    scrollDirection: Axis.vertical,
                    itemCount: settingsState.accounts.length,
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
                        builder: (_, Widget? child) {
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
                    itemBuilder: (_, index) {
                      final account = settingsState.accounts[index];
                      return CustomDelayedDragStartListener(
                        index: index,
                        key: ValueKey(account),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 7.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.drag_handle, size: 4.w, color: Centre.offWhite),
                              SizedBox(width: 7.w),

                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    context.read<SettingsBloc>().add(ExpenseAccountToggled(accountId: account.id));
                                  },

                                  child: Ink(
                                    height: 5.w,
                                    width: 5.w,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Centre.offWhite),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: account.isExpenseAccount
                                        ? Icon(Icons.check, color: Centre.offWhite, size: 4.w)
                                        : SizedBox(),
                                  ),
                                ),
                              ),
                              SizedBox(width: 5.w),
                              editingState.name == account.name && editingState.isEditingName == true
                                  ? EditingSavingsTextField(
                                      previousText: account.name,
                                      existingAccountNames: settingsState.accounts.map((item) => item.name).toList()
                                        ..remove(account.name),
                                      controller: controller,
                                    )
                                  : Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          if (formKey.currentState!.validate()) {
                                            context.read<SettingsBloc>().add(
                                              AddEditAccount(
                                                account: AccountBalancesCompanion(
                                                  id: Value(account.id),
                                                  name: editingState.isEditingName
                                                      ? Value(controller.text)
                                                      : Value.absent(),
                                                  total: !editingState.isEditingName
                                                      ? Value((double.parse(controller.text) * 100).round())
                                                      : Value.absent(),
                                                ),
                                              ),
                                            );
                                            context.read<EditingSavingsTextsCubit>().selectText(account.name, true);
                                          }
                                        },
                                        child: Text(account.name, style: Centre.listText),
                                      ),
                                    ),
                              SizedBox(width: 2.w),
                              editingState.name == account.name && editingState.isEditingName == false
                                  ? EditingSavingsTextField(
                                      previousText: (account.total / 100).toStringAsFixed(2),
                                      controller: controller,
                                    )
                                  : Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          if (formKey.currentState!.validate()) {
                                            context.read<SettingsBloc>().add(
                                              AddEditAccount(
                                                account: AccountBalancesCompanion(
                                                  id: Value(account.id),
                                                  name: editingState.isEditingName
                                                      ? Value(controller.text)
                                                      : Value.absent(),
                                                  total: !editingState.isEditingName
                                                      ? Value((double.parse(controller.text) * 100).round())
                                                      : Value.absent(),
                                                ),
                                              ),
                                            );

                                            context.read<EditingSavingsTextsCubit>().selectText(account.name, false);
                                          }
                                        },
                                        child: Text(
                                          "\$ ${(account.total / 100).toStringAsFixed(2)}",
                                          style: Centre.listText,
                                          textAlign: TextAlign.end,
                                        ),
                                      ),
                                    ),
                              SizedBox(width: 5.w),
                              editingState.name == account.name
                                  ? CustomIconButton(
                                      onTap: () {
                                        if (formKey.currentState!.validate()) {
                                          context.read<SettingsBloc>().add(
                                            AddEditAccount(
                                              account: AccountBalancesCompanion(
                                                id: Value(account.id),
                                                name: editingState.isEditingName
                                                    ? Value(controller.text)
                                                    : Value.absent(),
                                                total: !editingState.isEditingName
                                                    ? Value((double.parse(controller.text) * 100).round())
                                                    : Value.absent(),
                                              ),
                                            ),
                                          );
                                          context.read<EditingSavingsTextsCubit>().selectText("", false);
                                        }
                                      },
                                      child: Icon(Icons.check, size: 5.w, color: Centre.primaryColor),
                                    )
                                  : CustomIconButton(
                                      onTap: () {
                                        showDialog<bool>(
                                          context: context,
                                          builder: (BuildContext _) {
                                            return BlocProvider.value(
                                              value: context.read<SettingsBloc>(),
                                              child: DeleteConfirmationDialog(
                                                type: DeletingFrom.transactions,
                                                id: account.id,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                      child: Icon(Icons.delete, size: 5.w, color: Centre.primaryColor),
                                    ),
                            ],
                          ),
                        ),
                      );
                    },
                    onReorderItem: (oldIndex, newIndex) {
                      List<AccountBalance> accounts = settingsState.accounts;
                      final movedItem = accounts.removeAt(oldIndex);
                      accounts.insert(newIndex, movedItem);
                      context.read<SettingsBloc>().add(AccountsReorder(accounts: accounts));
                    },
                  ),

                  CustomIconButton(
                    onTap: () {
                      context.read<SettingsBloc>().add(
                        AddEditAccount(
                          account: AccountBalancesCompanion(
                            name: Value(""),
                            total: Value(0),
                            isExpenseAccount: Value(false),
                            position: Value(settingsState.accounts.last.position + 1),
                          ),
                        ),
                      );
                      context.read<EditingSavingsTextsCubit>().selectText("", true);
                    },
                    child: Icon(Icons.add, size: 5.w, color: Centre.primaryColor),
                  ),
                  BlocBuilder<SettingsBloc, SettingsState>(
                    builder: (_, settingsState) {
                      return GestureDetector(
                        onTap: () {
                          context.read<SettingsBloc>().add(ShowSavingsToggled());
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 2.h),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Transform.scale(
                                scale: 0.8,
                                child: Switch(
                                  thumbIcon: Centre.thumbIcon,
                                  thumbColor: Centre.thumbColor,
                                  trackColor: Centre.trackColor,
                                  trackOutlineColor: Centre.trackOutlineColor,

                                  value: settingsState.appSetting.showSavingsToggled,
                                  onChanged: (bool value) {
                                    context.read<SettingsBloc>().add(ShowSavingsToggled());
                                  },
                                ),
                              ),
                              SizedBox(width: 1.w),
                              Text("Show total savings", style: Centre.semiTitle2Text),
                            ],
                          ),
                        ),
                      );
                    },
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

class EditingSavingsTextField extends StatefulWidget {
  final String previousText;
  final List<String>? existingAccountNames;
  TextEditingController controller;

  EditingSavingsTextField({super.key, required this.previousText, this.existingAccountNames, required this.controller});

  @override
  State<EditingSavingsTextField> createState() => _EditingSavingsTextFieldState();
}

class _EditingSavingsTextFieldState extends State<EditingSavingsTextField> {
  final focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller = TextEditingController();
    widget.controller.text = widget.previousText;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    focusNode.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextFormField(
        focusNode: focusNode,
        controller: widget.controller,
        autovalidateMode: AutovalidateMode.onUnfocus,
        style: Centre.listText,
        validator: (text) {
          if (text == null || text.isEmpty) {
            return 'Can\'t be empty';
          } else if (text.length > 100) {
            return 'Too long';
          } else if ((widget.existingAccountNames ?? []).contains(text)) {
            return 'Account name already exists';
          } else if (widget.existingAccountNames == null && double.tryParse(text) == null) {
            return 'Not a valid number';
          }
          return null;
        },
        keyboardType: widget.existingAccountNames != null ? null : TextInputType.number,
        decoration: InputDecoration(
          hintText: widget.existingAccountNames != null ? 'Eg. Savings' : "123.45",
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
          prefixIcon: widget.existingAccountNames != null
              ? null
              : Text('\$ ', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 14)),
          prefixIconConstraints: widget.existingAccountNames != null ? null : BoxConstraints(minWidth: 0, minHeight: 0),
          errorStyle: Centre.listText.copyWith(fontSize: 14.sp, color: Centre.errorColor),
          isDense: true,
          errorMaxLines: 2,
        ),
      ),
    );
  }
}
