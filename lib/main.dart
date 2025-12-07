import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  runApp(const NeuroBuddyApp());
}

class NeuroBuddyApp extends StatelessWidget {
  const NeuroBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "NeuroBuddy",
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const SplashScreen(),
    );
  }
}

/* ---------------------------- Ad Helper ---------------------------- */
class AdHelper {
  static InterstitialAd? _interstitialAd;
  static BannerAd? bannerAd;
  static NativeAd? nativeAd;
  static bool isBannerAdReady = false;
  static bool isNativeAdReady = false;
  static bool isInterstitialLoading = false;

  static void loadInterstitial() {
    if (isInterstitialLoading) return;
    isInterstitialLoading = true;
    InterstitialAd.load(
      adUnitId: "ca-app-pub-5361429530881136/4594295947",
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          isInterstitialLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint("❌ Failed to load interstitial: $error");
          _interstitialAd = null;
          isInterstitialLoading = false;
          Future.delayed(const Duration(seconds: 10), loadInterstitial);
        },
      ),
    );
  }

  static void showInterstitial({BuildContext? context, VoidCallback? onAdClosed}) {
    if (_interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitial();
          if (onAdClosed != null) onAdClosed();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _interstitialAd = null;
          loadInterstitial();
          if (onAdClosed != null) onAdClosed();
        },
      );
      _interstitialAd!.show();
    } else {
      if (context != null && ScaffoldMessenger.maybeOf(context) != null) {
        ScaffoldMessenger.of(context!).showSnackBar(
          const SnackBar(content: Text("⏳ Loading Ad…")),
        );
      }
      loadInterstitial();
      if (onAdClosed != null) onAdClosed();
    }
  }

  static void loadBanner() {
    bannerAd?.dispose();
    isBannerAdReady = false;

    bannerAd = BannerAd(
      adUnitId: "ca-app-pub-5361429530881136/9669285387",
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          isBannerAdReady = true;
          debugPrint("✅ Banner loaded");
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint("❌ BannerAd failed: $error");
          ad.dispose();
          isBannerAdReady = false;
          Future.delayed(const Duration(seconds: 2), loadBanner);
        },
      ),
    )..load();
  }

  static void loadNative() {
    nativeAd?.dispose();
    isNativeAdReady = false;

    nativeAd = NativeAd(
      adUnitId: "ca-app-pub-5361429530881136/3738549279",
      factoryId: "listTile",
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          isNativeAdReady = true;
          debugPrint("✅ Native loaded");
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint("❌ NativeAd failed: $error");
          ad.dispose();
          isNativeAdReady = false;
          Future.delayed(const Duration(seconds: 4), loadNative);
        },
      ),
    )..load();
  }

  static void disposeAll() {
    bannerAd?.dispose();
    bannerAd = null;
    nativeAd?.dispose();
    nativeAd = null;
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}

/* ---------------------------- Splash Screen ---------------------------- */
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    AdHelper.loadInterstitial();
    AdHelper.loadBanner();
    AdHelper.loadNative();
    _checkLoginState();
  }

  Future<void> _checkLoginState() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool("isLoggedIn") ?? false;

    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    // Show interstitial ad before navigation
    AdHelper.showInterstitial(
      context: context,
      onAdClosed: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => NeuroBuddyWebView(
              initialUrl: loggedIn
                  ? "https://neurobuddy.onrender.com/dashboard"
                  : "https://neurobuddy.onrender.com/",
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fullscreen splash image
          Image.asset(
            "assets/logo1.png",   // <-- your splash image file
            fit: BoxFit.cover,    // fills screen (may crop)
          ),

          // Loading indicator + text at bottom
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: const [
              SizedBox(height: 20),
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                "Loading NeuroBuddy...",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 40), // spacing from bottom
            ],
          ),
        ],
      ),
    );
  }
}

/* ----------------------------- WebView Page ---------------------------- */
class NeuroBuddyWebView extends StatefulWidget {
  final String initialUrl;
  const NeuroBuddyWebView({super.key, required this.initialUrl});

  @override
  State<NeuroBuddyWebView> createState() => _NeuroBuddyWebViewState();
}

class _NeuroBuddyWebViewState extends State<NeuroBuddyWebView> {
  InAppWebViewController? webViewController;
  final webViewKey = GlobalKey();
  bool isLoading = true;
  double progress = 0;
  Timer? _adTimer;
  DateTime? _lastTap;

  static const String _cloudinaryFixJS = r"""
(function() {
  const toHttps = u => {
    if (!u) return u;
    try {
      if (!u.includes('res.cloudinary.com/')) return u;
      if (u.startsWith('http://')) u = 'https://' + u.slice(7);
      if (/\.(mp4|webm|m3u8|mov)(\?|#|$)/i.test(u) && u.includes('/upload/')) {
        const parts = u.split('/upload/');
        u = parts[0] + '/upload/f_mp4,vc_h264/' + parts[1];
      }
      return u;
    } catch { return u; }
  };

  function reloadVideos(retries = 3) {
    const videos = document.querySelectorAll('video');
    videos.forEach(v => {
      const src = toHttps(v.getAttribute('src'));
      if (src) v.setAttribute('src', src);
      const poster = toHttps(v.getAttribute('poster'));
      if (poster) v.setAttribute('poster', poster);
      v.setAttribute('playsinline','');
      v.setAttribute('webkit-playsinline','');
      v.setAttribute('preload','metadata');
      try { v.load(); } catch{}
      if (retries > 0) {
        v.addEventListener('error', () => {
          setTimeout(() => reloadVideos(retries - 1), 1000);
        }, {once: true});
      }
    });

    document.querySelectorAll('video source').forEach(s => {
      const ns = toHttps(s.getAttribute('src'));
      if (ns) s.setAttribute('src', ns);
      if (!s.getAttribute('type')) s.setAttribute('type', 'video/mp4');
    });
  }

  document.querySelectorAll('img').forEach(el => {
    const nu = toHttps(el.getAttribute('src'));
    if (nu) el.setAttribute('src', nu);
    const dp = toHttps(el.getAttribute('data-src'));
    if (dp) el.setAttribute('data-src', dp);
  });

  setTimeout(() => reloadVideos(), 500);
})();
""";

