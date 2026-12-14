package in.chandandas.lukochuri;

import android.annotation.SuppressLint;
import android.content.Context;
import android.content.SharedPreferences;
import android.view.View;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;

import androidx.annotation.NonNull;
import org.json.JSONObject;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMessageCodec;
import io.flutter.plugin.platform.PlatformView;
import io.flutter.plugin.platform.PlatformViewFactory;

public final class MainActivity extends FlutterActivity {
    private WebView lane;
    private boolean ready;

    @Override public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        final SharedPreferences store = getSharedPreferences("lukochuri", Context.MODE_PRIVATE);
        engine.getPlatformViewsController().getRegistry().registerViewFactory("lukochuri/lane",
            new PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                @Override public PlatformView create(Context ctx, int id, Object args) {
                    return new LaneView(ctx);
                }
            });
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "lukochuri/game")
            .setMethodCallHandler((call, result) -> {
                switch(call.method) {
                    case "read":
                        result.success(store.getString("profile", null)); break;
                    case "save":
                        store.edit().putString("profile", (String)call.arguments).apply();
                        result.success(null); break;
                    case "frame":
                        if(lane == null || !ready){result.success(false); break;}
                        String data = JSONObject.quote((String)call.arguments);
                        lane.evaluateJavascript("window.drawLane && window.drawLane("+data+")",
                             ok -> result.success("true".equals(ok))); break;
                    default: result.notImplemented();
                }
            });
    }
    // The local page draws WebGL frames only. It cannot navigate or contact a server.
    private final class LaneView implements PlatformView {
        final WebView view;
        @SuppressLint("SetJavaScriptEnabled")
        LaneView(Context ctx) {
            view = new WebView(ctx);
            lane = view;
            ready = false;
            view.setBackgroundColor(0xff171b46);
            WebSettings s = view.getSettings();
            s.setJavaScriptEnabled(true);
            s.setMediaPlaybackRequiresUserGesture(false);
            s.setAllowContentAccess(false);
            s.setAllowFileAccess(false);
            s.setBlockNetworkLoads(true);
            s.setUseWideViewPort(true);
            view.setWebViewClient(new WebViewClient() {
                @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r){return true;}
                @Override public void onPageFinished(WebView v, String url) { if(v==lane) ready=true; }
            });
            view.loadUrl("file:///android_asset/flutter_assets/assets/scene/index.html");
        }
        @Override public View getView(){return view;}
        @Override public void dispose(){
            if(lane==view){ready=false;lane=null;}
            view.stopLoading(); view.destroy();
        }
    }
}
