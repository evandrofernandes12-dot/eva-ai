package br.com.adventurerace;

import android.content.Context;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * Arquivos do jogo. Uma versão é uma lista "nome -> impressão digital (sha256)".
 * O aplicativo já vem com uma versão completa; as novas baixam só o que mudou, e só
 * passam a valer quando todos os arquivos chegaram e conferem.
 */
class Pacote {
    interface Aviso { void baixando(int pct); }

    static class Versao {
        long numero;
        final Map<String, String> digital = new HashMap<>();
        final Map<String, String> origem = new HashMap<>();
        final Map<String, Long> tamanho = new HashMap<>();

        static Versao le(String texto) throws Exception {
            JSONObject j = new JSONObject(texto), a = j.getJSONObject("arquivos");
            Versao v = new Versao();
            v.numero = j.getLong("numero");
            for (Iterator<String> i = a.keys(); i.hasNext();) {
                String k = i.next();
                JSONArray x = a.getJSONArray(k);
                if (!x.getString(0).matches("[0-9a-f]{64}")) throw new IOException("lista inválida");
                v.digital.put(k, x.getString(0));
                v.tamanho.put(k, x.getLong(1));
                v.origem.put(k, x.getString(2));
            }
            if (!v.digital.containsKey("index.html")) throw new IOException("lista sem o jogo");
            return v;
        }
    }

    private final Context c;
    private final File pasta, lista;
    private final Map<String, String> noApp = new HashMap<>(); // digital -> arquivo que veio no aplicativo
    private final List<String> fontes = new ArrayList<>();
    private final String nomeLista;
    private volatile Versao atual;

    Pacote(Context c) throws Exception {
        this.c = c;
        pasta = new File(c.getFilesDir(), "jogo");
        lista = new File(c.getFilesDir(), "versao.json");
        pasta.mkdirs();
        JSONObject f = new JSONObject(texto(c.getAssets().open("fonte.json")));
        nomeLista = f.getString("lista");
        JSONArray b = f.getJSONArray("bases");
        for (int i = 0; i < b.length(); i++) fontes.add(b.getString(i));
        Versao base = Versao.le(texto(c.getAssets().open("base.json")));
        for (Map.Entry<String, String> e : base.digital.entrySet()) noApp.put(e.getValue(), e.getKey());
        atual = base;
        if (lista.exists()) try {
            Versao v = Versao.le(texto(new FileInputStream(lista)));
            if (v.numero > base.numero && completa(v)) atual = v;
        } catch (Exception e) { /* lista estragada: vale a que veio no aplicativo */ }
        limpa();
    }

    Versao fixa() { return atual; }

    private boolean tem(String d) { return noApp.containsKey(d) || new File(pasta, d).exists(); }
    private boolean completa(Versao v) { for (String d : v.digital.values()) if (!tem(d)) return false; return true; }

    private void limpa() {
        Set<String> uso = new HashSet<>(atual.digital.values());
        File[] l = pasta.listFiles();
        if (l != null) for (File f : l) if (!uso.contains(f.getName()) || noApp.containsKey(f.getName())) f.delete();
    }

    /** Nunca falha: sem internet ou com erro, continua valendo a versão guardada. */
    void atualiza(Aviso aviso) {
        for (String base : fontes) {
            try {
                Versao nova = Versao.le(texto(pede(base + nomeLista + "?t=" + System.currentTimeMillis())));
                if (nova.numero <= atual.numero) return;
                Map<String, String> falta = new HashMap<>(); // digital -> nome
                long total = 0, feito = 0;
                for (Map.Entry<String, String> e : nova.digital.entrySet())
                    if (!tem(e.getValue()) && falta.put(e.getValue(), e.getKey()) == null) total += nova.tamanho.get(e.getKey());
                for (Map.Entry<String, String> e : falta.entrySet()) {
                    final long antes = feito, tudo = Math.max(1, total);
                    aviso.baixando((int) (100 * antes / tudo));
                    baixa(base + caminho(nova.origem.get(e.getValue())) + "?v=" + e.getKey().substring(0, 12), e.getKey(),
                            n -> aviso.baixando((int) Math.min(100, 100 * (antes + n) / tudo)));
                    feito += nova.tamanho.get(e.getValue());
                }
                File t = new File(lista.getPath() + ".parte");
                try (FileOutputStream o = new FileOutputStream(t)) { o.write(escreve(nova)); o.getFD().sync(); }
                if (!t.renameTo(lista)) throw new IOException("não gravou a lista");
                atual = nova;
                return;
            } catch (Exception e) {
                android.util.Log.w("Jogo", "atualização: " + e);
            }
        }
    }

