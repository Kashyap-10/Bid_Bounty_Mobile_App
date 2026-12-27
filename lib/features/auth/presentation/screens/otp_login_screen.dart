import 'dart:async';
import 'dart:io';
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../rooms/presentation/bloc/rooms_cubit.dart';
import '../../../tournaments/presentation/bloc/tournaments_cubit.dart';
import '../bloc/auth_cubit.dart';

class OtpLoginScreen extends StatefulWidget {
  const OtpLoginScreen({super.key});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  String? _sentPhone;
  bool _loading = false;
  String? _error;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendCooldown(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() => _error = 'Please enter a valid mobile number.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<AuthCubit>().requestOtp(phone);
      if (!mounted) return;
      setState(() => _sentPhone = phone);
      _startResendCooldown(result.resendAfterSeconds);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_sentPhone == null) return;
    final code = _otpController.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP code.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final authCubit = context.read<AuthCubit>();
      final roomsCubit = context.read<RoomsCubit>();
      final tournamentsCubit = context.read<TournamentsCubit>();
      final tokenRes = await authCubit.verifyOtp(
        phone: _sentPhone!,
        code: code,
      );
      if (!mounted) return;
      await Future.wait([
        roomsCubit.fetchAndCache(),
        tournamentsCubit.refresh(),
      ]);
      if (!mounted) return;
      if (tokenRes.user.isProfileComplete) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      } else {
        Navigator.pushReplacementNamed(
          context,
          '/profile',
          arguments: _sentPhone,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final isOtpStep = _sentPhone != null;

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        bottom: !Platform.isIOS,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GyIconButton(
                    icon: FlowbiteOutlineIcons.arrow_left,
                    shape: GyIconButtonShape.circle,
                    variant: GyIconButtonVariant.outlined,
                    size: GyIconButtonSize.sm,
                    onPressed: () {
                      if (isOtpStep) {
                        setState(() {
                          _sentPhone = null;
                          _otpController.clear();
                          _error = null;
                        });
                      } else if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacementNamed(context, '/onboarding');
                      }
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: t.surfaceMuted,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: t.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepPill(label: 'Phone', active: !isOtpStep),
                        _StepPill(label: 'OTP', active: isOtpStep),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              GyCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isOtpStep ? 'Verify your number' : 'Sign in to play',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isOtpStep
                          ? 'Enter the 6-digit code sent to $_sentPhone.'
                          : 'Enter your mobile number to receive a 6-digit verification code.',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: t.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (!isOtpStep) ...[
                      GyTextField(
                        controller: _phoneController,
                        label: 'Phone Number',
                        hint: '+91 9876543210',
                        helper: 'Supports 10-digit or +91 format.',
                        error: _error,
                        keyboardType: TextInputType.phone,
                        enabled: !_loading,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _sendOtp(),
                      ),
                      const SizedBox(height: 18),
                      GyButton(
                        label: 'Send OTP',
                        size: GyButtonSize.lg,
                        expand: true,
                        loading: _loading,
                        onPressed: _sendOtp,
                      ),
                    ] else ...[
                      GyTextField(
                        controller: _otpController,
                        label: '6-Digit OTP',
                        hint: '• • • • • •',
                        error: _error,
                        maxLength: 6,
                        showCounter: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        enabled: !_loading,
                        autofocus: true,
                        onSubmitted: (_) => _verifyOtp(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: _loading
                                ? null
                                : () => setState(() {
                                      _sentPhone = null;
                                      _otpController.clear();
                                      _error = null;
                                    }),
                            child: Text(
                              'Change number',
                              style: TextStyle(color: t.textSecondary),
                            ),
                          ),
                          TextButton(
                            onPressed: (_resendSeconds > 0 || _loading)
                                ? null
                                : _sendOtp,
                            child: Text(
                              _resendSeconds > 0
                                  ? 'Resend in ${_resendSeconds}s'
                                  : 'Resend OTP',
                              style: TextStyle(
                                color: _resendSeconds > 0
                                    ? t.textSecondary
                                    : t.primaryPressed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GyButton(
                        label: 'Verify & Continue',
                        size: GyButtonSize.lg,
                        expand: true,
                        loading: _loading,
                        onPressed: _verifyOtp,
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              Text(
                isOtpStep
                    ? 'Did not receive it? Check spam or resend after cooldown.'
                    : 'Secure phone OTP login • No passwords needed',
                style: TextStyle(
                  fontSize: 12,
                  color: t.textSecondary,
                ),
              ),

              const SizedBox(height: 20,)
            ],
          ),
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: active ? t.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? t.textPrimary : t.textSecondary,
        ),
      ),
    );
  }
}
