package org.telegram.messenger;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Rect;
import android.graphics.RectF;

import java.io.File;
import java.io.FileOutputStream;

/** Telegyou: баннер своего профиля (копия на телефоне) и отрисовка баннеров. */
public class TelegyouProfileBanner {

    private static Bitmap cache;
    private static boolean loaded;
    private static final Paint PAINT = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
    private static final Paint SHADE = new Paint();
    private static final Rect SRC = new Rect();
    private static final RectF DST = new RectF();

    private static File file() {
        return new File(ApplicationLoader.applicationContext.getFilesDir(), "telegyou_banner.jpg");
    }

    public static synchronized Bitmap get() {
        if (!loaded) {
            loaded = true;
            try {
                if (file().exists()) {
                    cache = BitmapFactory.decodeFile(file().getAbsolutePath());
                }
            } catch (Throwable t) {
                FileLog.e(t);
            }
        }
        return cache;
    }

    public static synchronized boolean save(Bitmap b) {
        if (b == null) {
            return false;
        }
        try {
            File tmp = new File(file().getAbsolutePath() + ".tmp");
            try (FileOutputStream out = new FileOutputStream(tmp)) {
                b.compress(Bitmap.CompressFormat.JPEG, 90, out);
            }
            if (!tmp.renameTo(file())) {
                return false;
            }
            cache = b;
            loaded = true;
            return true;
        } catch (Throwable t) {
            FileLog.e(t);
            return false;
        }
    }

    public static synchronized void remove() {
        cache = null;
        loaded = true;
        try {
            file().delete();
        } catch (Throwable t) {
            FileLog.e(t);
        }
    }

    /** Рисует баннер в шапке профиля; fade 0..1 — насколько он уже скрыт под медиа. */
    public static void draw(Canvas canvas, int width, int height, float fade) {
        drawBitmap(canvas, get(), width, height, fade);
    }

    public static void drawBitmap(Canvas canvas, Bitmap b, int width, int height, float fade) {
        if (b == null || width <= 0 || height <= 0) {
            return;
        }
        int alpha = (int) (255 * Math.max(0f, Math.min(1f, 1f - fade)));
        if (alpha <= 0) {
            return;
        }
        float scale = Math.max(width / (float) b.getWidth(), height / (float) b.getHeight());
        int sw = Math.max(1, Math.min(b.getWidth(), Math.round(width / scale)));
        int sh = Math.max(1, Math.min(b.getHeight(), Math.round(height / scale)));
        int sx = (b.getWidth() - sw) / 2;
        int sy = (b.getHeight() - sh) / 2;
        SRC.set(sx, sy, sx + sw, sy + sh);
        DST.set(0, 0, width, height);
        PAINT.setAlpha(alpha);
        canvas.drawBitmap(b, SRC, DST, PAINT);
        // затемнение, чтобы имя и статус читались на любой картинке
        SHADE.setColor((int) (alpha * 0.34f) << 24);
        canvas.drawRect(DST, SHADE);
    }
}
