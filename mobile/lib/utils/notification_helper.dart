import 'package:flutter/material.dart';
import '../core/theme.dart';

class NotificationHelper {
  /// Global ScaffoldMessenger key attached to MaterialApp in main.dart so
  /// notifications survive route transitions without pushing Flushbar routes
  /// onto the Navigator stack.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final messenger = messengerKey.currentState ?? ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppTheme.colors(context);
    final bgColor = isDark
        ? colors.elevatedCard
        : (isError ? Colors.red.shade700 : const Color(0xFF2E7D32));
    final borderColor = isDark
        ? (isError ? colors.errorBorder : colors.primary.withValues(alpha: 0.6))
        : Colors.transparent;
    final iconColor = isDark
        ? (isError ? colors.errorText : colors.primary)
        : Colors.white;
    final textColor = isDark ? colors.primaryText : Colors.white;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bgColor,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: borderColor),
          ),
          content: Row(
            children: [
              Icon(
                isError ? Icons.error_outline : Icons.check_circle_outline,
                color: iconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
