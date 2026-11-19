import 'package:flutter/material.dart';

abstract final class CampnesiaColors {
  static const primary = Color(0xFF234F65);
  static const secondary = Color(0xFFEAF0F3);
  static const background = Color(0xFFFFFFFF);
  static const surface = Color(0xFFFFFFFF);
  static const panel = Color(0xFFF4F4F8);
  static const text = Color(0xFF252B5C);
  static const muted = Color(0xFF606780);
  static const border = Color(0xFFE4E7F0);
  static const error = Color(0xFFB42318);
  static const photoScrim = Color(0xA61C2520);
  static const softGreen = secondary;
  static const warning = Color(0xFF8F5B13);
  static const warningSurface = Color(0xFFFFF5DF);
}

abstract final class CampnesiaTypography {
  static const family = 'Raleway';
  static const heading = 'Lato';
  static const price = 'Montserrat';
  static const button =
      TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w600);
}

@immutable
class CampnesiaBrand extends ThemeExtension<CampnesiaBrand> {
  const CampnesiaBrand({this.photoScrim = CampnesiaColors.photoScrim});
  final Color photoScrim;
  @override
  CampnesiaBrand copyWith({Color? photoScrim}) =>
      CampnesiaBrand(photoScrim: photoScrim ?? this.photoScrim);
  @override
  CampnesiaBrand lerp(covariant CampnesiaBrand? other, double t) =>
      other == null
          ? this
          : CampnesiaBrand(
              photoScrim: Color.lerp(photoScrim, other.photoScrim, t)!);
}

@immutable
class CampnesiaLayout extends ThemeExtension<CampnesiaLayout> {
  const CampnesiaLayout({this.card = 20, this.control = 12, this.unit = 4});
  final double card, control, unit;
  BorderRadius get cardRadius => BorderRadius.circular(card);
  BorderRadius get controlRadius => BorderRadius.circular(control);
  double space(int steps) => unit * steps;
  EdgeInsets get pagePadding => EdgeInsets.all(space(5));

  @override
  CampnesiaLayout copyWith({double? card, double? control, double? unit}) =>
      CampnesiaLayout(
          card: card ?? this.card,
          control: control ?? this.control,
          unit: unit ?? this.unit);

  @override
  CampnesiaLayout lerp(covariant CampnesiaLayout? other, double t) =>
      other == null
          ? this
          : CampnesiaLayout(
              card: card + (other.card - card) * t,
              control: control + (other.control - control) * t,
              unit: unit + (other.unit - unit) * t);
}

enum OrderTone {
  awaitingPayment,
  reviewing,
  ready,
  rented,
  overdue,
  completed,
  rejected,
  cancelled
}

@immutable
class StatusPair {
  const StatusPair(this.background, this.foreground);
  final Color background, foreground;
}

@immutable
class OrderStatusColors extends ThemeExtension<OrderStatusColors> {
  const OrderStatusColors(
      {this.colors = const {
        OrderTone.awaitingPayment:
            StatusPair(Color(0xFFFFF5DF), Color(0xFF70420A)),
        OrderTone.reviewing: StatusPair(Color(0xFFEAF0F3), Color(0xFF234F65)),
        OrderTone.ready: StatusPair(Color(0xFFE6F1EB), Color(0xFF205C3B)),
        OrderTone.rented: StatusPair(Color(0xFFEAF0F3), Color(0xFF234F65)),
        OrderTone.overdue: StatusPair(Color(0xFFFFEDD8), Color(0xFF803C08)),
        OrderTone.completed: StatusPair(Color(0xFFE6F1EB), Color(0xFF205C3B)),
        OrderTone.rejected: StatusPair(Color(0xFFFFEDEA), Color(0xFF922B21)),
        OrderTone.cancelled: StatusPair(Color(0xFFF0F0F3), Color(0xFF505568)),
      }});
  final Map<OrderTone, StatusPair> colors;
  StatusPair operator [](OrderTone tone) => colors[tone]!;

  @override
  OrderStatusColors copyWith({Map<OrderTone, StatusPair>? colors}) =>
      OrderStatusColors(colors: colors ?? this.colors);

  @override
  OrderStatusColors lerp(covariant OrderStatusColors? other, double t) =>
      other == null
          ? this
          : OrderStatusColors(colors: {
              for (final tone in OrderTone.values)
                tone: StatusPair(
                    Color.lerp(
                        this[tone].background, other[tone].background, t)!,
                    Color.lerp(
                        this[tone].foreground, other[tone].foreground, t)!),
            });
}

extension CampnesiaThemeContext on BuildContext {
  CampnesiaLayout get layout =>
      Theme.of(this).extension<CampnesiaLayout>() ?? const CampnesiaLayout();
}
