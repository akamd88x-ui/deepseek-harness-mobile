package io.akamd.harness;
import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.text.InputType;
import android.view.*;
import android.webkit.*;
import android.widget.*;
import java.net.URI;

public final class Main extends Activity {
    LinearLayout root;
    WebView web;
    int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    TextView label(String text,int size,int color){
        TextView v=new TextView(this);
        v.setText(text); v.setTextColor(color); v.setTextSize(size);
        v.setPadding(0,dp(8),0,dp(8)); return v;
    }
    Button button(String title,View.OnClickListener listener){
        Button b=new Button(this); b.setText(title); b.setAllCaps(false);
        b.setTextColor(Color.rgb(12,25,48)); b.setBackgroundColor(0xffffcd65);
        b.setOnClickListener(listener); return b;
    }
    @Override public void onCreate(Bundle b){
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        root=new LinearLayout(this);root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(0xff0b1529);
        root.setOnApplyWindowInsetsListener((v,in)->{
            v.setPadding(in.getSystemWindowInsetLeft(),in.getSystemWindowInsetTop(),
             in.getSystemWindowInsetRight(),in.getSystemWindowInsetBottom());return in;
        });
        setContentView(root); disconnect();
    }
    void disconnect(){
        root.removeAllViews();
        if(web!=null){web.stopLoading();web.clearCache(true);web.destroy();web=null;}
        WebStorage.getInstance().deleteAllData();
        CookieManager.getInstance().removeAllCookies(done->{
            if(!isFinishing()&&!isDestroyed()) home();
        });
    }
    void home(){
        ScrollView scroll=new ScrollView(this);
        LinearLayout box=new LinearLayout(this);box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(26),dp(60),dp(26),dp(28));scroll.addView(box);root.addView(scroll);
        ImageView logo=new ImageView(this); logo.setImageResource(getApplicationInfo().icon);
        logo.setContentDescription("Logo S2C DSH");box.addView(logo,dp(88),dp(88));
        box.addView(label("S2C DSH",20,0xffffcd65));
        box.addView(label("Hubungkan server",30,Color.WHITE));
        box.addView(label("Gunakan URL peluncuran HTTPS dari DeepSeek Harness milik Anda. Agen berjalan di server tersebut.",16,0xffb9cae4));
        EditText url=new EditText(this);url.setHint("https://server.anda/…");
        url.setSingleLine();url.setInputType(InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_VARIATION_PASSWORD);
        url.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO);url.setSaveEnabled(false);
        box.addView(url);
        TextView hint=label("Jaga kerahasiaan token peluncuran.",14,0xffaabbd4);
        box.addView(button("Sambungkan   →",v->{
            try{
                String raw=url.getText().toString().trim();
                URI u=URI.create(raw);
                if(!"https".equals(u.getScheme())||u.getHost()==null||u.getRawUserInfo()!=null||u.getPort()>65535)
                    throw new IllegalArgumentException();
                new android.app.AlertDialog.Builder(this).setTitle("Hubungkan ke "+u.getAuthority()+"?")
                    .setMessage("Lanjutkan hanya jika Anda mengenali server ini.")
                    .setNegativeButton("Batal",null).setPositiveButton("Hubungkan",(d,i)->{url.setText("");connect(u);}).show();
            }catch(IllegalArgumentException ex){hint.setText("Masukkan URL HTTPS yang valid.");}
        }));box.addView(hint);
    }
    static boolean allowed(URI base,String raw){
        try{
            URI u=URI.create(raw);
            return "https".equals(u.getScheme())&&u.getRawUserInfo()==null&&base.getHost().equalsIgnoreCase(u.getHost())
                &&(base.getPort()==-1?443:base.getPort())==(u.getPort()==-1?443:u.getPort());
        }catch(IllegalArgumentException ex){return false;}
    }
    void connect(URI base){
        root.removeAllViews();
        LinearLayout bar=new LinearLayout(this);
        TextView status=label("  "+base.getHost(),14,Color.WHITE);
        status.setSingleLine();bar.addView(status,new LinearLayout.LayoutParams(0,-2,1));
        bar.addView(button("Muat ulang",v->web.reload()));
        bar.addView(button("Putus",v->disconnect()));root.addView(bar);
        web=new WebView(this);
        WebSettings s=web.getSettings();s.setJavaScriptEnabled(true);s.setDomStorageEnabled(true);
        s.setAllowFileAccess(false);s.setAllowContentAccess(false);s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setCacheMode(WebSettings.LOAD_NO_CACHE);
        CookieManager.getInstance().setAcceptThirdPartyCookies(web,false);
        web.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){
                return r.isForMainFrame()&&!allowed(base,r.getUrl().toString());
            }
            @Override public void onReceivedError(WebView w,WebResourceRequest r,WebResourceError e){
                if(r.isForMainFrame()) status.setText("  Koneksi gagal");
            }
            @Override public void onPageFinished(WebView w,String url){
                if(allowed(base,url)&&w.getProgress()==100) w.clearHistory();
            }
        });
        root.addView(web,new LinearLayout.LayoutParams(-1,0,1));web.loadUrl(base.toASCIIString());
    }
    @Override public void onBackPressed(){if(web!=null)disconnect();else super.onBackPressed();}
}
