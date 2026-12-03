import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/logger/log_sanitizer.dart';

void main() {
  group('IPv4 脱敏', () {
    test('公网地址替换为固定掩码', () {
      expect(
        LogSanitizer.mask('请求来自 8.8.8.8'),
        '请求来自 ***.***.***.***',
      );
    });

    test('私网地址与回环保留', () {
      for (final ip in <String>[
        '10.1.2.3',
        '172.16.5.4',
        '172.31.0.1',
        '192.168.1.10',
        '127.0.0.1',
        '169.254.3.3',
        '0.0.0.0',
      ]) {
        expect(LogSanitizer.mask('地址 $ip'), '地址 $ip', reason: ip);
      }
    });

    test('一行里多个地址分别处理', () {
      expect(
        LogSanitizer.mask('从 1.2.3.4 连到 10.0.0.5 再连 5.6.7.8'),
        '从 ***.***.***.*** 连到 10.0.0.5 再连 ***.***.***.***',
      );
    });
  });

  group('IPv6 脱敏', () {
    test('公网单播替换为固定掩码', () {
      expect(
        LogSanitizer.mask('远端 2001:db8:85a3:0:0:8a2e:370:7334 应答'),
        '远端 ****:****:****:****:****:****:****:**** 应答',
      );
      expect(
        LogSanitizer.mask('远端 2001:db8::1 应答'),
        '远端 ****:****:****:****:****:****:****:**** 应答',
      );
    });

    test('方括号形式同样脱敏', () {
      expect(
        LogSanitizer.mask('连接 ws://[2001:db8::10]:8080/ws'),
        '连接 ws://[****:****:****:****:****:****:****:****]:8080/ws',
      );
    });

    test('回环、链路本地、唯一本地与组播保留', () {
      for (final ip in <String>[
        '::1',
        'fe80::1',
        'febf::abcd',
        'fc00::1',
        'fd12:3456:789a::1',
        'ff02::1',
      ]) {
        expect(LogSanitizer.mask('地址 $ip'), '地址 $ip', reason: ip);
      }
    });

    test('带 zone 标识的链路本地地址保留', () {
      expect(LogSanitizer.mask('地址 fe80::1%en0'), '地址 fe80::1%en0');
    });

    test('IPv4 映射地址按内嵌地址判定', () {
      expect(
        LogSanitizer.mask('地址 ::ffff:192.168.1.9'),
        '地址 ::ffff:192.168.1.9',
      );
      expect(
        LogSanitizer.mask('地址 ::ffff:8.8.4.4'),
        '地址 ****:****:****:****:****:****:****:****',
      );
    });
  });

  group('非地址文本不受影响', () {
    test('时间、版本号与普通文本保持原样', () {
      const samples = <String>[
        '2026-12-03 14:52:01.123 启动完成',
        '版本 0.6.2+1 构建成功',
        'GET /api/v2/hosts/ssh/search 200',
        '耗时 12ms',
      ];
      for (final sample in samples) {
        expect(LogSanitizer.mask(sample), sample, reason: sample);
      }
    });

    test('单个冒号片段不被当作 IPv6', () {
      expect(LogSanitizer.mask('ratio 3:4'), 'ratio 3:4');
      expect(LogSanitizer.mask('键: 值'), '键: 值');
    });
  });

  group('URL 凭据与查询参数遮蔽', () {
    test('账号密码被遮蔽，主机与路径保留', () {
      expect(
        LogSanitizer.maskUrl('https://admin:s3cret@panel.example.com:8443/api'),
        'https://***:***@panel.example.com:8443/api',
      );
    });

    test('查询参数值被遮蔽，参数名保留', () {
      expect(
        LogSanitizer.maskUrl('http://10.0.0.5:8080/files/download?path=/a&token=abc'),
        'http://10.0.0.5:8080/files/download?path=***&token=***',
      );
    });

    test('凭据与查询同时存在', () {
      expect(
        LogSanitizer.maskUrl('https://u:p@host/x?k=v#frag'),
        'https://***:***@host/x?k=***#frag',
      );
    });

    test('没有凭据也没有查询参数时保持原样', () {
      for (final url in <String>[
        'https://api.github.com/repos/o/r/releases',
        'http://192.168.1.2:10086/api/v2/hosts',
      ]) {
        expect(LogSanitizer.maskUrl(url), url, reason: url);
      }
    });

    test('日志行内的 URL 一并遮蔽', () {
      expect(
        LogSanitizer.mask('wgetDownload: url=https://u:p@h/file.tgz, name=x'),
        'wgetDownload: url=https://***:***@h/file.tgz, name=x',
      );
    });
  });
}
