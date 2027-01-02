package tr.meydan47.yunus01;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;
import java.io.ByteArrayInputStream;
import java.io.IOException;

/** Oyunu paketin içindeki tek HTML dosyasından, tam ekran WebView'de açar. */
public class AnaEkran extends Activity {
    // Yalnız uygulamanın içinde geçerli adres: kayıtların sabit bir kökeni olsun diye.
    private static final String ADRES = "https://yunus01.invalid/index.html";
    private WebView web;
    private long sonGeri = 0;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        web = new WebView(this);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(false);
        s.setTextZoom(100);
        web.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
                String u = r.getUrl().toString();
                if (u.startsWith("data:") || u.startsWith("blob:")) return null;
                if (u.equals(ADRES)) {
                    try {
                        return new WebResourceResponse("text/html", "utf-8", getAssets().open("index.html"));
                    } catch (IOException e) {
                        return null;
                    }
                }
                return new WebResourceResponse("text/plain", "utf-8", new ByteArrayInputStream(new byte[0]));
            }

            // API 24 imzası: derlemede kullanılan 23 kitaplığında yok, cihazda yine geçersiz kılar
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return !r.getUrl().toString().equals(ADRES);
            }
        });
        setContentView(web);
        tamEkran();
        web.loadUrl(ADRES);
    }

    private void tamEkran() {
        web.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }

    @Override
    public void onWindowFocusChanged(boolean odak) {
        super.onWindowFocusChanged(odak);
        if (odak) tamEkran();
    }

    @Override
    protected void onPause() {
        super.onPause();
        web.onPause();
        web.pauseTimers();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
        web.resumeTimers();
    }

    /** Geri tuşu oyun menüsünü açar/kapatır; art arda iki kez basılırsa çıkar. */
    @Override
    public void onBackPressed() {
        long t = System.currentTimeMillis();
        if (t - sonGeri < 1500) {
            finish();
            return;
        }
        sonGeri = t;
        web.evaluateJavascript("dispatchEvent(new KeyboardEvent('keydown',{code:'Escape'}));dispatchEvent(new KeyboardEvent('keyup',{code:'Escape'}))", null);
        Toast.makeText(this, "Çıkmak için tekrar geri bas", Toast.LENGTH_SHORT).show();
    }
}
