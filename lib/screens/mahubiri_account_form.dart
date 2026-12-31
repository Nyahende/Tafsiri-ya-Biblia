import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/mahubiri_account_service.dart';
import 'mahubiri_widgets.dart';
import 'privacy_policy_screen.dart';

enum AccountMode {
  login,
  register,
  verify,
  resend,
  forgot,
  reset,
  edit,
  change,
  delete,
}

/// The server remains authoritative. A local deadline is shared between account
/// routes so going back and returning doesn't restart or skip the countdown.
class MahubiriCodeCooldown {
  MahubiriCodeCooldown({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const duration = Duration(seconds: 60);
  final DateTime Function() _now;
  final Map<String, DateTime> _deadlines = {};

  String _key(String email, bool reset) =>
      '${reset ? 'reset' : 'verify'}:${email.trim().toLowerCase()}';

  void start(String email, {required bool reset}) {
    final now = _now();
    _deadlines.removeWhere((_, deadline) => !deadline.isAfter(now));
    _deadlines[_key(email, reset)] = now.add(duration);
  }

  int remaining(String email, {required bool reset}) {
    final deadline = _deadlines[_key(email, reset)];
    if (deadline == null) return 0;
    final ms = deadline.difference(_now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }
}

final _sharedCooldown = MahubiriCodeCooldown();

class MahubiriAccountForm extends StatefulWidget {
  const MahubiriAccountForm({
    super.key,
    required this.mode,
    this.initialEmail = '',
    this.service,
    this.cooldown,
  });

  final AccountMode mode;
  final String initialEmail;
  final MahubiriAccountService? service;
  final MahubiriCodeCooldown? cooldown;

  @override
  State<MahubiriAccountForm> createState() => _MahubiriAccountFormState();
}

class _MahubiriAccountFormState extends State<MahubiriAccountForm> {
  static const _cream = Color(0xFFFAF8F3);
  static const _ink = Color(0xFF402A23);
  static const _muted = Color(0xFF756158);
  static const _goldText = Color(0xFF8D5A0B);
  static const _line = Color(0xFFE3D7C5);

  MahubiriAccountService get _service =>
      widget.service ?? MahubiriAccountService.instance;
  MahubiriCodeCooldown get _cooldown => widget.cooldown ?? _sharedCooldown;

  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  final _code = TextEditingController();
  final _visible = <TextEditingController>{};
  Timer? _ticker;
  int _lastRemaining = 0;
  bool _busy = false;
  bool _adultConfirmed = false;
  bool _privacyAcknowledged = false;
  bool get _registrationBlocked =>
      mode == AccountMode.register &&
      !(_adultConfirmed && _privacyAcknowledged);
  String? _error;

  AccountMode get mode => widget.mode;
  bool get _needsEmail => const {
    AccountMode.login,
    AccountMode.register,
    AccountMode.resend,
    AccountMode.forgot,
    AccountMode.verify,
    AccountMode.reset,
  }.contains(mode);
  bool get _needsName =>
      mode == AccountMode.register || mode == AccountMode.edit;
  bool get _needsPassword => const {
    AccountMode.login,
    AccountMode.register,
    AccountMode.verify,
    AccountMode.change,
    AccountMode.delete,
  }.contains(mode);
  bool get _needsNewPassword =>
      mode == AccountMode.reset || mode == AccountMode.change;
  bool get _needsCode =>
      mode == AccountMode.verify || mode == AccountMode.reset;
  bool get _needsConfirmation =>
      mode == AccountMode.register || _needsNewPassword;
  bool get _requestOnly =>
      mode == AccountMode.resend || mode == AccountMode.forgot;
  bool get _resetPurpose =>
      mode == AccountMode.forgot || mode == AccountMode.reset;
  bool get _tracksCode => _needsCode || _requestOnly;
  int get _remaining => _cooldown.remaining(_email.text, reset: _resetPurpose);

  String get _title => switch (mode) {
    AccountMode.login => 'Karibu tena',
    AccountMode.register => 'Fungua akaunti',
    AccountMode.verify => 'Thibitisha barua pepe',
    AccountMode.resend => 'Tuma msimbo tena',
    AccountMode.forgot => 'Umesahau nenosiri?',
    AccountMode.reset => 'Weka nenosiri jipya',
    AccountMode.edit => 'Hariri wasifu',
    AccountMode.change => 'Badili nenosiri',
    AccountMode.delete => 'Futa akaunti',
  };

  String get _subtitle => switch (mode) {
    AccountMode.login =>
      'Ingia ili kuendelea na safari yako ya kujifunza Biblia.',
    AccountMode.register =>
      'Hifadhi mistari na mafundisho, na shiriki maoni yako.',
    AccountMode.verify => 'Ingiza msimbo wa tarakimu 5 na nenosiri lako.',
    AccountMode.resend => 'Omba msimbo mpya wa kuthibitisha barua pepe.',
    AccountMode.forgot => 'Tutakutumia msimbo wa kuweka nenosiri jipya.',
    AccountMode.reset => 'Ingiza msimbo na uchague nenosiri jipya.',
    AccountMode.edit => 'Sasisha jina linaloonekana kwenye akaunti yako.',
    AccountMode.change => 'Weka nenosiri jipya salama.',
    AccountMode.delete => 'Thibitisha nenosiri lako ili kufuta akaunti.',
  };

  String get _action => mode == AccountMode.login
      ? 'Ingia'
      : mode == AccountMode.forgot
      ? 'Tuma msimbo'
      : _title;

  @override
  void initState() {
    super.initState();
    _email.text = widget.initialEmail;
    if (mode == AccountMode.edit) {
      _name.text = _service.user?.fullName ?? '';
    }
    if (_tracksCode) {
      _lastRemaining = _remaining;
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        final remaining = _remaining;
        if (mounted && remaining != _lastRemaining) {
          setState(() => _lastRemaining = remaining);
        }
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final controller in [
      _email,
      _name,
      _password,
      _newPassword,
      _confirm,
      _code,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _replace(AccountMode next) {
    final email = _email.text.trim();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MahubiriAccountForm(
          mode: next,
          initialEmail: email,
          service: widget.service,
          cooldown: widget.cooldown,
        ),
      ),
    );
  }

  void _notify(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    return text.contains('@') && text.length <= 254
        ? null
        : 'Ingiza barua pepe sahihi.';
  }

  /// Resend only validates the email: it doesn't require a password or code.
  Future<void> _resend() async {
    if (_busy || _remaining > 0) return;
    final error = _validateEmail(_email.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_resetPurpose) {
        await _service.forgot(email);
      } else {
        await _service.resend(email);
      }
      _cooldown.start(email, reset: _resetPurpose);
      if (!mounted) return;
      setState(() {
        _lastRemaining = _remaining;
        _code.clear();
      });
      _notify('Ikiwa akaunti inastahili, msimbo mpya utatumwa.');
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Imeshindikana kutuma ombi. Jaribu tena.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        _registrationBlocked ||
        (_requestOnly && _remaining > 0) ||
        !(_form.currentState?.validate() ?? false)) {
      return;
    }
    if (mode == AccountMode.delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Futa akaunti kabisa?'),
          content: const Text(
            'Akaunti, maoni, likes na mahubiri yaliyohifadhiwa yatafutwa. Mistari ya Biblia iliyohifadhiwa kwenye simu itabaki.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ghairi'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Futa akaunti'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      switch (mode) {
        case AccountMode.login:
          await _service.login(_email.text, _password.text);
          if (!mounted) return;
          await confirmMahubiriEligibility(context, _service);
        case AccountMode.register:
          await _service.register(
            _name.text,
            _email.text,
            _password.text,
            adultConfirmed: _adultConfirmed,
            privacyAcknowledged: _privacyAcknowledged,
          );
          _cooldown.start(_email.text, reset: false);
        case AccountMode.verify:
          await _service.verify(_email.text, _code.text, _password.text);
        case AccountMode.resend:
          await _service.resend(_email.text);
          _cooldown.start(_email.text, reset: false);
        case AccountMode.forgot:
          await _service.forgot(_email.text);
          _cooldown.start(_email.text, reset: true);
        case AccountMode.reset:
          await _service.reset(_email.text, _code.text, _newPassword.text);
        case AccountMode.edit:
          await _service.updateName(_name.text);
        case AccountMode.change:
          await _service.changePassword(_password.text, _newPassword.text);
        case AccountMode.delete:
          await _service.deleteAccount(_password.text);
      }
      if (!mounted) return;
      _notify(switch (mode) {
        AccountMode.register =>
          'Ikiwa akaunti inastahili, msimbo utatumwa kwa barua pepe.',
        AccountMode.resend ||
        AccountMode.forgot => 'Ikiwa akaunti inastahili, msimbo utatumwa.',
        AccountMode.verify => 'Barua pepe imethibitishwa. Ingia sasa.',
        AccountMode.reset ||
        AccountMode.change => 'Nenosiri limebadilishwa. Ingia tena.',
        AccountMode.edit => 'Wasifu umesasishwa.',
        AccountMode.delete => 'Akaunti imefutwa.',
        AccountMode.login => 'Umeingia kwenye akaunti.',
      });
      switch (mode) {
        case AccountMode.register:
        case AccountMode.resend:
          _replace(AccountMode.verify);
        case AccountMode.forgot:
          _replace(AccountMode.reset);
        case AccountMode.verify:
        case AccountMode.reset:
        case AccountMode.change:
          _replace(AccountMode.login);
        default:
          Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Imeshindikana kukamilisha ombi. Jaribu tena.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  TextStyle _sans({
    double size = 14,
    Color color = _ink,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'MahubiriDMSans',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: 1.35,
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    required IconData icon,
    String? hint,
    bool password = false,
    bool code = false,
    TextInputType? keyboard,
    int? limit,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final visible = _visible.contains(controller);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _sans(weight: FontWeight.w700)),
          const SizedBox(height: 7),
          TextFormField(
            key: ValueKey(label),
            enabled: !_busy,
            controller: controller,
            obscureText: password && !visible,
            enableSuggestions: !password && !code,
            autocorrect: false,
            maxLength: limit,
            autofillHints: autofillHints,
            inputFormatters: inputFormatters,
            keyboardType: keyboard,
            textAlign: code ? TextAlign.center : TextAlign.start,
            style: code
                ? _sans(
                    size: 25,
                    weight: FontWeight.w700,
                  ).copyWith(letterSpacing: 8)
                : _sans(size: 16),
            onChanged: controller == _email && _tracksCode
                ? (_) => setState(() => _lastRemaining = _remaining)
                : null,
            validator:
                validator ??
                (value) =>
                    (value ?? '').trim().isEmpty ? 'Jaza taarifa hii.' : null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: _sans(size: 14, color: _muted),
              counterText: '',
              prefixIcon: code ? null : Icon(icon, color: _goldText, size: 21),
              filled: true,
              fillColor: const Color(0xFFFFFEFB),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: code ? 20 : 16,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _goldText, width: 1.6),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              suffixIcon: password
                  ? IconButton(
                      tooltip: visible ? 'Ficha nenosiri' : 'Onyesha nenosiri',
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              if (visible) {
                                _visible.remove(controller);
                              } else {
                                _visible.add(controller);
                              }
                            }),
                      icon: Icon(
                        visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: _muted,
                        size: 21,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  String? _validatePassword(String? value, {bool newPassword = false}) {
    if (value == null || value.isEmpty) return 'Ingiza nenosiri.';
    if (value.length > 128) return 'Nenosiri ni refu mno.';
    if (newPassword && value.length < 8) return 'Tumia angalau herufi 8.';
    return null;
  }

  Widget _link(String label, VoidCallback? onPressed) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: _goldText,
      textStyle: _sans(weight: FontWeight.w700),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: const Size(48, 48),
    ),
    onPressed: _busy ? null : onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );

  String get _countdownLabel {
    final seconds = _remaining;
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return 'Tuma msimbo tena baada ya $minutes:$remainder';
  }

  Widget _header() => Column(
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          color: const Color(0xFFF5EBDD),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
        ),
        child: Image.asset(
          'assets/images/bible_logo.png',
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.menu_book_rounded,
            color: mahubiriGold,
            size: 42,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text('Jifunze Biblia', style: _sans(size: 17, weight: FontWeight.w700)),
      const SizedBox(height: 20),
      Text(
        _title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'MahubiriLora',
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: _ink,
          height: 1.18,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        _subtitle,
        textAlign: TextAlign.center,
        style: _sans(size: 15, color: _muted),
      ),
      const SizedBox(height: 24),
    ],
  );

  Widget _primaryButton() => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: mode == AccountMode.delete
            ? Theme.of(context).colorScheme.error
            : mahubiriBrown,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: _sans(size: 16, weight: FontWeight.w700),
      ),
      onPressed:
          _busy || _registrationBlocked || (_requestOnly && _remaining > 0)
          ? null
          : _submit,
      child: _busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: _muted),
            )
          : Text(
              _requestOnly && _remaining > 0 ? _countdownLabel : _action,
              textAlign: TextAlign.center,
            ),
    ),
  );

  Widget _formCard() => Container(
    padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFEFB),
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C51301E),
          blurRadius: 22,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_needsName)
              _field(
                _name,
                'Jina kamili',
                icon: Icons.person_outline_rounded,
                hint: 'Ingiza jina lako',
                limit: 150,
                autofillHints: const [AutofillHints.name],
              ),
            if (_needsEmail)
              _field(
                _email,
                'Barua pepe',
                icon: Icons.email_outlined,
                hint: 'jina@example.com',
                keyboard: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: _validateEmail,
              ),
            if (_needsPassword)
              _field(
                _password,
                mode == AccountMode.change ? 'Nenosiri la sasa' : 'Nenosiri',
                icon: Icons.lock_outline_rounded,
                hint: 'Ingiza nenosiri',
                password: true,
                autofillHints: [
                  mode == AccountMode.register
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                validator: (value) => _validatePassword(
                  value,
                  newPassword: mode == AccountMode.register,
                ),
              ),
            if (mode == AccountMode.login)
              Align(
                alignment: Alignment.centerRight,
                child: _link(
                  'Umesahau nenosiri?',
                  () => _replace(AccountMode.forgot),
                ),
              ),
            if (_needsCode) ...[
              _field(
                _code,
                'Msimbo wa tarakimu 5',
                icon: Icons.pin_outlined,
                hint: '0  0  0  0  0',
                code: true,
                keyboard: TextInputType.number,
                limit: 5,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) =>
                    RegExp(r'^[0-9]{5}$').hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Ingiza tarakimu 5.',
              ),
              Text(
                'Msimbo unaisha baada ya dakika 10.',
                style: _sans(size: 12, color: _muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
            if (_needsNewPassword)
              _field(
                _newPassword,
                'Nenosiri jipya',
                icon: Icons.lock_outline_rounded,
                hint: 'Angalau herufi 8',
                password: true,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) =>
                    _validatePassword(value, newPassword: true),
              ),
            if (_needsConfirmation)
              _field(
                _confirm,
                'Rudia nenosiri',
                icon: Icons.lock_outline_rounded,
                hint: 'Rudia nenosiri',
                password: true,
                validator: (value) =>
                    value ==
                        (_needsNewPassword ? _newPassword.text : _password.text)
                    ? null
                    : 'Nenosiri halilingani.',
              ),
            if (mode == AccountMode.register)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Tumia angalau herufi 8. Epuka jina au barua pepe yako kwenye nenosiri.',
                  style: _sans(size: 12, color: _muted),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: _sans(
                      color: Theme.of(context).colorScheme.error,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

            if (mode == AccountMode.register) ...[
              CheckboxListTile(
                key: const ValueKey('registrationAdult'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _adultConfirmed,
                onChanged: _busy
                    ? null
                    : (value) =>
                          setState(() => _adultConfirmed = value == true),
                title: const Text(
                  'Ninathibitisha kuwa nina umri wa miaka 18 au zaidi.',
                ),
              ),
              CheckboxListTile(
                key: const ValueKey('registrationPrivacy'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _privacyAcknowledged,
                onChanged: _busy
                    ? null
                    : (value) =>
                          setState(() => _privacyAcknowledged = value == true),
                title: const Text(
                  'Nimesoma na kuelewa Sera ya Faragha ya Jifunze Biblia.',
                ),
              ),
              _link('Soma Sera ya Faragha', () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                );
              }),
              const SizedBox(height: 10),
            ],
            _primaryButton(),
            if (_needsCode) ...[
              const SizedBox(height: 14),
              Text(
                'Hujapokea msimbo?',
                textAlign: TextAlign.center,
                style: _sans(color: _muted),
              ),
              _link(
                _remaining > 0 ? _countdownLabel : 'Tuma msimbo tena',
                _remaining > 0 ? null : _resend,
              ),
            ],
            if (_requestOnly)
              _link(
                'Tayari una msimbo?',
                () => _replace(
                  _resetPurpose ? AccountMode.reset : AccountMode.verify,
                ),
              ),
            if (mode == AccountMode.login)
              _link(
                'Thibitisha barua pepe',
                () => _replace(AccountMode.verify),
              ),
            if (mode == AccountMode.verify)
              _link('Rudi kuingia', () => _replace(AccountMode.login)),
          ],
        ),
      ),
    ),
  );

  Widget _footer() {
    if (mode != AccountMode.login && mode != AccountMode.register) {
      return const SizedBox.shrink();
    }
    final isLogin = mode == AccountMode.login;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            isLogin ? 'Huna akaunti?' : 'Tayari una akaunti?',
            style: _sans(color: _muted),
          ),
          _link(
            isLogin ? 'Fungua akaunti mpya' : 'Ingia',
            () => _replace(isLogin ? AccountMode.register : AccountMode.login),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: _cream,
        appBar: AppBar(
          backgroundColor: _cream,
          foregroundColor: _ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            mode == AccountMode.login || mode == AccountMode.register
                ? 'Akaunti'
                : _action,
            style: _sans(size: 19, weight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth < 350 ? 12 : 24,
                12,
                constraints.maxWidth < 350 ? 12 : 24,
                28,
              ),
              children: [
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [_header(), _formCard(), _footer()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interaction screens call this helper; guests can still watch for free.
Future<bool> requireMahubiriAccount(
  BuildContext context, {
  MahubiriAccountService? accountService,
}) async {
  final service = accountService ?? MahubiriAccountService.instance;
  if (service.user == null) {
    try {
      await service.restore();
    } catch (_) {
      // The login form remains available for retry.
    }
  }
  if (!context.mounted) return false;
  if (service.user == null) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MahubiriAccountForm(mode: AccountMode.login, service: service),
      ),
    );
    return service.user?.registrationConfirmed == true;
  }
  if (!context.mounted || service.user == null) return false;
  return confirmMahubiriEligibility(context, service);
}

Future<bool> confirmMahubiriEligibility(
  BuildContext context,
  MahubiriAccountService service,
) async {
  final user = service.user;
  if (user == null) return false;
  if (user.registrationConfirmed) return true;
  bool adult = false;
  bool acknowledged = false;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Thibitisha akaunti'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Thibitisha umri na Sera ya Faragha ili kuendelea kutumia huduma za akaunti. Unaweza kufuta akaunti hata bila kuthibitisha.',
              ),
              CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: adult,
                onChanged: (value) => setState(() => adult = value == true),
                title: const Text('Nina umri wa miaka 18 au zaidi.'),
              ),
              CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: acknowledged,
                onChanged: (value) =>
                    setState(() => acknowledged = value == true),
                title: const Text('Nimesoma na kuelewa Sera ya Faragha.'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                ),
                child: const Text('Soma Sera ya Faragha'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Sio sasa'),
          ),
          FilledButton(
            onPressed: adult && acknowledged
                ? () => Navigator.pop(dialogContext, true)
                : null,
            child: const Text('Thibitisha'),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true || !context.mounted || service.user?.id != user.id) {
    return false;
  }
  try {
    await service.confirmRegistration();
    return service.user?.registrationConfirmed == true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Imeshindikana kuthibitisha. Jaribu tena.'),
        ),
      );
    }
    return false;
  }
}
