package org.telegram.messenger;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.util.LruCache;
import android.view.View;

import org.telegram.tgnet.ConnectionsManager;
import org.telegram.tgnet.TLRPC;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLDecoder;
import java.util.HashSet;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** Telegyou: баннеры на сервере, чтобы их видели другие пользователи мода. */
public class TelegyouBannerNet {

    private static final String SERVER = "https://telegyou-banners.worcoutapptmwww.workers.dev";
    private static final int MAX_UPLOAD = 380 * 1024;
    private static final int MAX_DOWNLOAD = 600 * 1024;

    private static class Entry {
        Bitmap bitmap;
        long until;
    }

    private static final LruCache<Long, Entry> CACHE = new LruCache<>(24);
    private static final HashSet<Long> LOADING = new HashSet<>();
    private static final ExecutorService NET = Executors.newFixedThreadPool(2);

    private static android.content.SharedPreferences prefs() {
        return ApplicationLoader.applicationContext.getSharedPreferences("telegyou_banner", 0);
    }

    public static boolean showOthers() {
        return prefs().getBoolean("others", true);
    }

    public static void setShowOthers(boolean v) {
        prefs().edit().putBoolean("others", v).apply();
    }

    public static boolean published(int account) {
        return prefs().getBoolean("pub_" + UserConfig.getInstance(account).getClientUserId(), false);
    }

    private static void setPublished(long userId, boolean v) {
        prefs().edit().putBoolean("pub_" + userId, v).apply();
    }

    /** Вызывается из шапки профиля при каждой отрисовке. */
    public static void draw(View view, Canvas canvas, long userId, boolean self, int width, int height, float fade) {
        if (self) {
            TelegyouProfileBanner.draw(canvas, width, height, fade);
            return;
        }
        if (userId <= 0 || !showOthers()) {
            return;
        }
        Entry e = CACHE.get(userId);
        if (e == null || e.until < System.currentTimeMillis()) {
            load(view, userId);
        }
        if (e != null && e.bitmap != null) {
            TelegyouProfileBanner.drawBitmap(canvas, e.bitmap, width, height, fade);
        }
    }

    private static void load(final View view, final long userId) {
        if (!LOADING.add(userId)) {
            return;
        }
        final Entry old = CACHE.get(userId);
        NET.execute(() -> {
            final Entry e = new Entry();
            long ttl = 60 * 1000L;
            HttpURLConnection c = null;
            try {
                c = open("/b/" + userId, "GET");
                int code = c.getResponseCode();
                if (code == 200) {
                    byte[] data = read(c.getInputStream(), MAX_DOWNLOAD);
                    e.bitmap = decode(data);
                    ttl = 10 * 60 * 1000L;
                } else if (code == 404) {
                    ttl = 10 * 60 * 1000L;
                } else if (old != null) {
                    e.bitmap = old.bitmap;
                }
            } catch (Throwable t) {
                FileLog.e(t);
                if (old != null) {
                    e.bitmap = old.bitmap;
                }
            } finally {
                if (c != null) {
                    c.disconnect();
                }
            }
            e.until = System.currentTimeMillis() + ttl;
            AndroidUtilities.runOnUIThread(() -> {
                CACHE.put(userId, e);
                LOADING.remove(userId);
                view.invalidate();
            });
        });
    }

    private static Bitmap decode(byte[] data) {
        BitmapFactory.Options o = new BitmapFactory.Options();
        o.inJustDecodeBounds = true;
        BitmapFactory.decodeByteArray(data, 0, data.length, o);
        if (o.outWidth <= 0 || o.outHeight <= 0) {
            return null;
        }
        int sample = 1;
        while (o.outWidth / sample > 1600 || o.outHeight / sample > 1600) {
            sample *= 2;
        }
        o.inJustDecodeBounds = false;
        o.inSampleSize = sample;
        return BitmapFactory.decodeByteArray(data, 0, data.length, o);
    }

    private static HttpURLConnection open(String path, String method) throws Exception {
        HttpURLConnection c = (HttpURLConnection) new URL(SERVER + path).openConnection();
        c.setRequestMethod(method);
        c.setConnectTimeout(10000);
        c.setReadTimeout(20000);
        return c;
    }

