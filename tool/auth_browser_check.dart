import 'dart:async';
import 'dart:convert';
import 'dart:io';

class Cdp {
  Cdp(this.socket) {
    socket.listen((event) {
      final data = jsonDecode(event as String) as Map<String, dynamic>;
      if (data['id'] != null) pending.remove(data['id'])?.complete(data);
    });
  }
  final WebSocket socket;
  final pending = <int, Completer<Map<String, dynamic>>>{};
  int next = 0;
  Future<Map<String, dynamic>> call(String method,
      [Map<String, dynamic> params = const {}]) async {
    final id = ++next;
    final completer = Completer<Map<String, dynamic>>();
    pending[id] = completer;
    socket.add(jsonEncode({'id': id, 'method': method, 'params': params}));
    final message = await completer.future.timeout(const Duration(seconds: 20));
    if (message['error'] != null) throw StateError(message['error'].toString());
    return message['result'] as Map<String, dynamic>;
  }

  Future<dynamic> js(String expression) async {
    final result = await call('Runtime.evaluate', {
      'expression': expression,
      'returnByValue': true,
      'awaitPromise': true
    });
    if (result['exceptionDetails'] != null) {
      throw StateError(result['exceptionDetails'].toString());
    }
    return (result['result'] as Map)['value'];
  }
}

const deep =
    '''function deep(root=document){const n=[...root.querySelectorAll('*')];
for(const e of [...n])if(e.shadowRoot)n.push(...deep(e.shadowRoot));return n;}''';

