import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/licence.dart';
import '../services/updates.dart' show isAndroid;
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';

/// Shown when a Pro tool is opened without Pro. Never pops up on its own,
/// and never during a survey.
Future<void> showPremium(BuildContext context, {String? feature}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _PremiumSheet(feature: feature),
    );

class _PremiumSheet extends StatelessWidget {
  final String? feature;
  const _PremiumSheet({this.feature});

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    const items = [
      'Trimming: two holds, holds and tanks, target draft',
      'Arrival drafts',
      'Grain forms (NCB, AMSA and others)',
      'Paste the hydrostatic table from Excel',
      'Unlimited ships, PDF reports, backup',
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Lb.s3, 0, Lb.s3, Lb.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const ProTag(),
                const SizedBox(width: Lb.s1),
                Expanded(
                  child: Text(
                    feature == null
                        ? 'TrimStab Pro'
                        : '$feature is part of Pro',
                    style: tt.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Lb.s2),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check, color: lb.c.accent),
                    const SizedBox(width: Lb.s1),
                    Expanded(child: Text(i, style: tt.bodyMedium)),
                  ],
                ),
              ),
            const SizedBox(height: Lb.s2),
            Text(
              'One payment, free updates for life. Use it on 2 computers, and online.',
              style: tt.bodySmall,
            ),
            const SizedBox(height: Lb.s3),
            if (isAndroid) ...[
              const StatusChip(
                LbStatus.note(
                  'On Android, Pro will be bought inside the app through Google Play. Coming in the next update.',
                ),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: () => launchUrl(
                  Uri.parse(buyUrl),
                  mode: LaunchMode.externalApplication,
                ),
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Buy on the TrimStab website'),
              ),
              const SizedBox(height: Lb.s1),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  enterLicenceKey(context);
                },
                icon: const Icon(Icons.key_outlined),
                label: const Text('I have a licence key'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Enter the key from the purchase email or thank-you page; activates online.
Future<void> enterLicenceKey(BuildContext context) async {
  final c = TextEditingController();
  String? error;
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('Enter licence key'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: c,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                style: Theme.of(ctx).textTheme.titleMedium
                    ?.copyWith(fontFamily: Lb.fontMono),
                decoration: const InputDecoration(
                  hintText: 'LB-XXXXX-XXXXX-XXXXX-XXXXX',
                ),
              ),
              const SizedBox(height: Lb.s1),
              Text(
                'Needs internet once. After that TrimStab works offline.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              if (error != null) ...[
                const SizedBox(height: Lb.s2),
                StatusChip(LbStatus.error(error!)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setLocal(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      await licence.activate(c.text);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Pro is active on this computer. Thank you.',
                            ),
                          ),
                        );
                      }
                    } on LicenceFailure catch (e) {
                      setLocal(() => error = e.message);
                    } catch (_) {
                      setLocal(
                        () => error = 'No connection to the licence server. Try again when you have internet.',
                      );
                    } finally {
                      if (ctx.mounted) setLocal(() => busy = false);
                    }
                  },
            child: Text(busy ? 'Activating...' : 'Activate'),
          ),
        ],
      ),
    ),
  );
}