    private static byte[] read(InputStream in, int max) throws Exception {
        try (InputStream s = in) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = s.read(buf)) > 0) {
                out.write(buf, 0, n);
                if (out.size() > max) {
                    throw new IllegalStateException("too big");
                }
            }
            return out.toByteArray();
        }
    }

    /** done получает null при успехе или текст ошибки. Вызывать с UI-потока. */
    public static void publish(int account, Utilities.Callback<String> done) {
        final Bitmap banner = TelegyouProfileBanner.get();
        if (banner == null) {
            done.run("Сначала выбери фото");
            return;
        }
        send(account, banner, done);
    }

    public static void unpublish(int account, Utilities.Callback<String> done) {
        send(account, null, done);
    }

    private static void finish(Utilities.Callback<String> done, String error) {
        AndroidUtilities.runOnUIThread(() -> done.run(error));
    }

    private static void send(final int account, final Bitmap banner, final Utilities.Callback<String> done) {
        final long self = UserConfig.getInstance(account).getClientUserId();
        NET.execute(() -> {
            String name = null;
            HttpURLConnection c = null;
            try {
                c = open("/bot", "GET");
                if (c.getResponseCode() == 200) {
                    name = new String(read(c.getInputStream(), 200), "UTF-8").trim().replace("@", "");
                }
            } catch (Throwable t) {
                FileLog.e(t);
                finish(done, "Нет связи с сервером");
                return;
            } finally {
                if (c != null) {
                    c.disconnect();
                }
            }
            if (name == null || !name.matches("[A-Za-z0-9_]{4,32}")) {
                finish(done, "Сервер баннеров ещё не настроен");
                return;
            }
            final String bot = name;
            AndroidUtilities.runOnUIThread(() -> MessagesController.getInstance(account).getUserNameResolver().resolve(bot, peerId -> {
                MessagesController mc = MessagesController.getInstance(account);
                TLRPC.User user = peerId == null || peerId <= 0 ? null : mc.getUser(peerId);
                if (user == null || !user.bot) {
                    done.run("Бот сервера не найден");
                    return;
                }
                TLRPC.TL_messages_requestMainWebView req = new TLRPC.TL_messages_requestMainWebView();
                req.peer = mc.getInputPeer(user.id);
                req.bot = mc.getInputUser(user);
                req.platform = "android";
                ConnectionsManager.getInstance(account).sendRequest(req, (response, error) -> {
                    if (!(response instanceof TLRPC.TL_webViewResultUrl)) {
                        FileLog.d("telegyou banner: " + (error == null ? "?" : error.text));
                        finish(done, "Бот сервера ещё не настроен");
                        return;
                    }
                    final String url = ((TLRPC.TL_webViewResultUrl) response).url;
                    NET.execute(() -> upload(self, url, banner, done));
                });
            }));
        });
    }

    private static void upload(long self, String url, Bitmap banner, Utilities.Callback<String> done) {
        HttpURLConnection c = null;
        try {
            int a = url.indexOf("tgWebAppData=");
            if (a < 0) {
                finish(done, "Telegram не выдал подпись");
                return;
            }
            a += "tgWebAppData=".length();
            int b = url.indexOf('&', a);
            String initData = URLDecoder.decode(b < 0 ? url.substring(a) : url.substring(a, b), "UTF-8");
            c = open("/me", banner == null ? "DELETE" : "POST");
            c.setRequestProperty("x-init-data", initData);
            if (banner != null) {
                byte[] data = pack(banner);
                c.setDoOutput(true);
                c.setRequestProperty("content-type", "image/jpeg");
                c.setFixedLengthStreamingMode(data.length);
                try (OutputStream out = c.getOutputStream()) {
                    out.write(data);
                }
            }
            int code = c.getResponseCode();
            if (code == 200) {
                setPublished(self, banner != null);
                finish(done, null);
            } else if (code == 401 || code == 503) {
                finish(done, "Сервер баннеров ещё не настроен");
            } else {
                finish(done, "Сервер не принял баннер");
            }
        } catch (Throwable t) {
            FileLog.e(t);
            finish(done, "Нет связи с сервером");
        } finally {
            if (c != null) {
                c.disconnect();
            }
        }
    }

    /** Уменьшает картинку, пока JPEG не влезет в лимит сервера. */
    private static byte[] pack(Bitmap b) {
        int width = Math.min(1280, b.getWidth());
        int quality = 85;
        while (true) {
            int height = Math.max(1, Math.round(b.getHeight() * (width / (float) b.getWidth())));
            Bitmap s = Bitmap.createScaledBitmap(b, width, height, true);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            s.compress(Bitmap.CompressFormat.JPEG, quality, out);
            if (out.size() <= MAX_UPLOAD || width <= 320) {
                return out.toByteArray();
            }
            width = width * 4 / 5;
            quality = Math.max(60, quality - 5);
        }
    }
}
