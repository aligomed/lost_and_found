import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../core/i18n.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

/// Normalises local Libyan numbers (09XXXXXXXX) to E.164 (+2189XXXXXXXX).
String normalizePhone(String input) {
  var p = input.replaceAll(RegExp(r'[\s\-()]'), '');
  if (p.startsWith('00')) p = '+${p.substring(2)}';
  if (p.startsWith('+')) return p;
  if (p.startsWith('0')) p = p.substring(1);
  return '${AppConfig.defaultCountryCode}$p';
}

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});
  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  bool _busy = false;

  Future<void> _send() async {
    final phone = normalizePhone(_phone.text);
    if (!RegExp(r'^\+\d{9,15}$').hasMatch(phone)) {
      showError(context, context.tr('Enter a valid phone number, e.g. 091 234 5678'));
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOtp(phone: phone);
      setState(() => _sentTo = phone);
    } on AuthException catch (e) {
      if (mounted) showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(phone: _sentTo!, token: _code.text.trim(), type: OtpType.sms);
      // AuthGate reacts to the new session.
    } on AuthException catch (e) {
      if (mounted) showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(alignment: AlignmentDirectional.centerEnd, child: LanguageButton()),
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(24)),
                    child: Icon(Icons.travel_explore, size: 46, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
                const SizedBox(height: 20),
                Text(context.tr('Lost & Found Libya'), textAlign: TextAlign.center, style: t.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  context.tr('Report what you lost or found, and let smart matching reunite items with their owners.'),
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 36),
                if (_sentTo == null) ...[
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(labelText: context.tr('Phone number'), hintText: '091 234 5678', prefixText: '+218 '),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _busy ? null : _send, child: Text(context.tr(_busy ? 'Sending…' : 'Send verification code'))),
                ] else ...[
                  Text(context.tr('Enter the 6-digit code sent to {phone}', {'phone': '\u2066$_sentTo\u2069'}), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: t.headlineSmall?.copyWith(letterSpacing: 8),
                    decoration: const InputDecoration(counterText: ''),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _busy ? null : _verify, child: Text(context.tr(_busy ? 'Verifying…' : 'Verify'))),
                  TextButton(onPressed: _busy ? null : () => setState(() => _sentTo = null), child: Text(context.tr('Change number'))),
                ],
                const SizedBox(height: 24),
                Text(
                  context.tr('Your phone number is used only to verify your account. It is never shown to other users.'),
                  textAlign: TextAlign.center,
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const libyanCities = [
  'Tripoli', 'Benghazi', 'Misrata', 'Zawiya', 'Bayda', 'Gharyan', 'Tobruk', 'Ajdabiya', 'Zliten',
  'Sabha', 'Sirte', 'Khoms', 'Derna', 'Sabratha', 'Zuwara', 'Marj', 'Bani Walid', 'Tarhuna', 'Ghat', 'Kufra',
];

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();
  String? _city;
  bool _busy = false;

  Future<void> _save() async {
    if (_name.text.trim().length < 2) {
      showError(context, context.tr('Please enter your name'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).updateMe(displayName: _name.text.trim(), city: _city);
      ref.invalidate(meProvider);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Complete your profile'))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Text(context.tr('This name is shown to people you talk to about an item. Your phone number stays private.')),
        const SizedBox(height: 16),
        TextField(controller: _name, decoration: InputDecoration(labelText: context.tr('Display name'))),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: _city,
          decoration: InputDecoration(labelText: context.tr('City')),
          items: libyanCities.map((c) => DropdownMenuItem(value: c, child: Text(context.city(c)))).toList(),
          onChanged: (v) => setState(() => _city = v),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _busy ? null : _save, child: Text(context.tr('Continue'))),
      ]),
    );
  }
}
