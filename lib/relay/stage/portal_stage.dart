import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../core/agent_client.dart';
import '../core/net_probe.dart';
import '../core/pulse_service.dart';
import '../core/vault_store.dart';
import 'offline_stage.dart';

// ---------------------------------------------------------------------------
// PORTAL STAGE — full-screen WebView shell (the web experience).
//
// Hardening baked in:
//   * immersive-sticky, both orientations, back stays inside web history;
//   * landscape WebView is inset past side camera cut-outs (notch safe zone);
//   * connectivity drop is debounced 700ms then routes to OfflineStage;
//   * onWebResourceError instantly covers the native error page with a spinner
//     and short-circuits known DNS/disconnect codes to OfflineStage;
//   * too-many-redirects loops retry up to 3x from the last good URL;
//   * JS strips site safe-area insets and lifts focused inputs above the IME
//     (auto scroll, single 350ms tick, guarded while the keyboard is open).
// ---------------------------------------------------------------------------

class PortalStage extends StatefulWidget {
  const PortalStage({
    super.key,
    required this.url,
    required this.store,
    required this.pulse,
    required this.probe,
  });

  final String url;
  final VaultStore store;
  final PulseService pulse;
  final NetProbe probe;

  @override
  State<PortalStage> createState() => _PortalStageState();
}