    private static byte[] escreve(Versao v) throws Exception {
        JSONObject a = new JSONObject();
        for (String k : v.digital.keySet()) a.put(k, new JSONArray().put(v.digital.get(k)).put(v.tamanho.get(k)).put(v.origem.get(k)));
        return new JSONObject().put("numero", v.numero).put("arquivos", a).toString().getBytes(StandardCharsets.UTF_8);
    }

    private interface Passo { void leu(long n); }

    private void baixa(String url, String digital, Passo passo) throws Exception {
        File t = new File(pasta, digital + ".parte");
        MessageDigest m = MessageDigest.getInstance("SHA-256");
        try (InputStream in = pede(url); FileOutputStream o = new FileOutputStream(t)) {
            byte[] b = new byte[65536];
            long n = 0;
            for (int r; (r = in.read(b)) > 0;) { o.write(b, 0, r); m.update(b, 0, r); n += r; passo.leu(n); }
            o.getFD().sync();
        }
        if (!hex(m.digest()).equals(digital)) { t.delete(); throw new IOException("arquivo não confere: " + url); }
        if (!t.renameTo(new File(pasta, digital))) throw new IOException("não gravou " + digital);
    }

    private static InputStream pede(String url) throws IOException {
        HttpURLConnection h = (HttpURLConnection) new URL(url).openConnection();
        h.setConnectTimeout(5000);
        h.setReadTimeout(8000);
        h.setUseCaches(false);
        if (h.getResponseCode() != 200) { h.disconnect(); throw new IOException("resposta " + h.getResponseCode()); }
        return h.getInputStream();
    }

    private static String caminho(String p) throws Exception {
        StringBuilder s = new StringBuilder();
        for (String x : p.split("/")) s.append(s.length() > 0 ? "/" : "").append(URLEncoder.encode(x, "UTF-8").replace("+", "%20"));
        return s.toString();
    }

    InputStream abre(Versao v, String nome) {
        String d = v.digital.get(nome);
        if (d == null) return null;
        try {
            String a = noApp.get(d);
            return a != null ? c.getAssets().open("f/" + a) : new FileInputStream(new File(pasta, d));
        } catch (IOException e) { return null; }
    }

    /** Motor 3D e letras, que o jogo pede a outros sites, também ficam guardados. */
    static String nomeDeFora(String host, String path, String query) {
        String n = "fora/" + host + path;
        if (query == null) return n;
        try { return n + "-" + hex(MessageDigest.getInstance("SHA-256").digest(query.getBytes(StandardCharsets.UTF_8))).substring(0, 10) + ".css"; }
        catch (Exception e) { return n; }
    }

    private static String hex(byte[] b) { StringBuilder s = new StringBuilder(); for (byte x : b) s.append(String.format("%02x", x)); return s.toString(); }

    private static String texto(InputStream in) throws IOException {
        try (InputStream i = in) {
            ByteArrayOutputStream o = new ByteArrayOutputStream();
            byte[] b = new byte[16384];
            for (int r; (r = i.read(b)) > 0;) o.write(b, 0, r);
            return o.toString("UTF-8");
        }
    }
}
