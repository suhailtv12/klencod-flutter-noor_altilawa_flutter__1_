import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../models/api_provider_config.dart';
import '../providers/settings_provider.dart';

class ApiManagerScreen extends StatefulWidget {
  const ApiManagerScreen({super.key});

  @override
  State<ApiManagerScreen> createState() => _ApiManagerScreenState();
}

class _ApiManagerScreenState extends State<ApiManagerScreen> {
  final TextEditingController _endpointCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _endpointCtrl.text = context.read<SettingsProvider>().customBaseUrl;
  }

  @override
  void dispose() {
    _endpointCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    final providers = settings.providersHealth;
    final keys = settings.apiKeys;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة مفاتيح API والمزودات'),
        actions: [
          IconButton(
            onPressed: settings.checkingHealth ? null : settings.checkProvidersHealth,
            icon: settings.checkingHealth
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.network_check_rounded),
            tooltip: 'فحص جميع الخوادم',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddKeyDialog(context, settings),
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة مفتاح API'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Explanation banner
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_rounded, color: cs.secondary, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'نظام التبديل التلقائي (Multi-API Failover)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'يعمل التطبيق تلقائياً على 3 خوادم قرآنية موثوقة ومرايا CDN متعددة دون الحاجة لمفاتيح مدفوعة، ويمكنك إضافة عدة مفاتيح API مخصصة للتدوير التلقائي وتجاوز أي خطأ أو حد استخدام (Rate Limit).',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              Text('حالة الخوادم والمزودات', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: settings.checkingHealth ? null : settings.checkProvidersHealth,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(settings.checkingHealth ? 'جاري الفحص...' : 'فحص الآن'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...providers.map((p) => _providerCard(context, p)),

          const SizedBox(height: 20),
          Text('مفاتيح API المخصصة (${keys.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),

          if (keys.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(Icons.vpn_key_outlined, size: 36, color: cs.secondary),
                    const SizedBox(height: 8),
                    const Text('لم تتم إضافة مفاتيح API مخصصة بعد'),
                    const SizedBox(height: 4),
                    Text(
                      'المزودات المجانية المدمجة تعمل بكفاءة عالية حالياً. أضف مفاتيحك إذا كنت تستخدم خادماً خاصاً أو بوابة API محدودة.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            )
          else
            ...keys.map((k) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              k.isInCooldown
                                  ? Icons.pause_circle_rounded
                                  : (k.enabled
                                      ? Icons.verified_user_rounded
                                      : Icons.block_rounded),
                              color: k.isInCooldown
                                  ? AppColors.warning
                                  : (k.enabled ? AppColors.emeraldSoft : AppColors.danger),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(k.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text(
                                    '${k.headerName}: ${FormatUtils.maskApiKey(k.value)}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: k.enabled,
                              onChanged: (v) => settings.toggleApiKey(k.id, v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'نجاح: ${k.successCount} • فشل: ${k.failureCount}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (k.isInCooldown) ...[
                              const SizedBox(width: 8),
                              const Text(
                                'في فترة تهدئة مؤقتة',
                                style: TextStyle(color: AppColors.warning, fontSize: 11),
                              ),
                            ],
                            const Spacer(),
                            if (k.isInCooldown || k.failureCount > 0)
                              TextButton(
                                onPressed: () => settings.resetApiKeyCooldown(k.id),
                                child: const Text('إعادة تفعيل'),
                              ),
                            IconButton(
                              onPressed: () => settings.deleteApiKey(k.id),
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),

          const SizedBox(height: 20),
          Text('رابط خادم API مخصص (اختياري)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _endpointCtrl,
                    decoration: const InputDecoration(
                      hintText: 'https://your-quran-api.example.com/v1',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () async {
                      await settings.setCustomBaseUrl(_endpointCtrl.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم حفظ رابط الخادم المخصص')),
                        );
                      }
                    },
                    child: const Text('حفظ الرابط المخصص'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _providerCard(BuildContext context, ApiProviderHealth p) {
    final color = switch (p.status) {
      ProviderHealthStatus.healthy => AppColors.emeraldSoft,
      ProviderHealthStatus.degraded => AppColors.warning,
      ProviderHealthStatus.down => AppColors.danger,
      ProviderHealthStatus.unknown => Theme.of(context).colorScheme.secondary,
    };

    final label = switch (p.status) {
      ProviderHealthStatus.healthy => 'متصل (${p.latencyMs ?? 0}ms)',
      ProviderHealthStatus.degraded => 'بطيء (${p.latencyMs ?? 0}ms)',
      ProviderHealthStatus.down => 'متوقف',
      ProviderHealthStatus.unknown => 'غير مفحوص',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 11, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(p.description, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              p.baseUrl,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddKeyDialog(
    BuildContext context,
    SettingsProvider settings,
  ) async {
    final labelCtrl = TextEditingController();
    final keyCtrl = TextEditingController();
    final headerCtrl = TextEditingController(text: 'Authorization');
    bool isBearer = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('إضافة مفتاح API جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم تعريفي',
                    hintText: 'مثال: المفتاح الرئيسي #1',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'قيمة المفتاح (API Key)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: headerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الترويسة (Header)',
                    hintText: 'Authorization أو x-api-key',
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isBearer,
                  onChanged: (v) => setStateDialog(() => isBearer = v ?? true),
                  title: const Text('إضافة بادئة Bearer تلقائياً'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () async {
                if (keyCtrl.text.trim().isEmpty) return;
                await settings.addApiKey(
                  label: labelCtrl.text,
                  value: keyCtrl.text,
                  headerName: headerCtrl.text,
                  isBearer: isBearer,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ المفتاح'),
            ),
          ],
        ),
      ),
    );
  }
}
