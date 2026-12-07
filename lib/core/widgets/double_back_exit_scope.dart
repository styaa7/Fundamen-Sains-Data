import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_snackbar.dart';

/// Mencegah pengguna keluar aplikasi secara tidak sengaja saat menekan tombol
/// kembali (Back) di halaman root. Pengguna harus menekan kembali dua kali
/// dalam jendela [exitWindow] agar aplikasi menutup via `SystemNavigator.pop()`.
///
/// Jika halaman saat ini masih bisa di-pop (`ModalRoute.canPop == true`),
/// navigasi kembali berjalan normal tanpa memicu konfirmasi keluar.
class DoubleBackExitScope extends StatefulWidget {
  final Widget child;
  final Duration exitWindow;
  final String exitMessage;

  const DoubleBackExitScope({
    super.key,
    required this.child,
    this.exitWindow = const Duration(seconds: 2),
    this.exitMessage = 'Tekan kembali sekali lagi untuk keluar aplikasi',
  });

  @override
  State<DoubleBackExitScope> createState() => _DoubleBackExitScopeState();
}

class _DoubleBackExitScopeState extends State<DoubleBackExitScope> {
  bool _exitArmed = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleBackAttempt() {
    if (_exitArmed) {
      _resetTimer?.cancel();
      _exitArmed = false;
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      SystemNavigator.pop();
      return;
    }

    _exitArmed = true;
    _resetTimer?.cancel();
    _resetTimer = Timer(widget.exitWindow, () {
      if (mounted) {
        _exitArmed = false;
      }
    });

    AppSnackBar.info(
      context,
      widget.exitMessage,
      icon: Icons.exit_to_app_rounded,
      duration: widget.exitWindow,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canRoutePop = ModalRoute.of(context)?.canPop ?? false;
    return PopScope(
      canPop: canRoutePop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBackAttempt();
      },
      child: widget.child,
    );
  }
}