  @override
  void initState() {
    super.initState();
    _adTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      AdHelper.showInterstitial(context: context);
    });
  }

  @override
  void dispose() {
    _adTimer?.cancel();
    AdHelper.disposeAll();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    final currentUrl = await webViewController?.getUrl();
    if (currentUrl != null && currentUrl.toString().contains("/dashboard")) {
      // On dashboard → show exit dialog
      final exit = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Exit NeuroBuddy"),
          content: const Text("Do you want to exit the app?"),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
            TextButton(
              onPressed: () => AdHelper.showInterstitial(
                context: context,
                onAdClosed: () => Navigator.pop(context, true),
              ),
              child: const Text("Yes"),
            ),
          ],
        ),
      );
      return exit ?? false;
    } else if (webViewController != null && await webViewController!.canGoBack()) {
      // Navigate back in webview
      webViewController!.goBack();
      return false;
    }
    // Default fallback
    return true;
  }

  void _handleDoubleTap() {
    final now = DateTime.now();
    if (_lastTap == null || now.difference(_lastTap!) > const Duration(milliseconds: 400)) {
      _lastTap = now;
    } else {
      _lastTap = null;
      webViewController?.reload();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("🔄 Page refreshed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("🧠 NeuroBuddy", style: TextStyle(color: Colors.white)),
          centerTitle: true,
          backgroundColor: const Color(0xFF0A4D8C),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: progress < 1.0 ? LinearProgressIndicator(value: progress) : const SizedBox.shrink(),
          ),
        ),
        body: GestureDetector(
          onDoubleTap: _handleDoubleTap,
          child: Column(
            children: [
              if (AdHelper.isNativeAdReady)
                SizedBox(height: 120, child: AdWidget(ad: AdHelper.nativeAd!)),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => webViewController?.reload(),
                  child: Stack(
                    children: [
                      InAppWebView(
                        key: webViewKey,
                        initialUrlRequest: URLRequest(url: WebUri(widget.initialUrl)),
                        initialSettings: InAppWebViewSettings(
                          javaScriptEnabled: true,
                          useHybridComposition: true,
                          mediaPlaybackRequiresUserGesture: false,
                          allowsInlineMediaPlayback: true,
                          allowsPictureInPictureMediaPlayback: true,
                          cacheEnabled: true,
                          domStorageEnabled: true,
                          thirdPartyCookiesEnabled: true,
                          allowContentAccess: true,
                          allowFileAccess: true,
                          allowFileAccessFromFileURLs: true,
                          allowUniversalAccessFromFileURLs: true,
                          mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                          useShouldOverrideUrlLoading: true,
                          sharedCookiesEnabled: true,
                        ),
                        onWebViewCreated: (controller) => webViewController = controller,
                        shouldOverrideUrlLoading: (controller, action) async {
                          final url = action.request.url?.toString() ?? "";
                          if (url.contains('accounts.google.com') || url.contains('/oauth') || url.contains('signin.google')) {
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("🚧 Google Login coming soon"), duration: Duration(seconds: 3)),
                            );
                            return NavigationActionPolicy.CANCEL;
                          }
                          return NavigationActionPolicy.ALLOW;
                        },
                        onLoadStart: (controller, url) {
                          setState(() {
                            isLoading = true;
                            progress = 0;
                          });
                          // Skip Cloudinary fix on YouTube
                          if (!(url?.toString() ?? "").contains("youtube.com")) {
                            controller.evaluateJavascript(source: _cloudinaryFixJS);
                          }
                        },
                        onLoadStop: (controller, url) async {
                          setState(() => isLoading = false);

                          final currentUrl = url?.toString() ?? "";
                          final prefs = await SharedPreferences.getInstance();

                          if (!currentUrl.contains("youtube.com")) {
                            await controller.evaluateJavascript(source: _cloudinaryFixJS);
                          }

                          // Auth logic
                          if (currentUrl.contains("/mobile-auth-success")) {
                            final uri = Uri.parse(currentUrl);
                            final token = uri.queryParameters['token'];
                            if (token != null && token.isNotEmpty) await prefs.setString("authToken", token);
                            await prefs.setBool("isLoggedIn", true);
                            await controller.loadUrl(urlRequest: URLRequest(url: WebUri("https://neurobuddy.onrender.com/dashboard")));
                          } else if (currentUrl.contains("/dashboard")) {
                            await prefs.setBool("isLoggedIn", true);
                          } else if (currentUrl.contains("/logout")) {
                            await prefs.setBool("isLoggedIn", false);
                          }
                        },
                        onProgressChanged: (controller, prog) {
                          setState(() => progress = prog / 100);
                        },
                        onConsoleMessage: (controller, console) {
                          debugPrint("WEB CONSOLE: ${console.message}");
                        },
                        onReceivedError: (controller, request, error) {
                          debugPrint("Web Error: $error on ${request.url}");
                        },
                      ),
                      if (isLoading) const Center(child: CircularProgressIndicator()),
                    ],
                  ),
                ),
              ),
              if (AdHelper.isBannerAdReady && AdHelper.bannerAd != null)
                Container(
                  alignment: Alignment.center,
                  width: AdHelper.bannerAd!.size.width.toDouble(),
                  height: AdHelper.bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: AdHelper.bannerAd!),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}