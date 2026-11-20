import 'package:appcotasiptv/core/network/media_url_rewrite.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    MediaUrlRewrite.enabled = true;
  });

  tearDown(() {
    MediaUrlRewrite.enabled = false;
  });

  test('reescribe el host público conocido de XUI a la LAN', () {
    expect(
      MediaUrlRewrite.rewrite(
        'http://192.141.98.91/images/channel.png',
      ),
      'http://10.10.0.100/images/channel.png',
    );
  });

  test('reescribe cualquier IP pública a la LAN', () {
    expect(
      MediaUrlRewrite.rewrite('http://203.0.113.40/poster.jpg'),
      'http://10.10.0.100/poster.jpg',
    );
  });

  test('no toca IPs privadas ni el host preferido', () {
    expect(
      MediaUrlRewrite.rewrite('http://10.10.0.100/icon.png'),
      'http://10.10.0.100/icon.png',
    );
    expect(
      MediaUrlRewrite.rewrite('http://192.168.1.50/icon.png'),
      'http://192.168.1.50/icon.png',
    );
  });

  test('no reescribe hostnames de CDN externos', () {
    expect(
      MediaUrlRewrite.rewrite('https://image.tmdb.org/t/p/w500/x.jpg'),
      'https://image.tmdb.org/t/p/w500/x.jpg',
    );
  });

  test('desactivado no reescribe (producción / Internet)', () {
    MediaUrlRewrite.enabled = false;
    expect(
      MediaUrlRewrite.rewrite('http://192.141.98.91/images/channel.png'),
      'http://192.141.98.91/images/channel.png',
    );
  });

  test('nunca altera URLs firmadas /media/asset', () {
    MediaUrlRewrite.enabled = true;
    const signed =
        'https://api.cotasperu.com/api/v1/media/asset?u=http%3A%2F%2F10.10.0.100%2Fa.jpg&exp=1&sig=abc';
    expect(MediaUrlRewrite.rewrite(signed), signed);
  });
}
