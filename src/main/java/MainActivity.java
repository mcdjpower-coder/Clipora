package io.github.mcdjpowercoder.clipora;

import android.app.Activity;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.drawable.GradientDrawable;
import android.graphics.Typeface;
import android.media.MediaScannerConnection;
import android.net.Uri;
import android.os.*;
import android.provider.MediaStore;
import android.view.*;
import android.widget.*;
import java.io.*;
import java.util.regex.*;
import java.util.concurrent.*;
import com.yausername.ffmpeg.FFmpeg;
import com.yausername.youtubedl_android.*;

public class MainActivity extends Activity {
    static final int MINT=0xff65edc2, BG=0xff09171d, CARD=0xff163038, INK=0xfff1fffb, DIM=0xffb0c9ca;
    static final String SITE="https://mcdjpower-coder.github.io/Clipora/";
    static final Pattern LINK=Pattern.compile("https://[^\\s<>\"‘’]+",Pattern.CASE_INSENSITIVE);
    static final ExecutorService worker=Executors.newSingleThreadExecutor();
    LinearLayout body;
    EditText url;
    Spinner format;
    Button start,paste,cancel;
    ProgressBar bar;
    TextView info;
    volatile boolean stopped;
    boolean busy;
    int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    void add(View v,int top,int height){
        LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(-1,height<0?height:dp(height));
        p.topMargin=dp(top);
        body.addView(v,p);
    }
    void box(View v,int color){
        GradientDrawable g=new GradientDrawable();
        g.setColor(color);g.setCornerRadius(dp(15));v.setBackground(g);
        v.setPadding(dp(16),dp(8),dp(16),dp(8));
    }
    TextView label(String s,int size,int color,int top){
        TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);
        t.setLineSpacing(0,1.12f);add(t,top,-2);return t;
    }
    Button button(String text,boolean primary,View.OnClickListener action){
        Button b=new Button(this);b.setAllCaps(false);b.setText(text);b.setTextSize(16);
        b.setTextColor(primary?BG:MINT);box(b,primary?MINT:CARD);
        b.setOnClickListener(action);add(b,10,52);return b;
    }
    void open(String path){
        try{startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse(path.startsWith("https://")?path:SITE+path)));}
        catch(Exception e){info.setText("Bitte öffne "+SITE+" im Browser.");}
    }
    public void onCreate(Bundle state){
        super.onCreate(state);
        ScrollView scroll=new ScrollView(this);scroll.setBackgroundColor(BG);
        scroll.setOnApplyWindowInsetsListener((v,i)->{
            v.setPadding(i.getSystemWindowInsetLeft(),i.getSystemWindowInsetTop(),
                i.getSystemWindowInsetRight(),i.getSystemWindowInsetBottom());return i;
        });
        body=new LinearLayout(this);body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(dp(22),dp(24),dp(22),dp(32));scroll.addView(body);setContentView(scroll);
        label("▶  Clipora",23,MINT,0).setTypeface(Typeface.DEFAULT_BOLD);
        label("Video speichern",30,INK,26).setTypeface(Typeface.DEFAULT_BOLD);
        label("Teile einen Link mit Clipora oder füge ihn hier ein.",16,DIM,6);
        url=new EditText(this);url.setHint("https://…");url.setHintTextColor(DIM);url.setTextColor(INK);
        url.setSingleLine();url.setInputType(17);box(url,CARD);add(url,20,56);
        paste=button("Link einfügen",false,v->{
            ClipboardManager cm=getSystemService(ClipboardManager.class);
            ClipData clip=cm.getPrimaryClip();
            if(clip!=null && clip.getItemCount()>0)fill(clip.getItemAt(0).getText());
            else info.setText("Die Zwischenablage ist leer.");
        });
        label("Format und maximale Höhe",14,DIM,20);
        format=new Spinner(this);
        format.setAdapter(new ArrayAdapter<String>(this,android.R.layout.simple_spinner_dropdown_item,
            new String[]{"MP4 · Beste Qualität","MP4 · 2160p","MP4 · 1080p","MP4 · 720p","MP4 · 480p","MP4 · 360p","MP3 · Audio"}));
        add(format,2,52);
        start=button("Herunterladen  ↓",true,v->begin());
        bar=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);add(bar,14,10);
        bar.setVisibility(View.GONE);
        info=label("Nur eigene oder zum Download freigegebene Inhalte speichern.",15,DIM,14);
        cancel=button("Abbrechen",false,v->{
            stopped=true;cancel.setEnabled(false);info.setText("Wird abgebrochen …");
            new Thread(()->YoutubeDL.INSTANCE.destroyProcessById("clipora")).start();
        });
        cancel.setVisibility(View.GONE);
        label("Lass Clipora bis zum Abschluss geöffnet. Du findest deine Dateien in Movies/Clipora oder Music/Clipora.",14,DIM,22);
        button("Hilfe und Updates  ↗",false,v->open("#android"));
        button("♡  Freiwillig unterstützen  ↗",false,v->open("https://streamelements.com/crankberlintv/tip"));
        label("Clipora  ·  1.0.0 Beta 1  ·  GPLv3",13,DIM,18);
        shared(getIntent());
    }
    void fill(CharSequence s){
        Matcher m=LINK.matcher(s==null?"":s);
        if(m.find()){url.setText(m.group().replaceAll("[.,!;)]+$",""));info.setText("Link übernommen. Wähle dein Format.");}
        else info.setText("Kein HTTPS-Link gefunden.");
    }
    void shared(Intent i){if(Intent.ACTION_SEND.equals(i.getAction())&&!busy)fill(i.getCharSequenceExtra(Intent.EXTRA_TEXT));}
    protected void onNewIntent(Intent i){super.onNewIntent(i);shared(i);}
    void setBusy(boolean b){
        busy=b;start.setEnabled(!b);start.setAlpha(b?.55f:1f);paste.setEnabled(!b);url.setEnabled(!b);format.setEnabled(!b);
        cancel.setEnabled(b);cancel.setVisibility(b?View.VISIBLE:View.GONE);bar.setVisibility(b?View.VISIBLE:View.GONE);
        if(b){bar.setIndeterminate(true);getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);}
        else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
    public void onRequestPermissionsResult(int code,String[] p,int[] r){
        super.onRequestPermissionsResult(code,p,r);
        if(code==1 && r.length>0 && r[0]==0)begin();
        else info.setText("Für die Galerie braucht dieses Gerät Speicherzugriff.");
    }
    void begin(){
        String link=url.getText().toString().trim();
        if(!LINK.matcher(link).matches()||Uri.parse(link).getHost()==null||Uri.parse(link).getUserInfo()!=null){
            info.setText("Bitte einen gültigen HTTPS-Link eingeben.");return;
        }
        if(Build.VERSION.SDK_INT<29 && checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE)!=PackageManager.PERMISSION_GRANTED){
            requestPermissions(new String[]{android.Manifest.permission.WRITE_EXTERNAL_STORAGE},1);return;
        }
        int choice=format.getSelectedItemPosition();
        stopped=false;setBusy(true);info.setText("Clipora bereitet den Download vor …");
        worker.execute(()->download(link,choice));
    }
    void download(String link,int choice){
        File dir=new File(getCacheDir(),"transfer");
        String result;
        try{
            clean(dir);dir.mkdirs();
            YoutubeDL.INSTANCE.init(this);FFmpeg.INSTANCE.init(this);
            YoutubeDLRequest q=new YoutubeDLRequest(link);
            q.addOption("--no-playlist").addOption("--no-cache-dir").addOption("--socket-timeout","20")
                .addOption("--retries","2").addOption("--no-simulate")
                .addOption("--match-filter","!is_live").addOption("--trim-filenames","90")
                .addOption("-o",new File(dir,"%(title).80B.%(ext)s").getAbsolutePath());
            boolean audio=choice==6;
            if(audio)q.addOption("-f","ba/b").addOption("-x").addOption("--audio-format","mp3");
            else {
                int h=new int[]{0,2160,1080,720,480,360}[choice];
                String limit=h==0?"":"[height<=?"+h+"]";
                q.addOption("-f","bv[ext=mp4]"+limit+"+ba[ext=m4a]/b[ext=mp4]"+limit+"/b"+limit)
                    .addOption("--merge-output-format","mp4").addOption("--remux-video","mp4");
            }
            if(stopped)throw new InterruptedException();
            runOnUiThread(()->info.setText("Video wird gesucht …"));
            YoutubeDL.INSTANCE.execute(q,"clipora",false,(progress,eta,line)->{
                if(progress>=0&&!stopped)runOnUiThread(()->{
                    bar.setIndeterminate(false);bar.setProgress(progress.intValue());
                    info.setText(progress>=100?"Datei wird verarbeitet …":"Download · "+progress.intValue()+" %");
                });
                return kotlin.Unit.INSTANCE;
            });
            File[] files=dir.listFiles(f->f.isFile()&&f.length()>0&&f.getName().endsWith(audio?".mp3":".mp4"));
            if(files==null||files.length!=1)throw new IOException();
            if(stopped)throw new InterruptedException();
            runOnUiThread(()->{cancel.setEnabled(false);info.setText("Datei wird gespeichert …");});
            save(files[0],audio);result="Gespeichert in "+(audio?"Music":"Movies")+"/Clipora\n"+files[0].getName();
        }catch(Exception e){
            result=stopped?"Abgebrochen.":e instanceof YoutubeDLException?
                "Kein Download möglich. Prüfe den Link, die Freigabe und das Format. Manche Seiten verlangen eine Anmeldung oder blockieren Zugriffe.":
                "Speichern fehlgeschlagen. Prüfe Verbindung, Speicherplatz und Format.";
        }finally{clean(dir);}
        String message=result;runOnUiThread(()->{setBusy(false);info.setText(message);});
    }
    void clean(File dir){File[] files=dir.listFiles();if(files!=null)for(File f:files)f.delete();}
    void copy(File src,OutputStream out)throws IOException{
        if(out==null)throw new IOException();
        try(OutputStream target=out;InputStream in=new FileInputStream(src)){
            byte[] buf=new byte[65536];int n;while((n=in.read(buf))!=-1)target.write(buf,0,n);
        }
    }
    void save(File src,boolean audio)throws IOException{
        String folder=audio?Environment.DIRECTORY_MUSIC:Environment.DIRECTORY_MOVIES;
        String mime=audio?"audio/mpeg":"video/mp4";
        if(Build.VERSION.SDK_INT>=29){
            ContentResolver cr=getContentResolver();ContentValues v=new ContentValues();
            v.put("_display_name",src.getName());v.put("mime_type",mime);
            v.put("relative_path",folder+"/Clipora");v.put("is_pending",1);
            Uri uri=cr.insert(audio?MediaStore.Audio.Media.EXTERNAL_CONTENT_URI:MediaStore.Video.Media.EXTERNAL_CONTENT_URI,v);
            if(uri==null)throw new IOException();
            try{copy(src,cr.openOutputStream(uri));v.clear();v.put("is_pending",0);
                if(cr.update(uri,v,null,null)!=1)throw new IOException();
            }catch(IOException|RuntimeException e){cr.delete(uri,null,null);throw e;}
        }else{
            File folderDir=new File(Environment.getExternalStoragePublicDirectory(folder),"Clipora");
            folderDir.mkdirs();File dest=new File(folderDir,src.getName());
            if(dest.exists())dest=new File(folderDir,System.currentTimeMillis()+"-"+src.getName());
            try{copy(src,new FileOutputStream(dest));}catch(IOException e){dest.delete();throw e;}
            MediaScannerConnection.scanFile(this,new String[]{dest.getPath()},new String[]{mime},null);
        }
    }
}


