import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  bool _saving = false;
  String? _error;
  String _phone = '';

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
    _loadCurrentUser();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && _phone.isEmpty) {
      _phone = arg;
    }
  }

  Future<void> _loadCurrentUser() async {
    try {
      final me = await ServiceLocator.authRepository.getMe();
      if (!mounted) return;
      setState(() {
        _phone = me.phone;
        if (me.name != null && _nameController.text.isEmpty) {
          _nameController.text = me.name!;
        }
      });
    } catch (_) {
      // Ignore prefill errors; user can still submit name.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Display name is required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ServiceLocator.authRepository.updateProfile(name: name);
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewInitials = initialsFrom(
      _nameController.text.trim().isEmpty ? 'AK' : _nameController.text,
    );

    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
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
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        Navigator.pushReplacementNamed(context, '/home');
                      }
                    },
                  ),
                  const PillTag(
                    label: 'PROFILE',
                    background: BidBountyTheme.surface,
                    foreground: BidBountyTheme.inkSecondary,
                    borderColor: BidBountyTheme.hairline,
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
                    Row(
                      children: [
                        GyAvatar(
                          initials: previewInitials,
                          size: GyAvatarSize.lg,
                          backgroundColor: BidBountyTheme.emerald,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'What should friends\ncall you?',
                                style: TextStyle(
                                  fontSize: 20,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800,
                                  color: BidBountyTheme.ink,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'This name appears in lobbies & squads.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: BidBountyTheme.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (_phone.isNotEmpty) ...[
                      GyTextField(
                        controller: TextEditingController(text: _phone),
                        label: 'Mobile Number',
                        enabled: false,
                      ),
                      const SizedBox(height: 14),
                    ],
                    GyTextField(
                      controller: _nameController,
                      label: 'Display Name',
                      hint: 'Aarav Kulkarni',
                      maxLength: 80,
                      showCounter: true,
                      error: _error,
                      enabled: !_saving,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 18),
                    GyButton(
                      label: 'Save & Continue',
                      size: GyButtonSize.lg,
                      expand: true,
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
