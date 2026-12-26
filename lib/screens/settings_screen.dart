import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../providers/download_provider.dart';
import '../providers/settings_provider.dart';
import 'api_manager_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final downloads = context.watch<DownloadProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          _sectionTitle(context, 'المظهر والعرض'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    settings.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: cs.secondary,
                  ),
                  title: const Text('الوضع الليلي الهادئ'),
                  subtitle: const Text('ألوان داكنة مريحة للعين أثناء الاستماع الليلي'),
                  value: settings.isDarkMode,
                  onChanged: (_) => settings.toggleDarkMode(),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.format_size_rounded, color: cs.secondary),
                          const SizedBox(width: 12),
                          const Text('حجم الخط في التطبيق',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text('${(settings.fontScale * 100).round()}%'),
                        ],
                      ),
                      Slider(
                        value: settings.fontScale,
                        min: 0.85,
                        max: 1.30,
                        divisions: 9,
                        onChanged: settings.setFontScale,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(context, 'التشغيل والتنزيل'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.skip_previous_rounded, color: cs.primary),
                  title: const Text('التشغيل التلقائي للسورة التالية'),
                  subtitle: const Text('الانتقال التلقائي عند انتهاء السورة الحالية'),
                  value: settings.autoPlayNext,
                  onChanged: settings.setAutoPlayNext,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.offline_bolt_rounded, color: AppColors.warning),
                  title: const Text('وضع بدون إنترنت فقط'),
                  subtitle: const Text('تشغيل السور المنزلة محلياً فقط لتوفير البيانات'),
                  value: settings.offlineOnly,
                  onChanged: settings.setOfflineOnly,
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.wifi_rounded, color: AppColors.info),
                  title: const Text('تفضيل الواي فاي للتنزيلات'),
                  subtitle: const Text('تنبيه عند تنزيل ملفات كبيرة باستخدام بيانات الهاتف'),
                  value: settings.wifiOnlyDownload,
                  onChanged: settings.setWifiOnlyDownload,
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(context, 'الخوادم ومفاتيح API المتعددة'),
          Card(
            child: ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cs.secondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.hub_rounded, color: cs.secondary),
              ),
              title: const Text('إدارة مفاتيح API والمزودات',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${settings.providersHealth.length} مزودات نشطة • ${settings.activeApiKeyCount} مفاتيح مضافة',
              ),
              trailing: const Icon(Icons.chevron_left_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const ApiManagerScreen()),
              ),
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle(context, 'التخزين'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cleaning_services_rounded, color: AppColors.danger),
              title: const Text('حذف جميع السور المنزلة'),
              subtitle: Text(
                '${downloads.completedItems.length} سورة • ${FormatUtils.formatBytes(downloads.totalDownloadedBytes)}',
              ),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('تأكيد الحذف'),
                    content: const Text('هل تريد حذف جميع الملفات الصوتية المنزلة على الجهاز؟'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('حذف'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await downloads.clearAllDownloads();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم مسح جميع التنزيلات')),
                    );
                  }
                }
              },
            ),
          ),

          const SizedBox(height: 22),
          Center(
            child: Column(
              children: [
                Text(
                  '${AppConstants.appName} • الإصدار ${AppConstants.appVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'نظام متعدد الخوادم مع تشغيل في الخلفية وتنزيل بدون إنترنت',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
