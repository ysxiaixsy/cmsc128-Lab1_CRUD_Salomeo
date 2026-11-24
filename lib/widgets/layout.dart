import 'package:flutter/widgets.dart';

/// The widest a column of text and cards gets.
///
/// The app was designed for a phone. Opened in a browser on a laptop, the
/// forms and the task list used to stretch across the whole screen, with
/// lines too long to read comfortably. Beyond this width the content stays
/// centred instead.
const double kMaxContentWidth = 640;

/// Padding that keeps a scrolling page's content in a centred column at most
/// [kMaxContentWidth] wide, and uses [side] as the normal margin on a phone.
///
/// Padding rather than a wrapper widget, so the scrollbar and pull-to-refresh
/// still work across the full width of the screen.
EdgeInsets readablePadding(
  BuildContext context, {
  double side = 20,
  double top = 20,
  double bottom = 20,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final extra = (width - kMaxContentWidth - 2 * side) / 2;
  final horizontal = extra > 0 ? side + extra : side;
  return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
}
