import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/vpn_status.dart';

class VpnService {
  final String _tunnelName = 'flutter_vpn';
  final String _wgExePath = r'C:\Program Files\WireGuard\wireguard.exe';

  Future<void> connect(String configContent) async {
    // 1. التحقق من وجود WireGuard
    if (!File(_wgExePath).existsSync()) {
      throw Exception(
        'برنامج WireGuard غير مثبت!\n\nحمّله من: wireguard.com/install',
      );
    }

    // 2. التحقق من Config
    if (!configContent.contains("[Interface]") || !configContent.contains("PrivateKey")) {
      throw Exception("لا يوجد إعدادات!\n\nاذهب إلى Auto Setup أولاً.");
    }

    try {
      // 3. إيقاف أي VPN آخر يتعارض
      await _stopConflictingVPNs();

      // 4. حفظ ملف Config
      final tempDir = await getTemporaryDirectory();
      final confFile = File('${tempDir.path}\\$_tunnelName.conf');
      
      // إضافة إعدادات محسّنة
      String optimizedConfig = _optimizeConfig(configContent);
      await confFile.writeAsString(optimizedConfig);

      // 5. تشغيل WireGuard
      await _startWireGuard(confFile.path);

      // 6. انتظار الاتصال وضبط DNS
      await Future.delayed(const Duration(seconds: 2));
      await _fixDNS();

    } catch (e) {
      // محاولة التنظيف عند الفشل
      await disconnect();
      rethrow;
    }
  }

  String _optimizeConfig(String config) {
    String result = config;
    
    // إضافة DNS إذا غير موجود
    if (!result.contains('DNS =')) {
      result = result.replaceFirst(
        '[Interface]',
        '[Interface]\nDNS = 1.1.1.1, 8.8.8.8',
      );
    }
    
    // إضافة MTU إذا غير موجود
    if (!result.contains('MTU =')) {
      result = result.replaceFirst(
        '[Interface]',
        '[Interface]\nMTU = 1420',
      );
    }
    
    return result;
  }

  Future<void> _stopConflictingVPNs() async {
    // إيقاف خدمات VPN المتعارضة
    final conflictingServices = [
      'WireGuardTunnel\$flutter_vpn',
      'WireGuardTunnel\$wg0',
    ];

    for (final service in conflictingServices) {
      await Process.run('sc', ['stop', service], runInShell: true);
      await Process.run('sc', ['delete', service], runInShell: true);
    }
    
    await Future.delayed(const Duration(milliseconds: 500));
  }

  Future<void> _startWireGuard(String confPath) async {
    // تشغيل WireGuard كـ Admin بطريقة بسيطة
    final escapedPath = confPath.replaceAll('\\', '\\\\');
    
    final result = await Process.run(
      'powershell',
      [
        '-Command',
        'Start-Process',
        '-FilePath', _wgExePath,
        '-ArgumentList', '"/installtunnelservice", "$escapedPath"',
        '-Verb', 'RunAs',
        '-Wait',
      ],
      runInShell: true,
    );

    // انتظر قليلاً للتأكد من بدء الخدمة
    await Future.delayed(const Duration(seconds: 2));
    
    // تحقق من أن الخدمة تعمل
    final checkResult = await Process.run(
      'sc',
      ['query', 'WireGuardTunnel\$flutter_vpn'],
      runInShell: true,
    );
    
    if (!checkResult.stdout.toString().contains('RUNNING')) {
      throw Exception("فشل تشغيل WireGuard!\n\nتأكد من:\n1. إغلاق ProtonVPN\n2. الموافقة على صلاحيات Admin");
    }
  }

  Future<void> _fixDNS() async {
    // مسح DNS القديم
    await Process.run('ipconfig', ['/flushdns'], runInShell: true);
    
    // ضبط DNS على واجهة WireGuard
    final psScript = '''
\$wgAdapter = Get-NetAdapter | Where-Object { \$_.InterfaceDescription -like "*WireGuard*" }
if (\$wgAdapter) {
  Set-DnsClientServerAddress -InterfaceIndex \$wgAdapter.ifIndex -ServerAddresses "1.1.1.1","8.8.8.8"
}
Clear-DnsClientCache
''';

    await Process.run('powershell', ['-Command', psScript], runInShell: true);
    await Process.run('ipconfig', ['/flushdns'], runInShell: true);
  }

  Future<void> disconnect() async {
    try {
      // إيقاف خدمة WireGuard
      final psCommand = '''
Start-Process -FilePath "$_wgExePath" -ArgumentList "/uninstalltunnelservice","$_tunnelName" -Verb RunAs -Wait -WindowStyle Hidden
''';

      await Process.run('powershell', ['-Command', psCommand], runInShell: true);
      
      // إعادة DNS للوضع التلقائي
      await _resetDNS();

    } catch (e) {
      // تجاهل الأخطاء
    }
  }

  Future<void> _resetDNS() async {
    final psScript = '''
\$adapters = Get-NetAdapter | Where-Object { \$_.Status -eq "Up" }
foreach (\$adapter in \$adapters) {
  Set-DnsClientServerAddress -InterfaceIndex \$adapter.ifIndex -ResetServerAddresses
}
Clear-DnsClientCache
''';

    await Process.run('powershell', ['-Command', psScript], runInShell: true);
    await Process.run('ipconfig', ['/flushdns'], runInShell: true);
  }

  Future<bool> isConnected() async {
    final result = await Process.run(
      'sc',
      ['query', 'WireGuardTunnel\$flutter_vpn'],
      runInShell: true,
    );
    return result.stdout.toString().contains('RUNNING');
  }
}
