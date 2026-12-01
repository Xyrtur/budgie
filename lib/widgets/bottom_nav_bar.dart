import 'package:budgie/blocs/cubits.dart';
import 'package:budgie/utils/centre.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sizer/sizer.dart';

Widget navBarBtn(
  PageController controller,
  PageSelected page,
  IconData iconData,
  String text,
  PageSelected currentPage,
  bool warmModeToggled,
) {
  return Material(
    shape: BeveledRectangleBorder(),
    type: MaterialType.transparency,
    child: InkWell(
      customBorder: BeveledRectangleBorder(),
      highlightColor: Centre.dialogBgColor,
      onTap: () {
        controller.jumpToPage(page.index);
      },
      child: Container(
        width: 20.w,
        padding: EdgeInsets.symmetric(vertical: 2.w, horizontal: 1.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(iconData, color: Color.lerp(Centre.offWhite, Colors.black, warmModeToggled ? 0.2 : 0), size: 5.w),
            Text(
              text,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                color: Color.lerp(Centre.offWhite, Colors.black, warmModeToggled ? 0.2 : 0),
                fontSize: 15.sp,
              ),
            ),
            currentPage == page
                ? Container(
                    margin: EdgeInsets.only(top: 0.3.h),
                    height: 0.3.h,
                    width: 16.w,
                    decoration: BoxDecoration(
                      color: Centre.accentColor,
                      borderRadius: const BorderRadius.all(Radius.circular(20)),
                    ),
                  )
                : SizedBox(),
          ],
        ),
      ),
    ),
  );
}
