import 'package:material_ui/material_ui.dart';
import 'package:sizer/sizer.dart';

class Centre {
  static Color bgColor = const Color(0xff131524);
  static Color cardColor = const Color(0xff1B1D2C);
  static Color primaryColor = const Color(0xFFB66F9A);
  static Color secondaryColor = Color(0xFF6E3E5C);
  static Color accentColor = const Color.fromARGB(255, 170, 120, 151);
  static Color splashColor = const Color(0xFF8F647F);
  static Color bgSplashColor = const Color(0xff25283D);
  static Color shadowbgColor = const Color.fromARGB(89, 0, 0, 0);
  static Color navBarColor = const Color(0xff22263D);
  static Color dialogBgColor = const Color(0xff1B1D2D);
  static Color graphLinesColor = const Color.fromARGB(255, 76, 81, 110);
  static Color scrollTrackColor = const Color(0xff0D0E1A);
  static Color offWhite = const Color(0xFFF5F3F0);
  static Color buttonBorderColor = const Color(0xFF363B56);
  static Color errorColor = const Color.fromARGB(255, 215, 65, 90);

  static const List<Color> greyPalette = [
    Color(0xFF858585),
    Color(0xFFB9B9B9),
    Color(0xFF797979),
    Color(0xFF919191),
    Color(0xFFE1E1E1),
    Color(0xFF6D6D6D),
  ];

  static const List<Color> colors = [
    Color(0xffffa69e),
    Color(0xffe77b69),
    Color(0xffe24d33),
    Color(0xffff9b85),
    Color(0xffffd4ca),
    Color(0xffe25f38),
    Color(0xfff7764f),
    Color(0xffc5afa4),
    Color(0xfffaa275),
    Color(0xfffdb791),
    Color(0xffed7d3a),
    Color(0xffefd5c3),
    Color(0xfff4a569),
    Color(0xfff6ae2d),
    Color(0xffffbc42),
    Color(0xffffd97d),
    Color(0xffffd447),
    Color(0xffc8d6af),
    Color(0xffc1fba4),
    Color(0xffacd8aa),
    Color(0xff74e974),
    Color(0xff6baa75),
    Color(0xffb3cbb9),
    Color(0xff56cd84),
    Color(0xff558b6e),
    Color(0xff85ffc7),
    Color(0xff839791),
    Color(0xffa8f7f6),
    Color(0xff7ed5e0),
    Color(0xff58a4b0),
    Color(0xff2d82b7),
    Color(0xffa3cef1),
    Color(0xffb1bedc),
    Color(0xff8ba8f8),
    Color(0xff5a85fc),
    Color(0xff8f95d3),
    Color(0xffd3c4e3),
    Color(0xffce80e8),
    Color(0xff9e72a6),
    Color(0xffff8ef9),
    Color(0xffe2aedd),
    Color(0xffce8fc3),
    Color(0xfffdcff3),
    Color(0xffffaddf),
    Color(0xff370e27),
    Color(0xffff8cc6),
    Color(0xffd3aaba),
    Color(0xffa53860),
    Color(0xffaf5271),
    Color(0xfffbbccf),
    Color(0xffdbb1bc),
    Color(0xfff37c95),
    Color(0xffff5376),
    Color(0xfff8c0c8),
  ];

  static final bigTitleText = TextStyle(
    color: offWhite,
    fontWeight: FontWeight.w400,
    fontSize: 20.sp,
    fontFamily: 'Raleway',
  );

  static final titleText = TextStyle(
    color: offWhite,
    fontWeight: FontWeight.w400,
    fontSize: 18.sp,
    fontFamily: 'Raleway',
  );

  static final semiTitleText = TextStyle(
    color: offWhite,
    fontWeight: FontWeight.w400,
    fontSize: 17.sp,
    fontFamily: 'Raleway',
  );

  static final semiTitle2Text = TextStyle(
    color: offWhite,
    fontWeight: FontWeight.w400,
    fontSize: 16.sp,
    fontFamily: 'Raleway',
  );

  static final listText = TextStyle(
    color: offWhite,
    fontWeight: FontWeight.w400,
    fontSize: 15.5.sp,
    fontFamily: 'Raleway',
  );

  static final WidgetStateProperty<Icon> thumbIcon = WidgetStateProperty<Icon>.fromMap(<WidgetStatesConstraint, Icon>{
    WidgetState.selected: Icon(Icons.check, color: const Color(0xFF8F5278)),
    WidgetState.any: Icon(Icons.close),
  });
  static final WidgetStateProperty<Color> thumbColor = WidgetStateProperty<Color>.fromMap(
    <WidgetStatesConstraint, Color>{
      WidgetState.selected: const Color.fromARGB(255, 231, 204, 218),
      WidgetState.any: const Color(0xFF777A8D),
    },
  );
  static final WidgetStateProperty<Color> trackColor = WidgetStateProperty<Color>.fromMap(
    <WidgetStatesConstraint, Color>{
      WidgetState.selected: const Color(0xFF8F5278),
      WidgetState.any: const Color(0xFF2A2C3D),
    },
  );
  static final WidgetStateProperty<Color> trackOutlineColor = WidgetStateProperty<Color>.fromMap(
    <WidgetStatesConstraint, Color>{
      WidgetState.selected: const Color(0xFFB66F9A),
      WidgetState.any: const Color(0xFF44475A),
    },
  );

  static final double listViewBarGraphWidth = 83.w;
  static final double maxBarGraphWidth = 88.w;
}
