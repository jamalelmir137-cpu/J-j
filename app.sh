#!/data/data/com.termux/files/usr/bin/bash
# Baut JJ.apk in Termux. Aufruf: bash app.sh 100.x.x.x
set -e
IP=${1:?Adresse fehlt, z. B. bash app.sh 100.110.137.68}
pkg install -y openjdk-26 aapt2 d8 apksigner zip unzip curl python
D=~/storage/downloads
if [ ! -f ~/android.jar ]; then
  curl -fLo ~/p.zip https://dl.google.com/android/repository/platform-33_r02.zip
  unzip -p ~/p.zip '*/android.jar' > ~/android.jar
  rm ~/p.zip
fi
rm -rf ~/jjapp; mkdir -p ~/jjapp/res/drawable ~/jjapp/cls; cd ~/jjapp
python - <<PY
import base64,re
s=open("$HOME/storage/downloads/jj.py",encoding="utf-8").read()
open("res/drawable/icon.jpg","wb").write(base64.b64decode(re.search(r'IMG = "([^"]+)"',s)[1]))
PY
cat > AndroidManifest.xml <<X
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="de.jj.app" android:versionCode="1" android:versionName="1.0">
<uses-sdk android:minSdkVersion="24" android:targetSdkVersion="33"/>
<uses-permission android:name="android.permission.INTERNET"/>
<application android:label="Jasmine&amp;Jamal" android:icon="@drawable/icon" android:usesCleartextTraffic="true">
<activity android:name=".Main" android:exported="true" android:theme="@android:style/Theme.DeviceDefault.Light.NoActionBar" android:windowSoftInputMode="adjustResize">
<intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
</activity></application></manifest>
X
cat > Main.java <<X
package de.jj.app;
import android.app.*;
import android.content.*;
import android.net.Uri;
import android.os.Bundle;
import android.provider.MediaStore;
import android.webkit.*;
import android.widget.*;
public class Main extends Activity {
  ValueCallback<Uri[]> cb;
  public void onCreate(Bundle b) {
    super.onCreate(b);
    WebView w = new WebView(this);
    w.getSettings().setJavaScriptEnabled(true);
    w.setWebViewClient(new WebViewClient() {
      public void onReceivedHttpAuthRequest(WebView v, final HttpAuthHandler h, String host, String realm) {
        final EditText n = new EditText(Main.this), p = new EditText(Main.this);
        n.setHint("Name");
        p.setHint("Passwort");
        p.setInputType(129);
        LinearLayout l = new LinearLayout(Main.this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.addView(n);
        l.addView(p);
        new AlertDialog.Builder(Main.this).setTitle("Anmelden").setView(l).setCancelable(false)
          .setPositiveButton("OK", (d, i) -> h.proceed(n.getText().toString().trim(), p.getText().toString())).show();
      }
    });
    w.setWebChromeClient(new WebChromeClient() {
      public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> c, FileChooserParams f) {
        if (cb != null) cb.onReceiveValue(null);
        cb = c;
        Intent i = f.createIntent();
        if (f.isCaptureEnabled()) i = new Intent(MediaStore.Audio.Media.RECORD_SOUND_ACTION);
        try { startActivityForResult(i, 1); }
        catch (ActivityNotFoundException e) { startActivityForResult(f.createIntent(), 1); }
        return true;
      }
    });
    setContentView(w);
    w.loadUrl("http://$IP:8000");
  }
  protected void onActivityResult(int q, int r, Intent d) {
    if (cb == null) return;
    cb.onReceiveValue(r == RESULT_OK && d != null && d.getData() != null ? new Uri[]{d.getData()} : null);
    cb = null;
  }
}
X
aapt2 compile --dir res -o res.zip
aapt2 link -I ~/android.jar --manifest AndroidManifest.xml -o app.apk res.zip
javac --release 8 -cp ~/android.jar -d cls Main.java
d8 --min-api 24 --lib ~/android.jar --output . $(find cls -name '*.class')
zip -q app.apk classes.dex
[ -f ~/jj.keystore ] || keytool -genkeypair -keystore ~/jj.keystore -storepass android -keypass android -alias jj -keyalg RSA -validity 10000 -dname CN=JJ
apksigner sign --ks ~/jj.keystore --ks-pass pass:android --out $D/JJ.apk app.apk
echo "Fertig: JJ.apk liegt in deinen Downloads"
