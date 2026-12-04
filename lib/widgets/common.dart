import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme.dart';
import 'motion.dart';
import '../icons.dart';

/// Белая карточка без рамки и тени. Нажимаемая чуть поддаётся под пальцем.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.color = C.card,
  });

  final Color color;

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: widget.color,
      borderRadius: BorderRadius.circular(radiusL),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: widget.onTap == null
            ? null
            : (down) => setState(() => _pressed = down),
        child: Padding(
          padding: widget.padding ?? const EdgeInsets.all(16),
          child: widget.child,
        ),
      ),
    );
    if (widget.onTap == null) return card;
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: motionOf(context, const Duration(milliseconds: 120)),
      curve: motionCurve,
      child: card,
    );
  }
}

/// Крупный заголовок экрана и, если нужно, кнопка справа.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.action, this.onLongPress});

  final String title;
  final Widget? action;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onLongPress: onLongPress,
              child: Text(title, style: titleStyle),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Прокручиваемое содержимое вкладки. Названия сверху нет: где ты, видно
/// по нижней панели.
class ScreenBody extends StatelessWidget {
  const ScreenBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: children,
      ),
    );
  }
}

/// Крупная сумма, которая уменьшается, а не вылезает за край.
class BigAmount extends StatelessWidget {
  const BigAmount(
    this.text, {
    super.key,
    this.fontSize = 44,
    this.color = C.ink,
    this.rolling,
  });

  final String text;
  final double fontSize;
  final Color color;

  /// Само число: если задано, цифры при изменении крутятся.
  final int? rolling;

  Widget _plain(TextStyle style) {
    if (!text.endsWith('₸')) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        text: text.substring(0, text.length - 1),
        children: [TextSpan(text: '₸', style: currencyStyle(style))],
      ),
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = bigMoney.copyWith(fontSize: fontSize, color: color);
    return RepaintBoundary(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: rolling == null
            ? _plain(style)
            : RollingNumber(text, value: rolling!, style: style),
      ),
    );
  }
}

/// Поле только для целых чисел: буквы и минус ввести нельзя.
class NumberField extends StatelessWidget {
  const NumberField(
    this.controller,
    this.label, {
    super.key,
    this.maxLength = 8,
    this.suffix,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final int maxLength;
  final Widget? suffix;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxLength),
      ],
      autofocus: autofocus,
      decoration: InputDecoration(labelText: label, suffixIcon: suffix),
    );
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.text, {super.key});

  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text!, style: const TextStyle(color: C.red)),
    );
  }
}

/// Нижняя шторка с заголовком. Поднимается вместе с клавиатурой.
Future<T?> showAppSheet<T>(BuildContext context, String title, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: headStyle)),
                  IconButton(
                    tooltip: S.cancel,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(AppIcons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Вопрос перед тем, что нельзя вернуть. true — согласились.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  String no = S.cancel,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(no),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: C.red),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}

void toast(
  BuildContext context,
  String text, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final hasAction = actionLabel != null && onAction != null;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        // С кнопкой висит дольше, чтобы успеть нажать, но всё равно уходит.
        duration: Duration(seconds: hasAction ? 6 : 2),
        persist: false,
        action: hasAction
            ? SnackBarAction(
                label: actionLabel,
                textColor: Colors.white,
                onPressed: onAction,
              )
            : null,
      ),
    );
}
