package br.com.adventurerace;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;

/** Abre o jogo que está guardado no aparelho. Antes, baixa a versão nova se houver. */
public class Tela extends Activity {
    static final String CASA = "appassets.androidplatform.net";
    private Pacote pacote;
    private FrameLayout raiz;
    private LinearLayout espera;
    private TextView texto;
    private ProgressBar barra;
    private Button pular;
    private WebView web;
    private boolean abriu;
    private static int quedas;
    private static long ultimaQueda;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (Build.VERSION.SDK_INT >= 28) {
            WindowManager.LayoutParams p = getWindow().getAttributes();
            p.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
            getWindow().setAttributes(p);
        }
        raiz = new FrameLayout(this);
        raiz.setBackgroundColor(Color.BLACK);
        // os botões do jogo não podem ficar embaixo da câmera do aparelho
        raiz.setOnApplyWindowInsetsListener((v, i) -> {
            if (Build.VERSION.SDK_INT >= 28 && i.getDisplayCutout() != null)
                v.setPadding(i.getDisplayCutout().getSafeInsetLeft(), i.getDisplayCutout().getSafeInsetTop(),
                        i.getDisplayCutout().getSafeInsetRight(), i.getDisplayCutout().getSafeInsetBottom());
            else v.setPadding(0, 0, 0, 0);
            return i;
        });
        setContentView(raiz);
        telaCheia();
        montaEspera();
        new Thread(() -> {
            try {
                pacote = new Pacote(getApplicationContext());
            } catch (Exception e) {
                runOnUiThread(() -> texto.setText("Não consegui abrir o jogo. Desinstale e instale de novo."));
                return;
            }
            pacote.atualiza(new Pacote.Aviso() {
                @Override public void baixando(int pct) { runOnUiThread(() -> progresso(pct)); }
            });
            runOnUiThread(this::abre);
        }).start();
    }

    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    private void montaEspera() {
        espera = new LinearLayout(this);
        espera.setOrientation(LinearLayout.VERTICAL);
        espera.setGravity(Gravity.CENTER);
        texto = new TextView(this);
        texto.setText("Procurando novidades…");
        texto.setTextColor(Color.WHITE);
        texto.setGravity(Gravity.CENTER);
        texto.setPadding(dp(24), 0, dp(24), 0);
        texto.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        barra = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        barra.setMax(100);
        barra.setVisibility(View.INVISIBLE);
        LinearLayout.LayoutParams lb = new LinearLayout.LayoutParams(dp(260), ViewGroup.LayoutParams.WRAP_CONTENT);
        lb.topMargin = dp(16);
        pular = new Button(this);
        pular.setText("Jogar sem atualizar");
        pular.setAllCaps(false);
        pular.setVisibility(View.INVISIBLE);
        pular.setOnClickListener(v -> abre()); // o resto termina de baixar e vale na próxima vez
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(52));
        lp.topMargin = dp(20);
        ImageView logo = new ImageView(this);
        logo.setImageResource(getResources().getIdentifier("logo", "drawable", getPackageName()));
        LinearLayout.LayoutParams ll = new LinearLayout.LayoutParams(dp(150), dp(150));
        ll.bottomMargin = dp(14);
        espera.addView(logo, ll);
        espera.addView(texto);
        espera.addView(barra, lb);
        espera.addView(pular, lp);
        raiz.addView(espera, new FrameLayout.LayoutParams(-1, -1));
    }

    private void progresso(int pct) {
        if (abriu) return;
        texto.setText("Atualizando o jogo… " + pct + "%");
        barra.setVisibility(View.VISIBLE);
        pular.setVisibility(View.VISIBLE);
        barra.setProgress(pct);
    }

    private static boolean navegadorVelho() {
        PackageInfo p = WebView.getCurrentWebViewPackage();
        if (p == null || p.versionName == null) return false;
        try { return Integer.parseInt(p.versionName.split("\\.")[0]) < 89; } catch (NumberFormatException e) { return false; }
    }

    private void abre() {
        if (abriu || isFinishing()) return;
        abriu = true;
        if (navegadorVelho()) {
            texto.setText("Atualize o app “Android System WebView” na Play Store e abra o jogo de novo.");
            barra.setVisibility(View.GONE);
            pular.setVisibility(View.GONE);
            return;
        }
        final Pacote.Versao versao = pacote.fixa();
        web = new WebView(this);
        web.setBackgroundColor(Color.BLACK);
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setTextZoom(100);
        s.setCacheMode(WebSettings.LOAD_NO_CACHE);
        web.setLongClickable(true);
        web.setOnLongClickListener(v -> true);
        web.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) { return responde(versao, r.getUrl()); }
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                if (CASA.equals(r.getUrl().getHost())) return false;
                try { startActivity(new Intent(Intent.ACTION_VIEW, r.getUrl())); } catch (Exception e) { /* sem navegador */ }
                return true;
            }
            @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) { caiu(); return true; }
        });
        raiz.removeView(espera);
        raiz.addView(web, new FrameLayout.LayoutParams(-1, -1));
        web.loadUrl("https://" + CASA + "/index.html");
    }

    /** O navegador interno fechou (pouca memória, quase sempre): reabre, mas sem ficar tentando para sempre. */
    private void caiu() {
        long agora = System.currentTimeMillis();
        quedas = agora - ultimaQueda < 180000 ? quedas + 1 : 1;
        ultimaQueda = agora;
        if (quedas < 3) { recreate(); return; }
        if (web != null) { raiz.removeView(web); web.destroy(); web = null; }
        montaEspera();
        texto.setText("O jogo fechou sozinho. Feche os outros aplicativos e tente de novo.");
        pular.setText("Tentar de novo");
        pular.setVisibility(View.VISIBLE);
        pular.setOnClickListener(v -> { quedas = 0; recreate(); });
    }

    private WebResourceResponse responde(Pacote.Versao versao, Uri u) {
        boolean casa = CASA.equals(u.getHost());
        String nome = casa ? u.getPath().substring(1) : Pacote.nomeDeFora(u.getHost(), u.getPath(), u.getEncodedQuery());
        Map<String, String> h = new HashMap<>();
        h.put("Access-Control-Allow-Origin", "*");
        h.put("Cache-Control", "no-store");
        InputStream in = pacote.abre(versao, nome);
        if (in != null) return new WebResourceResponse(tipo(nome), null, 200, "OK", h, in);
        return casa ? new WebResourceResponse("text/plain", null, 404, "Not Found", h, new ByteArrayInputStream(new byte[0])) : null;
    }

    private static String tipo(String n) {
        if (n.endsWith(".html")) return "text/html";
        if (n.endsWith(".js")) return "text/javascript";
        if (n.endsWith(".css")) return "text/css";
        if (n.endsWith(".jpg")) return "image/jpeg";
        if (n.endsWith(".png")) return "image/png";
        if (n.endsWith(".webp")) return "image/webp";
        if (n.endsWith(".mp3")) return "audio/mpeg";
        if (n.endsWith(".woff2")) return "font/woff2";
        return "application/octet-stream";
    }

    // Voltar fecha o que estiver aberto ou pausa a corrida; no menu principal, sai do jogo.
    private static final String VOLTAR = "(function(){var d=document,a=function(i){var e=d.getElementById(i);return e&&!e.hidden?e:null};"
            + "if(a('pEnd')){d.getElementById('bHome2').click();return 1}"
            + "if(a('pNet')){d.getElementById('nVoltar').click();return 1}"
            + "if(a('menu')&&!a('pGarage')&&!d.querySelector('.back:not([hidden])'))return 0;"
            + "dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}));return 1})()";

    @Override
    public void onBackPressed() {
        if (web == null) { finish(); return; }
        web.evaluateJavascript(VOLTAR, r -> { if (!"1".equals(r)) moveTaskToBack(true); });
    }

    private void telaCheia() {
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            WindowInsetsController c = raiz.getWindowInsetsController();
            if (c != null) {
                c.hide(WindowInsets.Type.systemBars());
                c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            }
        } else {
            raiz.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        }
    }

    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) telaCheia(); }
    @Override protected void onPause() { super.onPause(); if (web != null) web.onPause(); }
    @Override protected void onResume() { super.onResume(); if (web != null) web.onResume(); }
    @Override protected void onDestroy() { if (web != null) { raiz.removeView(web); web.destroy(); web = null; } super.onDestroy(); }
}