Future<void> main() async {
  final root = Directory('build/web').resolveSymbolicLinksSync();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
  server.listen((request) async {
    final relative =
        request.uri.path == '/' ? 'index.html' : request.uri.path.substring(1);
    final path =
        File.fromUri(Uri.directory(root).resolve(relative)).absolute.path;
    try {
      if (!path.startsWith('$root${Platform.pathSeparator}') ||
          !await File(path).exists()) {
        request.response.statusCode = 404;
      } else {
        final mime = path.endsWith('.js')
            ? 'application/javascript'
            : path.endsWith('.html')
                ? 'text/html'
                : path.endsWith('.wasm')
                    ? 'application/wasm'
                    : path.endsWith('.json')
                        ? 'application/json'
                        : path.endsWith('.png')
                            ? 'image/png'
                            : path.endsWith('.jpg')
                                ? 'image/jpeg'
                                : 'application/octet-stream';
        request.response.headers.set('Content-Type', mime);
        await request.response.addStream(File(path).openRead());
      }
    } finally {
      await request.response.close();
    }
  });
  final profile = Directory('build/chrome-register-check').absolute.path;
  final browser = await Process.start(
    Platform.environment['CHROME_EXECUTABLE'] ??
        'C:/Program Files/Google/Chrome/Application/chrome.exe',
    [
      '--headless=new',
      '--disable-gpu',
      '--no-first-run',
      '--no-default-browser-check',
      '--remote-debugging-port=9433',
      '--user-data-dir=$profile',
      'http://127.0.0.1:8080/#/splash'
    ],
  );
  final http = HttpClient();
  Cdp? page;
  try {
    for (var i = 0; i < 100; i++) {
      try {
        final request =
            await http.getUrl(Uri.parse('http://127.0.0.1:9433/json/list'));
        final response = await request.close();
        final pages =
            jsonDecode(await utf8.decoder.bind(response).join()) as List;
        final target = pages.cast<Map>().firstWhere((p) => p['type'] == 'page');
        page = Cdp(
            await WebSocket.connect(target['webSocketDebuggerUrl'] as String));
        break;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
    if (page == null) throw StateError('Chrome not ready');
    final cdp = page;
    // Only the isolated test browser profile is affected by this cleanup.
    await cdp.call('Network.clearBrowserCookies');
    await cdp.call('Page.navigate', {'url': 'http://127.0.0.1:8080/#/splash'});
    await cdp.call('Emulation.setDeviceMetricsOverride',
        {'width': 390, 'height': 844, 'deviceScaleFactor': 1, 'mobile': false});
    Future<void> semantics() async {
      await cdp.js(
          '(()=>{$deep const p=deep().find(n=>n.tagName==="FLT-SEMANTICS-PLACEHOLDER");if(p)p.click();})()');
    }

    Future<void> waitText(String text) async {
      for (var i = 0; i < 250; i++) {
        await semantics();
        final found = await cdp.js(
            '(()=>{$deep return deep().some(n=>(n.tagName==="FLT-SEMANTICS"&&n.textContent.includes(${jsonEncode(text)}))||(n.getAttribute("aria-label")||"").includes(${jsonEncode(text)}));})()');
        if (found == true) return;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      throw StateError('Text not displayed: $text');
    }

    Future<void> click(String expression) async {
      final position = await cdp.js(
          '(()=>{$deep const e=$expression;if(!e)return null;e.scrollIntoView({block:"center"});const r=e.getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2};})()');
      if (position == null) {
        final labels = await cdp.js(
            '(()=>{$deep return deep().filter(n=>n.hasAttribute("role")).map(n=>({role:n.getAttribute("role"),label:n.getAttribute("aria-label"),text:n.textContent.slice(0,80)}));})()');
        throw StateError('Control not found: $labels');
      }
      for (final type in ['mousePressed', 'mouseReleased']) {
        await cdp.call('Input.dispatchMouseEvent', {
          'type': type,
          'x': position['x'],
          'y': position['y'],
          'button': 'left',
          'clickCount': 1
        });
      }
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }

    Future<void> button(String text, {bool prefix = false}) {
      final label = jsonEncode(text);
      final match = prefix
          ? '(n.textContent.includes($label)||(n.getAttribute("aria-label")||"").includes($label))'
          : '(n.textContent.trim()===$label||n.getAttribute("aria-label")===$label)';
      return click(
          'deep().filter(n=>["button","tab","radio","link"].includes(n.getAttribute("role"))&&$match).at(-1)');
    }

    Future<void> field(String label, String value) async {
      await click(
          'deep().filter(n=>n.tagName==="INPUT"&&n.getAttribute("aria-label")===${jsonEncode(label)}).at(-1)');
      await cdp.call('Input.dispatchKeyEvent', {
        'type': 'rawKeyDown',
        'key': 'a',
        'code': 'KeyA',
        'windowsVirtualKeyCode': 65,
        'modifiers': 2
      });
      await cdp.call('Input.dispatchKeyEvent', {
        'type': 'keyUp',
        'key': 'a',
        'code': 'KeyA',
        'windowsVirtualKeyCode': 65,
        'modifiers': 2
      });
      await cdp.call('Input.insertText', {'text': value});
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    Future<void> logout() async {
      await button('Profil', prefix: true);
      await waitText('Keluar Akun');
      await button('Keluar Akun');
      await button('Keluar');
      await waitText('Selamat Datang Kembali');
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final email = 'ui.$stamp@example.test';
    const password = 'CampingBaru2026!';
    await waitText('Daftar akun baru');
    await button('Daftar akun baru');
    await waitText('Nama lengkap');
    await field('Nama lengkap', 'Ayu Pengujian');
    await field('Email', email);
    await field('Nomor telepon', '081234567890');
    await field('Password', password);
    await field('Konfirmasi password', password);
    await button('Buat akun');
    await waitText('Akun berhasil dibuat. Silakan masuk.');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    stdout.writeln('PASS: Register creates an account through the real API');
    await field('Password', 'WrongPassword2026!');
    await button('Masuk');
    await waitText('Email atau password tidak sesuai.');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    stdout.writeln('PASS: Wrong password is rejected');
    await field('Password', password);
    await button('Masuk');
    await waitText('Beranda');
    final cookies = await cdp.call('Network.getCookies', {
      'urls': ['http://127.0.0.1:8081/api/v1/auth/session']
    });
    final session = (cookies['cookies'] as List)
        .cast<Map>()
        .where((c) => c['name'] == 'campnesia_session');
    if (session.isEmpty || session.single['httpOnly'] != true) {
      throw StateError('HttpOnly session not set');
    }
    final local = await cdp.js(
        'Object.keys(localStorage).filter(k=>k.includes("campnesia.auth")).length');
    if (local != 0) throw StateError('Token persisted in localStorage');
    stdout.writeln('PASS: New account logs in; session cookie is HttpOnly');
    if (Platform.environment['CAMPNESIA_CAPTURE_SHOP'] == 'true') {
      await Directory('build/shop-previews').create(recursive: true);
      Future<void> capture(String name) async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        final image =
            await cdp.call('Page.captureScreenshot', {'format': 'png'});
        await File('build/shop-previews/$name.png')
            .writeAsBytes(base64Decode(image['data'] as String));
      }

      await capture('home_mobile');
      await cdp.call('Emulation.setDeviceMetricsOverride', {
        'width': 1440,
        'height': 900,
        'deviceScaleFactor': 1,
        'mobile': false,
      });
      await capture('home_desktop');
      await button('Katalog', prefix: true);
      await waitText('Katalog peralatan');
      await capture('catalog_desktop');
      await button('Pesanan', prefix: true);
      await waitText('Belum ada pesanan');
      await capture('orders_desktop');
      await button('Profil', prefix: true);
      await waitText('Keluar Akun');
      await capture('profile_desktop');
      await cdp.call('Emulation.setDeviceMetricsOverride', {
        'width': 390,
        'height': 844,
        'deviceScaleFactor': 1,
        'mobile': false,
      });
      await capture('profile_mobile');
      await button('Katalog', prefix: true);
      await waitText('Katalog peralatan');
      await capture('catalog_mobile');
      await button('Beranda', prefix: true);
      stdout.writeln(
          'PASS: Desktop/mobile shop navigation and seven visual previews');
    }
    await cdp.call('Page.reload', {'ignoreCache': true});
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await waitText('Beranda');
    stdout.writeln('PASS: Browser refresh restores the server session');
    await logout();
    await cdp.call('Page.reload', {'ignoreCache': true});
    await Future<void>.delayed(const Duration(milliseconds: 500));
    var signedOut = false;
    for (var i = 0; i < 100; i++) {
      await semantics();
      final state = await cdp.js(
          '(()=>{$deep const nodes=deep();return {login:nodes.some(n=>n.tagName==="FLT-SEMANTICS"&&n.textContent.includes("Selamat Datang Kembali")),splash:nodes.some(n=>n.getAttribute("role")==="button"&&n.textContent==="Daftar akun baru")};})()');
      if (state['login'] == true) {
        signedOut = true;
        break;
      }
      if (state['splash'] == true) {
        await button('Masuk');
        await waitText('Selamat Datang Kembali');
        await Future<void>.delayed(const Duration(milliseconds: 500));
        signedOut = true;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (!signedOut) {
      throw StateError('Refresh restored protected content after logout');
    }
    stdout.writeln('PASS: Logout and refresh stay signed out');
    await field('Email', email);
    await field('Password', password);
    await button('Masuk');
    await waitText('Beranda');
    stdout.writeln('PASS: Registered account can log in again after logout');
    await logout();
    final screenshot =
        await cdp.call('Page.captureScreenshot', {'format': 'png'});
    await File('build/register-browser-check.png')
        .writeAsBytes(base64Decode(screenshot['data'] as String));
  } catch (_) {
    if (page != null) {
      final image =
          await page.call('Page.captureScreenshot', {'format': 'png'});
      await File('build/register-browser-error.png')
          .writeAsBytes(base64Decode(image['data'] as String));
      stdout
          .writeln(await page.js('document.body.outerHTML.substring(0,1200)'));
    }
    rethrow;
  } finally {
    if (page != null) await page.socket.close();
    browser.kill();
    http.close(force: true);
    await server.close(force: true);
  }
}