class _PortalStageState extends State<PortalStage>
    with WidgetsBindingObserver {
  late final WebViewController _web;
  bool _busy = true;
  bool _leftForOffline = false;

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  Timer? _dropDebounce;

  String? _lastMainUrl;
  int _redirectRetries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _enterImmersive();

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(agentClient.userAgent)
      ..setBackgroundColor(Colors.black)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _busy = true);
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _busy = false);
          _redirectRetries = 0;
          _stripSafeAreas();
          _liftInputsAboveKeyboard();
        },
        onWebResourceError: _onError,
        onHttpError: (_) {},
        onNavigationRequest: _onNavigate,
      ));

    _attachAndroid();
    _web.loadRequest(Uri.parse(widget.url));

    widget.pulse.onPortalUrl = (url) {
      if (mounted) _web.loadRequest(Uri.parse(url));
    };

    _connSub = widget.probe.changes.listen((results) {
      if (NetProbe.isAllDown(results)) {
        _dropDebounce?.cancel();
        _dropDebounce = Timer(
          const Duration(milliseconds: 700),
          _goOfflineDirect,
        );
      } else {
        _dropDebounce?.cancel();
      }
    });
  }

  void _enterImmersive() =>
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _enterImmersive();
  }

  void _onError(WebResourceError err) {
    if (err.isForMainFrame != true) return;
    final blurb = err.description.toLowerCase();

    final tooManyRedirects = blurb.contains('too_many_redirects') ||
        blurb.contains('too many redirects') ||
        err.errorCode == -1007 ||
        err.errorCode == -9;
    if (tooManyRedirects && _lastMainUrl != null && _redirectRetries < 3) {
      _redirectRetries++;
      _web.loadRequest(Uri.parse(_lastMainUrl!));
      return;
    }

    // Cover the WebView's native error page immediately.
    if (mounted) setState(() => _busy = true);

    final dnsOrDrop = blurb.contains('name_not_resolved') ||
        blurb.contains('internet_disconnected') ||
        blurb.contains('network_changed') ||
        err.errorCode == -105 ||
        err.errorCode == -106 ||
        err.errorCode == -21;

    if (dnsOrDrop) {
      _goOfflineDirect();
    } else {
      _goOfflineIfDown();
    }
  }

  NavigationDecision _onNavigate(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    const inApp = {'http', 'https', 'about', 'data', 'blob'};
    if (inApp.contains(uri.scheme)) {
      if (request.isMainFrame) _lastMainUrl = request.url;
      return NavigationDecision.navigate;
    }
    _openExternally(uri);
    return NavigationDecision.prevent;
  }

  Future<void> _goOfflineIfDown() async {
    if (_leftForOffline) return;
    if (await widget.probe.isUp()) return;
    _goOfflineDirect();
  }

  Future<void> _goOfflineDirect() async {
    if (_leftForOffline || !mounted) return;
    _leftForOffline = true;
    final current = await _web.currentUrl() ?? widget.url;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => OfflineStage(
        rebuild: (_) => PortalStage(
          url: current,
          store: widget.store,
          pulse: widget.pulse,
          probe: widget.probe,
        ),
      ),
    ));
  }

  void _attachAndroid() {
    if (!Platform.isAndroid) return;
    final platform = _web.platform;
    if (platform is! AndroidWebViewController) return;

    platform.setMediaPlaybackRequiresUserGesture(false);
    platform.setOnShowFileSelector(_pickFiles);

    final cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    cookies.setAcceptThirdPartyCookies(platform, true);
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      if (result != null) {
        return result.files
            .where((f) => f.path != null)
            .map((f) => Uri.file(f.path!).toString())
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<void> _openExternally(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  void _liftInputsAboveKeyboard() {
    _web.runJavaScript(r'''
(function(){
  if (window.__siegeKb) return; window.__siegeKb = true;
  function editable(n){ if(!n) return false; var t=n.tagName;
    return t==='INPUT'||t==='TEXTAREA'||n.isContentEditable===true; }
  function lift(){
    var n=document.activeElement; if(!editable(n)) return;
    var vv=window.visualViewport;
    if(vv){ var b=n.getBoundingClientRect(); var edge=vv.offsetTop+vv.height;
      if(b.bottom>edge-18||b.top<vv.offsetTop){
        n.scrollIntoView({behavior:'auto',block:'nearest'}); } }
    else { n.scrollIntoView({behavior:'auto',block:'nearest'}); }
  }
  document.addEventListener('focusin',function(e){
    if(editable(e.target)) setTimeout(lift,350); });
  if(window.visualViewport){ var h=window.visualViewport.height;
    window.visualViewport.addEventListener('resize',function(){
      var nh=window.visualViewport.height;
      if(nh<h) setTimeout(lift,120); h=nh; }); }
})();
''');
  }

  void _stripSafeAreas() {
    _web.runJavaScript(r'''
(function(){
  if (window.__siegeSA) return; window.__siegeSA = true;
  var ID='__siege_sa';
  var CSS=':root{--safe-area-inset-top:0px!important;'
    +'--safe-area-inset-right:0px!important;'
    +'--safe-area-inset-bottom:0px!important;'
    +'--safe-area-inset-left:0px!important;'
    +'--sat:0px!important;--sar:0px!important;--sab:0px!important;--sal:0px!important;}'
    +'html,body,#app,#root,#__nuxt,#__layout{'
    +'padding-top:0!important;padding-left:0!important;padding-right:0!important;}';
  function kbOpen(){ if(!window.visualViewport) return false;
    return window.visualViewport.height < window.innerHeight*0.75; }
  function apply(){
    if(kbOpen()) return;
    var head=document.head||document.documentElement; if(!head) return;
    var m=document.querySelector('meta[name="viewport"]');
    if(m && !/viewport-fit\s*=\s*contain/i.test(m.getAttribute('content')||'')){
      var c=(m.getAttribute('content')||'')
        .replace(/,?\s*viewport-fit\s*=\s*\w+/ig,'').trim();
      m.setAttribute('content', c+(c?', ':'')+'viewport-fit=contain'); }
    var s=document.getElementById(ID);
    if(!s){ s=document.createElement('style'); s.id=ID; head.appendChild(s); }
    if(s.textContent!==CSS) s.textContent=CSS;
  }
  apply();
  ['pushState','replaceState'].forEach(function(fn){
    var orig=history[fn];
    history[fn]=function(){ var r=orig.apply(this,arguments);
      setTimeout(apply,90); setTimeout(apply,420); return r; }; });
  window.addEventListener('popstate',function(){ setTimeout(apply,90); });
  setInterval(apply,2600);
})();
''');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dropDebounce?.cancel();
    _connSub?.cancel();
    widget.pulse.onPortalUrl = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  Future<void> _back() async {
    if (await _web.canGoBack()) await _web.goBack();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final landscape = mq.orientation == Orientation.landscape;
    // Portrait: keep below the status bar. Landscape: stay clear of a side
    // camera notch on both edges so content never slides under the cut-out.
    final inset = landscape
        ? EdgeInsets.only(left: mq.viewPadding.left, right: mq.viewPadding.right)
        : EdgeInsets.only(top: mq.viewPadding.top);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: inset,
              child: WebViewWidget(controller: _web),
            ),
            if (_busy)
              const ColoredBox(
                color: Colors.black,
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFC23D)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
