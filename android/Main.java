package io.akamd.harness;

import android.app.Activity;
import android.os.Bundle;
import android.view.*;
import android.webkit.*;
import java.net.URL;
import java.io.*;
import java.nio.charset.StandardCharsets;
import javax.net.ssl.HttpsURLConnection;
import org.json.JSONObject;

public final class Main extends Activity {
    private WebView page;
    private static final String[] ROOTS = {
        "https://api.deepseek.com","https://api.openai.com/v1","https://api.anthropic.com/v1",
        "https://generativelanguage.googleapis.com/v1beta/openai","https://api.groq.com/openai/v1",
        "https://openrouter.ai/api/v1","https://api.mistral.ai/v1","https://api.x.ai/v1"
    };
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        page=new WebView(this);
        page.setSaveEnabled(false);
        page.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS);
        page.setBackgroundColor(0xff091427);
        page.setOnApplyWindowInsetsListener((v,in)->{
            v.setPadding(in.getSystemWindowInsetLeft(),in.getSystemWindowInsetTop(),
                in.getSystemWindowInsetRight(),in.getSystemWindowInsetBottom()); return in;
        });
        setContentView(page);
        WebSettings settings=page.getSettings();
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setBlockNetworkLoads(true);
        settings.setJavaScriptEnabled(true);
        page.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){return true;}
        });
        page.addJavascriptInterface(new Bridge(),"Android");
        page.loadUrl("file:///android_asset/index.html");
    }
    public final class Bridge {
        @JavascriptInterface public void request(String raw){
            new Thread(()->call(raw)).start();
        }
    }
    private void call(String raw){
        int id=0, status=0;
        String result="";
        HttpsURLConnection conn=null;
        try{
            JSONObject req=new JSONObject(raw);
            id=req.getInt("id");
            String url=req.getString("url"),key=req.getString("key"),body=req.getString("body");
            boolean claude=false,allowed=false;
            String base=req.optString("customBase","");
            if(!base.isEmpty()){
                java.net.URI dest=java.net.URI.create(base);
                claude=req.getBoolean("claude");
                allowed="https".equals(dest.getScheme()) && dest.getHost()!=null &&
                    dest.getRawUserInfo()==null && dest.getRawQuery()==null && dest.getRawFragment()==null &&
                    dest.getPort()!=0 && dest.getPort()<=65535 &&
                    url.equals(base+(body.isEmpty()?"/models":claude?"/messages":"/chat/completions"));
            }else for(int i=0;i<ROOTS.length;i++){
                if(url.equals(ROOTS[i]+(body.isEmpty()?"/models":i==2?"/messages":"/chat/completions"))){
                    allowed=true; claude=i==2; break;
                }
            }
            if(!allowed||!key.matches("[!-~]+"))throw new IOException();
            conn=(HttpsURLConnection)new URL(url).openConnection();
            conn.setInstanceFollowRedirects(false);
            conn.setUseCaches(false);
            conn.setConnectTimeout(15000);conn.setReadTimeout(110000);
            if(claude){
                conn.setRequestProperty("x-api-key",key);
                conn.setRequestProperty("anthropic-version","2023-06-01");
            }else conn.setRequestProperty("Authorization","Bearer "+key);
            if(!body.isEmpty()){
                conn.setRequestMethod("POST");
                conn.setRequestProperty("Content-Type","application/json");
                conn.setDoOutput(true);
                try(OutputStream out=conn.getOutputStream()){out.write(body.getBytes(StandardCharsets.UTF_8));}
            }
            status=conn.getResponseCode();
            if(status>=200&&status<300){
                try(InputStream in=conn.getInputStream(); ByteArrayOutputStream out=new ByteArrayOutputStream()){
                    byte[] buffer=new byte[8192];int n;
                    while((n=in.read(buffer))!=-1){
                        if(out.size()+n>12582912)throw new IOException();
                        out.write(buffer,0,n);
                    }
                    result=out.toString("UTF-8");
                }
            }
        }catch(Exception ignored){status=0;}
        finally{if(conn!=null)conn.disconnect();}
        String script="window.receive("+id+","+status+","+JSONObject.quote(result)+")";
        runOnUiThread(()->{if(page!=null)page.evaluateJavascript(script,null);});
    }
    @Override public void onDestroy(){
        page.removeJavascriptInterface("Android");page.destroy();page=null;super.onDestroy();
    }
}
