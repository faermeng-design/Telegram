#!/bin/bash
# Telegyou: новая страница настроек (шапка с иконкой, тёмный лист, плитки, подстраницы) + свой бейдж.
# Запускать ПОСЛЕДНИМ (имя zz-zzzzzstyle). Делает две вещи:
#   1) добавляет в BadgeManager выбор/редактирование своего бейджа (локально на устройстве);
#   2) заменяет страницу настроек Telegyou целиком и добавляет подстраницы и иконку.
UI="TMessagesProj/src/main/java/org/telegram/ui"
mkdir -p "$UI"

python3 - <<'PY'
import os, re
p = "TMessagesProj/src/main/java/org/telegram/messenger/BadgeManager.java"
if not os.path.exists(p):
    print("WARNING zz-zzzzzstyle: BadgeManager.java не найден (нужен zz-owner.sh), бейдж не подключён")
    raise SystemExit(0)
s = open(p, encoding="ascii", errors="replace").read()
if "ownOverride" in s:
    print("zz-zzzzzstyle: BadgeManager уже готов")
    raise SystemExit(0)

s, n1 = re.subn(r"icons\.get\(badge\)", "iconFor(badge)", s)
s, n2 = re.subn(r"labels\.get\(badge\)", "labelFor(badge)", s)
if "return users.get(userId);" in s:
    s = s.replace("return users.get(userId);", "return ownOverride(userId, users.get(userId));", 1)
else:
    print("WARNING zz-zzzzzstyle: badgeOf не найден, свой бейдж работать не будет")

methods = """
    private static final String OWN_CUSTOM = "telegyou_own_custom";

    private static String iconFor(String badge) {
        try {
            if (OWN_CUSTOM.equals(badge)) {
                return prefs().getString("own_icon", "");
            }
        } catch (Throwable ignored) {
        }
        return icons.get(badge);
    }

    private static String labelFor(String badge) {
        try {
            if (OWN_CUSTOM.equals(badge)) {
                String l = prefs().getString("own_label", "");
                return l.length() == 0 ? "badge" : l;
            }
        } catch (Throwable ignored) {
        }
        return labels.get(badge);
    }

    private static String ownOverride(long userId, String server) {
        try {
            long me = UserConfig.getInstance(UserConfig.selectedAccount).getClientUserId();
            if (me == 0 || userId != me) {
                return server;
            }
            SharedPreferences p = prefs();
            int mode = p.getInt("own_mode", 0);
            if (mode == 1) {
                String k = p.getString("own_key", "");
                if (k.length() > 0 && icons.containsKey(k)) {
                    return k;
                }
            } else if (mode == 2) {
                if (p.getString("own_icon", "").length() > 0) {
                    return OWN_CUSTOM;
                }
            } else if (mode == 3) {
                return null;
            } else if (mode == 4) {
                String bn = p.getString("own_bundled", "");
                if (bn.length() > 0 && bundledRes(bn) != 0) {
                    return injectBundled(bn);
                }
            }
        } catch (Throwable ignored) {
        }
        return server;
    }

    private static void ownChanged() {
        try {
            NotificationCenter.getInstance(UserConfig.selectedAccount).postNotificationName(NotificationCenter.mainUserInfoChanged);
        } catch (Throwable ignored) {
        }
    }

    public static String serverBadgeOf(long userId) {
        try {
            ensureLoaded();
            return users.get(userId);
        } catch (Throwable t) {
            return null;
        }
    }

    public static String[] availableKeys() {
        try {
            ensureLoaded();
            java.util.ArrayList<String> k = new java.util.ArrayList<>(icons.keySet());
            java.util.Collections.sort(k);
            return k.toArray(new String[0]);
        } catch (Throwable t) {
            return new String[0];
        }
    }

    public static int ownMode() {
        try {
            return prefs().getInt("own_mode", 0);
        } catch (Throwable t) {
            return 0;
        }
    }

    public static String ownKey() {
        try {
            return prefs().getString("own_key", "");
        } catch (Throwable t) {
            return "";
        }
    }

    public static String ownIcon() {
        try {
            return prefs().getString("own_icon", "");
        } catch (Throwable t) {
            return "";
        }
    }

    public static String ownLabel() {
        try {
            return prefs().getString("own_label", "");
        } catch (Throwable t) {
            return "";
        }
    }

    public static void setOwnMode(int mode) {
        try {
            prefs().edit().putInt("own_mode", mode).apply();
        } catch (Throwable ignored) {
        }
        ownChanged();
    }

    public static void setOwnServer() {
        setOwnMode(0);
    }

    public static void setOwnNone() {
        setOwnMode(3);
    }

    public static void setOwnExisting(String key) {
        try {
            prefs().edit().putString("own_key", key).putInt("own_mode", 1).apply();
        } catch (Throwable ignored) {
        }
        ownChanged();
    }

    public static void setOwnCustom(String icon, String label) {
        try {
            prefs().edit().putString("own_icon", icon).putString("own_label", label).putInt("own_mode", 2).apply();
        } catch (Throwable ignored) {
        }
        ownChanged();
    }

    public static String[] bundledNames() {
        return new String[]{"seal_black", "seal_white", "seal_gray", "seal_violet", "seal_pink"};
    }

    public static int bundledRes(String n) {
        if ("seal_black".equals(n)) {
            return R.drawable.telegyou_badge_seal_black;
        } else if ("seal_white".equals(n)) {
            return R.drawable.telegyou_badge_seal_white;
        } else if ("seal_gray".equals(n)) {
            return R.drawable.telegyou_badge_seal_gray;
        } else if ("seal_violet".equals(n)) {
            return R.drawable.telegyou_badge_seal_violet;
        } else if ("seal_pink".equals(n)) {
            return R.drawable.telegyou_badge_seal_pink;
        }
        return 0;
    }

    public static String ownBundled() {
        try {
            return prefs().getString("own_bundled", "");
        } catch (Throwable t) {
            return "";
        }
    }

    private static void copyBundled(String name, String key) {
        try {
            java.io.InputStream in = ApplicationLoader.applicationContext.getResources().openRawResource(bundledRes(name));
            FileOutputStream out = new FileOutputStream(imageFile(key));
            byte[] buf = new byte[4096];
            int r;
            while ((r = in.read(buf)) > 0) {
                out.write(buf, 0, r);
            }
            out.close();
            in.close();
            synchronized (bitmaps) {
                bitmaps.remove(key);
            }
        } catch (Throwable ignored) {
        }
    }

    private static String injectBundled(String name) {
        String key = "tgy_" + name;
        if (!icons.containsKey(key)) {
            Map<String, String> a = new HashMap<>(icons);
            a.put(key, "\\u2708");
            icons = a;
            Map<String, String> b = new HashMap<>(labels);
            b.put(key, "Telegyou");
            labels = b;
            Map<String, String> c = new HashMap<>(images);
            c.put(key, "local:");
            images = c;
        }
        if (!imageFile(key).exists()) {
            copyBundled(name, key);
        }
        return key;
    }

    public static void setOwnBundled(String name) {
        try {
            prefs().edit().putString("own_bundled", name).putInt("own_mode", 4).apply();
        } catch (Throwable ignored) {
        }
        ownChanged();
    }
"""
old_dl = "if (download(BASE_URL + e.getValue(), imageFile(e.getKey()))) {"
if old_dl in s:
    s = s.replace(old_dl, "if (!e.getValue().startsWith(\"local:\") && download(BASE_URL + e.getValue(), imageFile(e.getKey()))) {", 1)
i = s.rstrip().rfind("}")
s = s[:i] + methods + "}\n"
open(p, "w", encoding="ascii").write(s)
print("zz-zzzzzstyle: BadgeManager дополнен (свой бейдж), замен значка/названия:", n1, n2)
PY

cat > "$UI/TgyUi.java" <<'JAVA'
package org.telegram.ui;

import android.animation.ValueAnimator;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.res.ColorStateList;
import android.widget.ImageView;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.BitmapShader;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Outline;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.net.Uri;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.HapticFeedbackConstants;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewOutlineProvider;
import android.view.animation.LinearInterpolator;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import org.telegram.messenger.AndroidUtilities;
import org.telegram.messenger.BadgeManager;
import org.telegram.messenger.GhostMode;
import org.telegram.messenger.R;
import org.telegram.messenger.TelegyouArchive;
import org.telegram.messenger.TelegyouStyle;
import org.telegram.ui.ActionBar.AlertDialog;

import java.util.ArrayList;

/** Telegyou: shared look (dark / glass), helpers and small views for all Telegyou pages. */
final class TgyUi {

    private TgyUi() {
    }

    static final int WHITE = 0xFFFFFFFF;
    static final int CARD_DARK = 0xFF1F1F1F;
    static final int MATCH = ViewGroup.LayoutParams.MATCH_PARENT;
    static final int WRAP = ViewGroup.LayoutParams.WRAP_CONTENT;

    static final int[] ACCENTS = {0xFF9B5CFF, 0xFF2DD4BF, 0xFF38BDF8, 0xFFFB923C, 0xFFA3E635, 0xFFFB7185, 0xFFFACC15, 0xFF94A3B8, 0xFFF5F5F7};
    static final String[] ACCENT_NAMES = {"Ультрафиолет", "Мята", "Океан", "Закат", "Лайм", "Роза", "Золото", "Графит", "Белый"};

    /** key, title, icon (order matters: online, typing, read, stories) */
    static final String[][] GHOST = {
            {"no_online", "Скрывать статус онлайна", ""},
            {"no_typing", "Скрывать «печатает»", ""},
            {"no_read", "Не читать сообщения", ""},
            {"no_stories", "Скрывать просмотр историй", ""},
    };

    static boolean glass = false;
    static boolean haptic = true;
    static boolean orbsMove = true;
    static int accent = ACCENTS[0];
    private static Bitmap logo;

    interface Toggle {
        void onChange(boolean value);
    }

    interface Pick {
        void on(int index);
    }

    // ------------------------------------------------------------ prefs / state

    static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("telegyou_ui", Context.MODE_PRIVATE);
    }

    static void load(Context c) {
        GhostMode.init(c.getApplicationContext());
        SharedPreferences p = prefs(c);
        glass = p.getBoolean("glass", false);
        accent = p.getInt("accent", ACCENTS[0]);
        haptic = p.getBoolean("haptic", true);
        orbsMove = p.getBoolean("orbs", true);
        ensureGhost(c);
    }

    static void saveBool(Context c, String key, boolean v) {
        prefs(c).edit().putBoolean(key, v).apply();
    }

    static void saveAccent(Context c, int color) {
        accent = color;
        prefs(c).edit().putInt("accent", color).apply();
    }

    static void ensureGhost(Context c) {
        SharedPreferences p = prefs(c);
        if (p.getBoolean("ghost_init", false)) {
            return;
        }
        boolean any = false;
        for (int i = 0; i < GHOST.length; i++) {
            if (GhostMode.get(GHOST[i][0])) {
                any = true;
            }
        }
        SharedPreferences.Editor e = p.edit();
        e.putBoolean("ghost_master", any);
        for (int i = 0; i < GHOST.length; i++) {
            e.putBoolean("sel_" + GHOST[i][0], any ? GhostMode.get(GHOST[i][0]) : true);
        }
        e.putBoolean("ghost_init", true);
        e.apply();
    }

    static boolean ghostMaster(Context c) {
        return prefs(c).getBoolean("ghost_master", false);
    }

    static boolean ghostSel(Context c, String key) {
        return prefs(c).getBoolean("sel_" + key, true);
    }

    static void applyGhost(Context c) {
        boolean m = ghostMaster(c);
        for (int i = 0; i < GHOST.length; i++) {
            GhostMode.set(GHOST[i][0], m && ghostSel(c, GHOST[i][0]));
        }
    }

    static void setGhostMaster(Context c, boolean v) {
        saveBool(c, "ghost_master", v);
        applyGhost(c);
    }

    static void setGhostSel(Context c, String key, boolean v) {
        saveBool(c, "sel_" + key, v);
        applyGhost(c);
    }

    static void applyPreset(Context c, boolean online, boolean typing, boolean stories, boolean read, boolean keep, boolean burn) {
        boolean[] g = {online, typing, read, stories};
        boolean any = online || typing || stories || read;
        SharedPreferences.Editor e = prefs(c).edit();
        e.putBoolean("ghost_master", any);
        if (any) {
            for (int i = 0; i < GHOST.length; i++) {
                e.putBoolean("sel_" + GHOST[i][0], g[i]);
            }
        }
        e.apply();
        applyGhost(c);
        GhostMode.set("keep_deleted", keep);
        GhostMode.set("keep_burn", burn);
    }

    static int enabledCount() {
        int n = 0;
        for (int i = 0; i < GHOST.length; i++) {
            if (GhostMode.get(GHOST[i][0])) {
                n++;
            }
        }
        if (GhostMode.get("keep_deleted")) {
            n++;
        }
        if (GhostMode.get("keep_burn")) {
            n++;
        }
        return n;
    }

    // ------------------------------------------------------------ colors

    static int pageBg() {
        return glass ? 0xFFF4F1FA : 0xFF000000;
    }

    static int sheetBg() {
        return glass ? 0xF2F4F1FA : 0xFF121212;
    }

    static int muted() {
        return glass ? 0xFF6E6889 : 0xFF9A9A9A;
    }

    /** main text color: white on dark, near-black on the light glass background */
    static int fg() {
        return glass ? 0xFF1C1C1E : WHITE;
    }

    /** accent that stays visible on the current background (white accent -> dark ink on glass) */
    static int ink() {
        return glass && lightAccent() ? 0xFF1C1C1E : accent;
    }

    static int onInk() {
        return glass && lightAccent() ? WHITE : onAccent();
    }

    static <T extends TextView> T fixed(T t) {
        t.setTag(null);
        return t;
    }

    static GradientDrawable ring(int fill, float radiusDp, int stroke, float widthDp) {
        GradientDrawable g = new GradientDrawable();
        g.setColor(fill);
        g.setCornerRadius(dp(radiusDp));
        if (stroke != 0) {
            g.setStroke(Math.max(1, dp(widthDp)), stroke);
        }
        return g;
    }

    static boolean lightAccent() {
        int r = (accent >> 16) & 255, g = (accent >> 8) & 255, b = accent & 255;
        return (r * 299 + g * 587 + b * 114) / 1000 > 200;
    }

    static int onAccent() {
        return lightAccent() ? 0xFF1C1C1E : WHITE;
    }

    static int accentSoft() {
        if (glass) {
            return lightAccent() ? 0xFF4B4666 : mix(accent, 0xFF000000, 0.28f);
        }
        return mix(accent, WHITE, 0.55f);
    }

    static int dp(float v) {
        return AndroidUtilities.dp(v);
    }

    static int mix(int a, int b, float t) {
        int aa = (int) (((a >>> 24) & 255) * (1f - t) + ((b >>> 24) & 255) * t);
        int rr = (int) (((a >>> 16) & 255) * (1f - t) + ((b >>> 16) & 255) * t);
        int gg = (int) (((a >>> 8) & 255) * (1f - t) + ((b >>> 8) & 255) * t);
        int bb = (int) ((a & 255) * (1f - t) + (b & 255) * t);
        return (aa << 24) | (rr << 16) | (gg << 8) | bb;
    }

    static Bitmap logo(Context c) {
        if (logo == null) {
            try {
                logo = BitmapFactory.decodeResource(c.getResources(), R.drawable.telegyou_hero_icon);
            } catch (Throwable ignored) {
            }
        }
        return logo;
    }

    // ------------------------------------------------------------ small helpers

    static LinearLayout.LayoutParams lin(int w, int h) {
        return new LinearLayout.LayoutParams(w, h);
    }

    static LinearLayout.LayoutParams linM(int w, int h, float l, float t, float r, float b) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(w, h);
        p.setMargins(dp(l), dp(t), dp(r), dp(b));
        return p;
    }

    static LinearLayout.LayoutParams linWeight(float weight, float leftDp) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(0, WRAP, weight);
        p.leftMargin = dp(leftDp);
        return p;
    }

    static TextView text(Context c, String s, float sp, int color, boolean bold) {
        TextView t = new TextView(c);
        t.setText(s);
        t.setTextSize(sp);
        t.setTextColor(color);
        if (color == WHITE) {
            t.setTag("fg");
        } else if (color == muted()) {
            t.setTag("muted");
        }
        if (bold) {
            t.setTypeface(Typeface.DEFAULT_BOLD);
        }
        return t;
    }

    static GradientDrawable rounded(int fill, float radiusDp, int stroke) {
        GradientDrawable g = new GradientDrawable();
        g.setColor(fill);
        g.setCornerRadius(dp(radiusDp));
        if (stroke != 0) {
            g.setStroke(Math.max(1, dp(1)), stroke);
        }
        return g;
    }

    static RippleDrawable rowRipple() {
        return new RippleDrawable(ColorStateList.valueOf(glass ? 0x22000000 : 0x33FFFFFF), null, new ColorDrawable(0xFFFFFFFF));
    }

    static void tick(View v) {
        if (!haptic) {
            return;
        }
        try {
            v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP);
        } catch (Throwable ignored) {
        }
    }

    static void toast(Context c, String s) {
        Toast.makeText(c, s, Toast.LENGTH_SHORT).show();
    }

    static void copy(Context c, String s, String msg) {
        try {
            ClipboardManager cm = (ClipboardManager) c.getSystemService(Context.CLIPBOARD_SERVICE);
            cm.setPrimaryClip(ClipData.newPlainText("telegyou", s));
            toast(c, msg);
        } catch (Throwable ignored) {
        }
    }

    static void shareText(Context c, String s) {
        try {
            Intent i = new Intent(Intent.ACTION_SEND);
            i.setType("text/plain");
            i.putExtra(Intent.EXTRA_TEXT, s);
            Intent chooser = Intent.createChooser(i, "Поделиться");
            chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(chooser);
        } catch (Throwable ignored) {
        }
    }

    static void openUrl(Context c, String url) {
        try {
            Intent i = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            c.startActivity(i);
        } catch (Throwable ignored) {
        }
    }

    static void confirm(Context c, String title, String msg, String yes, final Runnable action) {
        AlertDialog.Builder b = new AlertDialog.Builder(c);
        b.setTitle(title);
        b.setMessage(msg);
        b.setPositiveButton(yes, (dlg, which) -> action.run());
        b.setNegativeButton("Отмена", null);
        b.show();
    }

    static void invalidateTree(View v) {
        v.invalidate();
        if (v instanceof TextView && v.getTag() != null) {
            Object tg = v.getTag();
            if ("fg".equals(tg)) {
                ((TextView) v).setTextColor(fg());
            } else if ("muted".equals(tg)) {
                ((TextView) v).setTextColor(muted());
            } else if ("soft".equals(tg)) {
                ((TextView) v).setTextColor(accentSoft());
            }
        }
        if (v instanceof ViewGroup) {
            ViewGroup g = (ViewGroup) v;
            for (int i = 0; i < g.getChildCount(); i++) {
                invalidateTree(g.getChildAt(i));
            }
        }
    }

    // ------------------------------------------------------------ texts about state

    static String archiveName() {
        try {
            String[] n = TelegyouArchive.modeNames();
            int m = TelegyouArchive.mode();
            return n[Math.max(0, Math.min(m, n.length - 1))];
        } catch (Throwable t) {
            return "";
        }
    }

    static String styleDescription() {
        try {
            return "Пометка " + TelegyouStyle.labelName() + " · затемнение " + TelegyouStyle.dimName();
        } catch (Throwable t) {
            return "";
        }
    }

    static String summary() {
        StringBuilder sb = new StringBuilder("Telegyou\n");
        for (int i = 0; i < GHOST.length; i++) {
            sb.append(GHOST[i][1]).append(": ").append(GhostMode.get(GHOST[i][0]) ? "вкл" : "выкл").append('\n');
        }
        sb.append("Сохранять удалённое: ").append(GhostMode.get("keep_deleted") ? "вкл" : "выкл").append('\n');
        sb.append("Сгорающие не исчезают: ").append(GhostMode.get("keep_burn") ? "вкл" : "выкл").append('\n');
        sb.append("Архив: ").append(archiveName()).append('\n');
        sb.append(styleDescription());
        return sb.toString();
    }

    /** Code format: TGY1-<online><typing><read><stories><keep><burn>-<archive>-<label>-<dim> */
    static String makeCode() {
        StringBuilder sb = new StringBuilder("TGY1-");
        for (int i = 0; i < GHOST.length; i++) {
            sb.append(GhostMode.get(GHOST[i][0]) ? '1' : '0');
        }
        sb.append(GhostMode.get("keep_deleted") ? '1' : '0');
        sb.append(GhostMode.get("keep_burn") ? '1' : '0');
        sb.append('-').append(TelegyouArchive.mode());
        sb.append('-').append(TelegyouStyle.labelStyle());
        sb.append('-').append(TelegyouStyle.dimPercent());
        return sb.toString();
    }

    static boolean applyCode(Context c, String code) {
        try {
            String[] p = code.trim().split("-");
            if (p.length != 5 || !"TGY1".equals(p[0]) || p[1].length() != GHOST.length + 2) {
                return false;
            }
            boolean[] b = new boolean[p[1].length()];
            for (int i = 0; i < b.length; i++) {
                char ch = p[1].charAt(i);
                if (ch != '0' && ch != '1') {
                    return false;
                }
                b[i] = ch == '1';
            }
            int mode = Integer.parseInt(p[2]);
            int label = Integer.parseInt(p[3]);
            int dim = Integer.parseInt(p[4]);
            if (mode < 0 || mode >= TelegyouArchive.modeNames().length
                    || label < 0 || label >= TelegyouStyle.labelNames().length || dim < 10 || dim > 100) {
                return false;
            }
            applyPreset(c, b[0], b[1], b[3], b[2], b[4], b[5]);
            TelegyouArchive.setMode(mode);
            TelegyouStyle.setLabelStyle(label);
            TelegyouStyle.setDimPercent(dim);
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    static void resetAll(Context c) {
        applyPreset(c, false, false, false, false, false, false);
        TelegyouArchive.setMode(0);
        TelegyouStyle.setLabelStyle(1);
        TelegyouStyle.setDimPercent(100);
        BadgeManager.setOwnServer();
    }

    // ------------------------------------------------------------ background orbs (glass style)

    static class OrbsView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private Shader orb1;
        private Shader orb2;
        private Shader orb3;
        private float phase;
        private ValueAnimator anim;

        OrbsView(Context c) {
            super(c);
        }

        void setMoving(boolean moving) {
            if (anim != null) {
                anim.cancel();
                anim = null;
            }
            if (moving && glass && isAttachedToWindow()) {
                anim = ValueAnimator.ofFloat(0f, 1f);
                anim.setDuration(14000);
                anim.setRepeatCount(ValueAnimator.INFINITE);
                anim.setInterpolator(new LinearInterpolator());
                anim.addUpdateListener(a -> {
                    phase = (Float) a.getAnimatedValue();
                    invalidate();
                });
                anim.start();
            } else {
                invalidate();
            }
        }

        private int builtFor;

        private void buildOrbs(int w, int h) {
            builtFor = accent;
            int base = lightAccent() ? 0xFFC9BDF5 : accent;
            int c = base & 0x00FFFFFF;
            float r = Math.max(w, h) * 0.62f;
            orb1 = new RadialGradient(w * 0.15f, h * 0.18f, r, new int[]{0x88000000 | c, c}, null, Shader.TileMode.CLAMP);
            orb2 = new RadialGradient(w * 0.95f, h * 0.48f, r * 0.9f, new int[]{0x66000000 | c, c}, null, Shader.TileMode.CLAMP);
            orb3 = new RadialGradient(w * 0.3f, h * 0.95f, r, new int[]{0x70000000 | c, c}, null, Shader.TileMode.CLAMP);
        }

        @Override
        protected void onSizeChanged(int w, int h, int ow, int oh) {
            buildOrbs(w, h);
        }

        @Override
        protected void onAttachedToWindow() {
            super.onAttachedToWindow();
            setMoving(orbsMove);
        }

        @Override
        protected void onDetachedFromWindow() {
            super.onDetachedFromWindow();
            if (anim != null) {
                anim.cancel();
                anim = null;
            }
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth();
            int h = getHeight();
            paint.setShader(null);
            paint.setColor(pageBg());
            canvas.drawRect(0, 0, w, h, paint);
            if (!glass) {
                return;
            }
            if (orb1 == null || builtFor != accent) {
                buildOrbs(w, h);
            }
            double a = phase * 2 * Math.PI;
            float dx = (float) Math.sin(a) * dp(28);
            float dy = (float) Math.cos(a) * dp(22);
            drawOrb(canvas, orb1, dx, dy, w, h);
            drawOrb(canvas, orb2, -dy, dx, w, h);
            drawOrb(canvas, orb3, dy, -dx, w, h);
            paint.setShader(null);
        }

        private void drawOrb(Canvas canvas, Shader s, float dx, float dy, int w, int h) {
            canvas.save();
            canvas.translate(dx, dy);
            paint.setShader(s);
            canvas.drawRect(-dp(60), -dp(60), w + dp(60), h + dp(60), paint);
            canvas.restore();
        }
    }

    // ------------------------------------------------------------ card (dark or glass)

    static class GlassCard extends LinearLayout {
        private final Paint fill = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint sheen = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint rim = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint dot = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final RectF rect = new RectF();
        private final float radius;
        boolean dots;
        private Shader bodyShader;
        private Shader sheenShader;

        GlassCard(Context c, float radiusDp) {
            super(c);
            radius = dp(radiusDp);
            setOrientation(LinearLayout.VERTICAL);
            setWillNotDraw(false);
            rim.setStyle(Paint.Style.STROKE);
            rim.setStrokeWidth(Math.max(1, dp(1)));
            rim.setColor(0x44FFFFFF);
            setOutlineProvider(new ViewOutlineProvider() {
                @Override
                public void getOutline(View view, Outline outline) {
                    outline.setRoundRect(0, 0, view.getWidth(), view.getHeight(), radius);
                }
            });
            setClipToOutline(true);
        }

        @Override
        protected void onSizeChanged(int w, int h, int ow, int oh) {
            bodyShader = new LinearGradient(0, 0, w, h, new int[]{0x30FFFFFF, 0x12FFFFFF, 0x0AFFFFFF}, null, Shader.TileMode.CLAMP);
            sheenShader = new LinearGradient(0, 0, 0, Math.min(h, dp(90)), 0x40FFFFFF, 0x00FFFFFF, Shader.TileMode.CLAMP);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth();
            int h = getHeight();
            rect.set(0, 0, w, h);
            if (glass) {
                fill.setShader(null);
                fill.setColor(0xE6FFFFFF);
                canvas.drawRoundRect(rect, radius, radius, fill);
                rim.setColor(0x336E6889);
                float half = rim.getStrokeWidth() / 2f;
                rect.set(half, half, w - half, h - half);
                canvas.drawRoundRect(rect, radius - half, radius - half, rim);
            } else {
                fill.setShader(null);
                fill.setColor(CARD_DARK);
                canvas.drawRoundRect(rect, radius, radius, fill);
            }
            if (dots) {
                float step = dp(9);
                float x0 = w * 0.45f;
                dot.setColor(ink());
                for (float x = x0; x < w; x += step) {
                    int a = (int) (150 * (x - x0) / (w - x0));
                    dot.setAlpha(Math.max(0, Math.min(255, a)));
                    for (float y = step / 2; y < h; y += step) {
                        canvas.drawCircle(x, y, dp(1.5f), dot);
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------ switch / check

    static class SwitchView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final RectF rect = new RectF();
        private float progress;
        private boolean checked;
        private ValueAnimator anim;

        SwitchView(Context c) {
            super(c);
        }

        boolean isChecked() {
            return checked;
        }

        void setChecked(boolean value, boolean animate) {
            checked = value;
            float target = value ? 1f : 0f;
            if (anim != null) {
                anim.cancel();
                anim = null;
            }
            if (!animate) {
                progress = target;
                invalidate();
                return;
            }
            anim = ValueAnimator.ofFloat(progress, target);
            anim.setDuration(200);
            anim.addUpdateListener(a -> {
                progress = (Float) a.getAnimatedValue();
                invalidate();
            });
            anim.start();
        }

        @Override
        protected void onMeasure(int widthSpec, int heightSpec) {
            setMeasuredDimension(dp(58), dp(38));
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth();
            int h = getHeight();
            float m = dp(3);
            float th = h - 2 * m;
            if (glass && progress > 0.01f) {
                paint.setColor(mix(0x00000000, (ink() & 0x00FFFFFF) | 0x33000000, progress));
                rect.set(0, 0, w, h);
                canvas.drawRoundRect(rect, h / 2f, h / 2f, paint);
            }
            paint.setColor(mix(glass ? 0x446E6889 : 0xFF3A3A3C, ink(), progress));
            rect.set(m, m, w - m, h - m);
            canvas.drawRoundRect(rect, th / 2f, th / 2f, paint);
            float pad = dp(3);
            float r = th / 2f - pad;
            float cx = m + pad + r + (w - 2 * m - 2 * pad - 2 * r) * progress;
            paint.setColor(mix(glass ? WHITE : 0xFFE5E5EA, onInk(), progress));
            canvas.drawCircle(cx, h / 2f, r, paint);
        }
    }

    static class CheckView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private boolean checked;

        CheckView(Context c) {
            super(c);
            paint.setStrokeWidth(dp(2.2f));
        }

        void setChecked(boolean v) {
            checked = v;
            invalidate();
        }

        boolean isChecked() {
            return checked;
        }

        @Override
        protected void onMeasure(int widthSpec, int heightSpec) {
            setMeasuredDimension(dp(30), dp(30));
        }

        @Override
        protected void onDraw(Canvas canvas) {
            float c = getWidth() / 2f;
            float r = c - dp(2);
            if (checked) {
                paint.setStyle(Paint.Style.FILL);
                paint.setColor(ink());
                canvas.drawCircle(c, c, r, paint);
                paint.setStyle(Paint.Style.STROKE);
                paint.setColor(onInk());
                canvas.drawLine(c - r * 0.42f, c + r * 0.02f, c - r * 0.1f, c + r * 0.34f, paint);
                canvas.drawLine(c - r * 0.1f, c + r * 0.34f, c + r * 0.46f, c - r * 0.3f, paint);
            } else {
                paint.setStyle(Paint.Style.STROKE);
                paint.setColor(glass ? 0x886E6889 : 0x66FFFFFF);
                canvas.drawCircle(c, c, r, paint);
            }
        }
    }

    // ------------------------------------------------------------ scalloped logo

    static class PlaneView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path path = new Path();

        PlaneView(Context c) {
            super(c);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            float s = Math.min(getWidth(), getHeight()) / 24f;
            paint.setStyle(Paint.Style.FILL);
            paint.setColor(0x26FFFFFF);
            canvas.drawCircle(getWidth() / 2f, getHeight() / 2f, Math.min(getWidth(), getHeight()) / 2f, paint);
            float o = (getWidth() - 24f * s) / 2f;
            float k = s * 0.6f;
            float x0 = getWidth() / 2f - 12f * k;
            float y0 = getHeight() / 2f - 12f * k;
            path.reset();
            path.moveTo(x0 + 21f * k, y0 + 3f * k);
            path.lineTo(x0 + 3f * k, y0 + 10.5f * k);
            path.lineTo(x0 + 10f * k, y0 + 13f * k);
            path.lineTo(x0 + 12.5f * k, y0 + 20f * k);
            path.close();
            path.moveTo(x0 + 10f * k, y0 + 13f * k);
            path.lineTo(x0 + 21f * k, y0 + 3f * k);
            paint.setStyle(Paint.Style.STROKE);
            paint.setStrokeWidth(dp(2));
            paint.setStrokeJoin(Paint.Join.ROUND);
            paint.setStrokeCap(Paint.Cap.ROUND);
            paint.setColor(WHITE);
            canvas.drawPath(path, paint);
        }
    }

    static class ScallopView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path path = new Path();
        private final boolean withLogo;
        private final int tint;
        private Shader shader;

        ScallopView(Context c, boolean withLogo, int tint) {
            super(c);
            this.withLogo = withLogo;
            this.tint = tint;
        }

        @Override
        protected void onSizeChanged(int w, int h, int ow, int oh) {
            path.reset();
            float cx = w / 2f;
            float cy = h / 2f;
            float r = Math.min(w, h) / 2f;
            int n = 14;
            int steps = 220;
            for (int i = 0; i <= steps; i++) {
                double a = 2 * Math.PI * i / steps;
                float rad = (float) (r * (0.93 + 0.07 * Math.cos(n * a)));
                float x = cx + (float) Math.cos(a) * rad;
                float y = cy + (float) Math.sin(a) * rad;
                if (i == 0) {
                    path.moveTo(x, y);
                } else {
                    path.lineTo(x, y);
                }
            }
            path.close();
            shader = null;
            if (withLogo && w > 0 && h > 0) {
                Bitmap src = logo(getContext());
                if (src != null) {
                    Bitmap scaled = Bitmap.createScaledBitmap(src, w, h, true);
                    shader = new BitmapShader(scaled, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP);
                }
            }
        }

        @Override
        protected void onDraw(Canvas canvas) {
            if (withLogo && shader != null) {
                paint.setShader(shader);
                paint.setColor(WHITE);
            } else {
                paint.setShader(null);
                paint.setColor(withLogo ? accent : tint);
            }
            canvas.drawPath(path, paint);
            paint.setShader(null);
        }
    }

    // ------------------------------------------------------------ header background (main page)

    static class HeaderBg extends LinearLayout {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);

        HeaderBg(Context c) {
            super(c);
            setWillNotDraw(false);
            setOrientation(LinearLayout.VERTICAL);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth();
            int h = getHeight();
            paint.setShader(new LinearGradient(0, 0, 0, h, lightAccent() ? mix(accent, 0xFF000000, 0.55f) : mix(accent, WHITE, 0.30f), lightAccent() ? mix(accent, 0xFF000000, 0.82f) : mix(accent, 0xFF000000, 0.12f), Shader.TileMode.CLAMP));
            canvas.drawRect(0, 0, w, h, paint);
            paint.setShader(new RadialGradient(w / 2f, h * 0.36f, w * 0.7f, new int[]{0x66FFFFFF, 0x00FFFFFF}, null, Shader.TileMode.CLAMP));
            canvas.drawRect(0, 0, w, h, paint);
            paint.setShader(null);
        }
    }

    // ------------------------------------------------------------ chips

    static class ChipGroup {
        HorizontalScrollView scroll;
        ArrayList<TextView> chips = new ArrayList<>();
        int selected = -1;

        void select(int index) {
            selected = index;
            refresh();
        }

        void refresh() {
            for (int i = 0; i < chips.size(); i++) {
                TextView t = chips.get(i);
                t.setTextColor(i == selected ? onInk() : fg());
                if (i == selected) {
                    t.setBackground(rounded(ink(), 16, 0));
                } else {
                    t.setBackground(rounded(glass ? 0x14000000 : 0xFF2C2C2E, 16, glass ? 0x33000000 : 0));
                }
            }
        }
    }

    static ChipGroup chipGroup(Context c, String[] names, int selected, final Pick pick) {
        final ChipGroup g = new ChipGroup();
        g.scroll = new HorizontalScrollView(c);
        g.scroll.setHorizontalScrollBarEnabled(false);
        g.scroll.setHorizontalFadingEdgeEnabled(true);
        g.scroll.setFadingEdgeLength(dp(22));
        g.scroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
        LinearLayout box = new LinearLayout(c);
        box.setOrientation(LinearLayout.HORIZONTAL);
        box.setPadding(dp(16), dp(4), dp(8), dp(4));
        for (int i = 0; i < names.length; i++) {
            final int idx = i;
            TextView t = fixed(text(c, names[i], 15, WHITE, true));
            t.setGravity(Gravity.CENTER);
            t.setPadding(dp(16), dp(11), dp(16), dp(11));
            t.setOnClickListener(v -> {
                tick(v);
                g.select(idx);
                pick.on(idx);
            });
            g.chips.add(t);
            box.addView(t, linM(WRAP, WRAP, 0, 0, 8, 0));
        }
        g.scroll.addView(box, new FrameLayout.LayoutParams(WRAP, WRAP));
        g.select(selected);
        return g;
    }

    // ------------------------------------------------------------ rows / cards

    static class Row {
        View view;
        SwitchView sw;
        CheckView check;
        TextView value;
        TextView sub;
        TextView title;
    }

    static GlassCard card(Context c) {
        GlassCard card = new GlassCard(c, 26);
        card.setPadding(0, dp(6), 0, dp(6));
        return card;
    }

    private static LinearLayout baseRow(Context c, String icon, String title, String sub, Row r) {
        LinearLayout row = new LinearLayout(c);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(dp(20), dp(18), dp(20), dp(18));
        row.setBackground(rowRipple());
        if (icon != null && icon.length() > 0) {
            TextView ic = fixed(text(c, icon, 22, 0xFFCFCFD4, false));
            ic.setGravity(Gravity.CENTER);
            row.addView(ic, linM(dp(32), WRAP, 0, 0, 16, 0));
        }
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        r.title = text(c, title, 18, WHITE, true);
        col.addView(r.title, lin(MATCH, WRAP));
        if (sub != null) {
            TextView s = text(c, sub, 14, muted(), false);
            s.setPadding(0, dp(3), 0, 0);
            col.addView(s, lin(MATCH, WRAP));
            r.sub = s;
        }
        row.addView(col, new LinearLayout.LayoutParams(0, WRAP, 1f));
        r.view = row;
        return row;
    }

    static Row toggleRow(Context c, String icon, String title, String sub, boolean checked, final Toggle cb) {
        final Row r = new Row();
        LinearLayout row = baseRow(c, icon, title, sub, r);
        r.sw = new SwitchView(c);
        r.sw.setChecked(checked, false);
        row.addView(r.sw, linM(WRAP, WRAP, 10, 0, 0, 0));
        row.setOnClickListener(v -> {
            boolean now = !r.sw.isChecked();
            r.sw.setChecked(now, true);
            tick(v);
            cb.onChange(now);
        });
        return r;
    }

    static Row checkRow(Context c, String icon, String title, boolean checked, final Toggle cb) {
        final Row r = new Row();
        LinearLayout row = baseRow(c, icon, title, null, r);
        r.check = new CheckView(c);
        r.check.setChecked(checked);
        row.addView(r.check, linM(WRAP, WRAP, 10, 0, 0, 0));
        row.setOnClickListener(v -> {
            boolean now = !r.check.isChecked();
            r.check.setChecked(now);
            tick(v);
            cb.onChange(now);
        });
        return r;
    }

    static Row actionRow(Context c, String icon, String title, String sub, String value, final View.OnClickListener click) {
        Row r = new Row();
        LinearLayout row = baseRow(c, icon, title, sub, r);
        if (value != null) {
            TextView val = text(c, value, 15, accentSoft(), true);
            val.setTag("soft");
            val.setSingleLine(true);
            val.setEllipsize(TextUtils.TruncateAt.END);
            val.setMaxWidth(dp(130));
            row.addView(val, linM(WRAP, WRAP, 10, 0, 0, 0));
            r.value = val;
        }
        TextView arrow = text(c, "›", 26, muted(), false);
        row.addView(arrow, linM(WRAP, WRAP, 8, 0, 0, 0));
        row.setOnClickListener(v -> {
            tick(v);
            click.onClick(v);
        });
        return r;
    }

    static int tileRes(String n) {
        if ("ghost".equals(n)) {
            return R.drawable.telegyou_tile_ghost;
        } else if ("trash".equals(n)) {
            return R.drawable.telegyou_tile_trash;
        } else if ("badge".equals(n)) {
            return R.drawable.telegyou_tile_badge;
        } else if ("look".equals(n)) {
            return R.drawable.telegyou_tile_look;
        } else if ("view".equals(n)) {
            return R.drawable.telegyou_tile_view;
        } else if ("archive".equals(n)) {
            return R.drawable.telegyou_tile_archive;
        }
        return 0;
    }

    static View tile(Context c, String icon, String title, final View.OnClickListener click) {
        if (icon != null && icon.startsWith("@img:")) {
            return imageTile(c, tileRes(icon.substring(5)), title, click);
        }
        GlassCard card = new GlassCard(c, 26);
        LinearLayout inner = new LinearLayout(c);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(dp(16), dp(12), dp(12), dp(12));
        inner.setBackground(rowRipple());
        if ("@plane".equals(icon)) {
            inner.addView(new PlaneView(c), lin(dp(40), dp(40)));
        } else if (icon != null && icon.length() > 0) {
            inner.addView(text(c, icon, 28, WHITE, false), lin(WRAP, WRAP));
        }
        boolean hasIcon = icon != null && icon.length() > 0;
        if (hasIcon) {
            View spacer = new View(c);
            inner.addView(spacer, new LinearLayout.LayoutParams(1, 0, 1f));
        } else {
            inner.setGravity(Gravity.CENTER_VERTICAL);
        }
        TextView tt = text(c, title, 14, WHITE, true);
        tt.setMaxLines(2);
        inner.addView(tt, lin(MATCH, WRAP));
        inner.setOnClickListener(v -> {
            tick(v);
            click.onClick(v);
        });
        card.addView(inner, lin(MATCH, dp(icon != null && icon.length() > 0 ? 116 : 68)));
        return card;
    }

    static View imageTile(Context c, int res, String title, final View.OnClickListener click) {
        GlassCard card = new GlassCard(c, 26);
        LinearLayout inner = new LinearLayout(c);
        inner.setOrientation(LinearLayout.VERTICAL);
        inner.setPadding(dp(14), dp(14), dp(14), dp(14));
        inner.setBackground(rowRipple());
        if (res != 0) {
            ImageView iv = new ImageView(c);
            try {
                iv.setImageBitmap(BitmapFactory.decodeResource(c.getResources(), res));
            } catch (Throwable ignored) {
            }
            inner.addView(iv, lin(dp(46), dp(46)));
        }
        TextView tt = text(c, title, 14, WHITE, true);
        tt.setMaxLines(2);
        tt.setEllipsize(TextUtils.TruncateAt.END);
        tt.setMinLines(2);
        inner.addView(tt, linM(MATCH, WRAP, 0, 10, 0, 0));
        inner.setOnClickListener(v -> {
            tick(v);
            click.onClick(v);
        });
        card.addView(inner, lin(MATCH, WRAP));
        return card;
    }

    static View tileRow(Context c, View a, View b) {
        LinearLayout r = new LinearLayout(c);
        r.setOrientation(LinearLayout.HORIZONTAL);
        r.addView(a, new LinearLayout.LayoutParams(0, WRAP, 1f));
        if (b == null) {
            r.addView(new View(c), linWeight(1f, 10));
        } else {
            r.addView(b, linWeight(1f, 10));
        }
        return r;
    }

    static TextView caption(Context c, String s) {
        TextView t = text(c, s, 15, muted(), false);
        t.setPadding(dp(22), dp(22), dp(20), dp(8));
        return t;
    }

    static TextView pill(Context c, String label, final View.OnClickListener click) {
        TextView t = fixed(text(c, label, 16, WHITE, true));
        t.setGravity(Gravity.CENTER);
        t.setPadding(dp(22), dp(14), dp(22), dp(14));
        t.setBackground(new RippleDrawable(ColorStateList.valueOf(0x44FFFFFF), rounded(0x33FFFFFF, 30, 0), null));
        t.setOnClickListener(v -> {
            tick(v);
            click.onClick(v);
        });
        return t;
    }

    static View hairline(Context c) {
        return new View(c) {
            private final Paint p = new Paint();

            @Override
            protected void onDraw(Canvas canvas) {
                p.setColor(glass ? 0x226E6889 : 0x1AFFFFFF);
                canvas.drawRect(0, 0, getWidth(), getHeight(), p);
            }
        };
    }
}
JAVA

cat > "$UI/TgyBasePage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.telegram.messenger.R;
import org.telegram.ui.ActionBar.ActionBar;
import org.telegram.ui.ActionBar.BaseFragment;

/** Base for Telegyou sub-pages: back arrow, big title, scrolling list. */
abstract class TgyBasePage extends BaseFragment {

    protected Context ctx;
    protected LinearLayout list;
    protected TgyUi.OrbsView orbs;

    abstract String pageTitle();

    abstract void build(Context c, LinearLayout list);

    protected void setupMenu(ActionBar bar) {
    }

    protected void onMenuItem(int id) {
    }

    @Override
    public View createView(final Context context) {
        ctx = context;
        TgyUi.load(context);
        actionBar.setBackButtonImage(R.drawable.ic_ab_back);
        actionBar.setAllowOverlayTitle(false);
        actionBar.setTitle("");
        actionBar.setBackgroundColor(0x00000000);
        actionBar.setItemsColor(TgyUi.fg(), false);
        // the bar lives inside our own view: it slides together with the page (no second arrow, no white strip)
        actionBar.setAddToContainer(false);
        actionBar.setActionBarMenuOnItemClick(new ActionBar.ActionBarMenuOnItemClick() {
            @Override
            public void onItemClick(int id) {
                if (id == -1) {
                    finishFragment();
                } else {
                    onMenuItem(id);
                }
            }
        });
        setupMenu(actionBar);
        FrameLayout frame = new FrameLayout(context);
        fragmentView = frame;
        // solid base color under the animated background: no system-default white can ever peek through
        frame.setBackgroundColor(TgyUi.pageBg());
        orbs = new TgyUi.OrbsView(context);
        frame.addView(orbs, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
        ScrollView scroll = new ScrollView(context);
        scroll.setVerticalScrollBarEnabled(false);
        scroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
        list = new LinearLayout(context);
        list.setOrientation(LinearLayout.VERTICAL);
        list.setPadding(0, 0, 0, TgyUi.dp(40));
        TextView title = TgyUi.text(context, pageTitle(), 34, TgyUi.WHITE, true);
        // extra top space clears the status bar + the action bar, which now draws as an overlay above this page
        title.setPadding(TgyUi.dp(22), TgyUi.dp(96), TgyUi.dp(22), TgyUi.dp(14));
        list.addView(title, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        build(context, list);
        scroll.addView(list, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.WRAP));
        frame.addView(scroll, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
        frame.addView(actionBar, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.WRAP));
        return fragmentView;
    }

    protected void addCard(TgyUi.GlassCard card) {
        list.addView(card, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 12));
    }

    protected void divider(TgyUi.GlassCard card) {
        card.addView(TgyUi.hairline(ctx), TgyUi.linM(TgyUi.MATCH, 1, 20, 0, 20, 0));
    }

    @Override
    public void onResume() {
        super.onResume();
        try {
            TgyUi.load(ctx);
            if (fragmentView != null) {
                fragmentView.setBackgroundColor(TgyUi.pageBg());
            }
            actionBar.setBackgroundColor(0x00000000);
            actionBar.setItemsColor(TgyUi.fg(), false);
            TgyUi.invalidateTree(fragmentView);
        } catch (Throwable ignored) {
        }
    }

    @Override
    public boolean isLightStatusBar() {
        return TgyUi.glass;
    }
}
JAVA

cat > "$UI/TelegyouGhostPage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.view.View;
import android.widget.LinearLayout;

import org.telegram.messenger.GhostMode;

import java.util.ArrayList;

public class TelegyouGhostPage extends TgyBasePage {

    private final ArrayList<TgyUi.Row> rows = new ArrayList<>();
    private TgyUi.Row master;
    private TgyUi.Row keep;
    private TgyUi.Row burn;

    @Override
    String pageTitle() {
        return "Режим призрака";
    }

    @Override
    void build(final Context c, LinearLayout l) {
        TgyUi.GlassCard top = TgyUi.card(c);
        master = TgyUi.toggleRow(c, null, "Режим призрака", "Включает выбранные ниже функции", TgyUi.ghostMaster(c), new TgyUi.Toggle() {
            @Override
            public void onChange(boolean value) {
                TgyUi.setGhostMaster(c, value);
            }
        });
        top.addView(master.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(top);

        l.addView(TgyUi.caption(c, "Выбери, что скрывать"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard g = TgyUi.card(c);
        for (int i = 0; i < TgyUi.GHOST.length; i++) {
            final String key = TgyUi.GHOST[i][0];
            if (i > 0) {
                divider(g);
            }
            TgyUi.Row r = TgyUi.checkRow(c, TgyUi.GHOST[i][2], TgyUi.GHOST[i][1], TgyUi.ghostSel(c, key), new TgyUi.Toggle() {
                @Override
                public void onChange(boolean value) {
                    TgyUi.setGhostSel(c, key, value);
                }
            });
            rows.add(r);
            g.addView(r.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        }
        addCard(g);

        l.addView(TgyUi.caption(c, "Сохранение"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard k = TgyUi.card(c);
        keep = TgyUi.toggleRow(c, null, "Сохранять удалённые", "Удалённые собеседником сообщения остаются", GhostMode.get("keep_deleted"), new TgyUi.Toggle() {
            @Override
            public void onChange(boolean value) {
                GhostMode.set("keep_deleted", value);
            }
        });
        k.addView(keep.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(k);
        burn = TgyUi.toggleRow(c, null, "Сгорающие не исчезают", "Фото и ГС можно открывать много раз", GhostMode.get("keep_burn"), new TgyUi.Toggle() {
            @Override
            public void onChange(boolean value) {
                GhostMode.set("keep_burn", value);
            }
        });
        k.addView(burn.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(k);

        l.addView(TgyUi.caption(c, "Быстрые режимы"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        LinearLayout presets = new LinearLayout(c);
        presets.setOrientation(LinearLayout.VERTICAL);
        presets.addView(TgyUi.tileRow(c,
                TgyUi.tile(c, null, "Полный призрак", v -> preset(c, true, true, true, true, true, true)),
                TgyUi.tile(c, null, "Тихий читатель", v -> preset(c, true, true, false, true, false, false))), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        presets.addView(TgyUi.tileRow(c,
                TgyUi.tile(c, null, "Архивариус", v -> preset(c, false, false, false, false, true, true)),
                TgyUi.tile(c, null, "Выключить всё", v -> preset(c, false, false, false, false, false, false))),
                TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, 10, 0, 0));
        l.addView(presets, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 12));
    }

    private void preset(Context c, boolean online, boolean typing, boolean stories, boolean read, boolean keepV, boolean burnV) {
        TgyUi.applyPreset(c, online, typing, stories, read, keepV, burnV);
        master.sw.setChecked(TgyUi.ghostMaster(c), true);
        for (int i = 0; i < rows.size(); i++) {
            rows.get(i).check.setChecked(TgyUi.ghostSel(c, TgyUi.GHOST[i][0]));
        }
        keep.sw.setChecked(GhostMode.get("keep_deleted"), true);
        burn.sw.setChecked(GhostMode.get("keep_burn"), true);
        TgyUi.toast(c, "Готово");
    }
}
JAVA

cat > "$UI/TelegyouDeletedPage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.GhostMode;
import org.telegram.messenger.TelegyouArchive;
import org.telegram.messenger.TelegyouStyle;

import java.util.ArrayList;

public class TelegyouDeletedPage extends TgyBasePage {

    private LinearLayout deletedBubble;
    private TextView deletedMeta;
    private TextView stateText;
    private final ArrayList<TextView> segs = new ArrayList<>();
    private final ArrayList<TgyUi.Row> modeRows = new ArrayList<>();
    private TextView keepPill;

    @Override
    String pageTitle() {
        return "Удалённые";
    }

    private void refresh() {
        try {
            deletedBubble.setAlpha(Math.max(0.12f, Math.min(1f, TelegyouStyle.dimPercent() / 100f)));
            String l = TelegyouStyle.label();
            deletedMeta.setText((l.length() > 0 ? l + "  " : "") + "12:30");
            int sel = TelegyouStyle.labelStyle();
            for (int i = 0; i < segs.size(); i++) {
                TextView s = segs.get(i);
                s.setBackground(i == sel ? TgyUi.rounded(TgyUi.ink(), 18, 0) : null);
                s.setTextColor(i == sel ? TgyUi.onInk() : TgyUi.muted());
            }
        } catch (Throwable ignored) {
        }
        boolean keep = GhostMode.get("keep_deleted");
        keepPill.setText(keep ? "Сохраняются" : "Не сохраняются");
        keepPill.setBackground(TgyUi.rounded(keep ? 0x44FFFFFF : 0x22000000, 20, 0));
        stateText.setText(keep ? "Что удалит собеседник, останется у тебя" : "Удалённое исчезает, как в обычном Telegram");
    }

    @Override
    void build(final Context c, LinearLayout l) {
        // ---- hero
        LinearLayout hero = new LinearLayout(c);
        hero.setOrientation(LinearLayout.VERTICAL);
        GradientDrawable hg = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                TgyUi.lightAccent() ? new int[]{TgyUi.mix(TgyUi.accent, 0xFF000000, 0.55f), TgyUi.mix(TgyUi.accent, 0xFF000000, 0.8f)} : new int[]{TgyUi.mix(TgyUi.accent, TgyUi.WHITE, 0.25f), TgyUi.mix(TgyUi.accent, 0xFF000000, 0.35f)});
        hg.setCornerRadius(TgyUi.dp(30));
        hero.setBackground(hg);
        hero.setPadding(TgyUi.dp(20), TgyUi.dp(20), TgyUi.dp(20), TgyUi.dp(20));
        stateText = TgyUi.text(c, "", 15, 0xDDFFFFFF, false);
        hero.addView(stateText, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));

        TextView in = TgyUi.fixed(TgyUi.text(c, "Ты тут?", 17, TgyUi.WHITE, false));
        in.setPadding(TgyUi.dp(16), TgyUi.dp(10), TgyUi.dp(16), TgyUi.dp(10));
        in.setBackground(TgyUi.rounded(0x33FFFFFF, 20, 0));
        hero.addView(in, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 16, 60, 0));

        deletedBubble = new LinearLayout(c);
        deletedBubble.setOrientation(LinearLayout.VERTICAL);
        deletedBubble.setPadding(TgyUi.dp(16), TgyUi.dp(10), TgyUi.dp(16), TgyUi.dp(8));
        deletedBubble.setBackground(TgyUi.rounded(0x55000000, 20, 0));
        deletedBubble.addView(TgyUi.fixed(TgyUi.text(c, "Встретимся в восемь?", 17, TgyUi.WHITE, false)), TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
        deletedMeta = TgyUi.text(c, "", 13, 0xFFE9D5FF, true);
        deletedBubble.addView(deletedMeta, new LinearLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.END));
        hero.addView(deletedBubble, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 60, 8, 0, 0));

        keepPill = TgyUi.fixed(TgyUi.text(c, "", 15, TgyUi.WHITE, true));
        keepPill.setGravity(Gravity.CENTER);
        keepPill.setPadding(TgyUi.dp(18), TgyUi.dp(12), TgyUi.dp(18), TgyUi.dp(12));
        keepPill.setOnClickListener(v -> {
            TgyUi.tick(v);
            GhostMode.set("keep_deleted", !GhostMode.get("keep_deleted"));
            refresh();
        });
        hero.addView(keepPill, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, 18, 0, 0));
        l.addView(hero, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 14));

        // ---- how to mark: segmented control
        l.addView(TgyUi.caption(c, "Пометка на удалённом"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        LinearLayout segBox = new LinearLayout(c);
        segBox.setOrientation(LinearLayout.HORIZONTAL);
        segBox.setPadding(TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4));
        segBox.setBackground(TgyUi.rounded(TgyUi.glass ? 0x14000000 : 0xFF1F1F1F, 22, 0));
        String[] names = TelegyouStyle.labelNames();
        for (int i = 0; i < names.length; i++) {
            final int idx = i;
            TextView s = TgyUi.text(c, names[i], 14, TgyUi.muted(), true);
            s.setGravity(Gravity.CENTER);
            s.setSingleLine(true);
            s.setPadding(TgyUi.dp(6), TgyUi.dp(12), TgyUi.dp(6), TgyUi.dp(12));
            s.setOnClickListener(v -> {
                TgyUi.tick(v);
                TelegyouStyle.setLabelStyle(idx);
                refresh();
            });
            segs.add(s);
            segBox.addView(s, new LinearLayout.LayoutParams(0, TgyUi.WRAP, 1f));
        }
        l.addView(segBox, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 6));

        // ---- what to keep: radio list
        l.addView(TgyUi.caption(c, "Что сохранять"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard keep = TgyUi.card(c);
        final String[] modes = TelegyouArchive.modeNames();
        for (int i = 0; i < modes.length; i++) {
            final int idx = i;
            if (i > 0) {
                divider(keep);
            }
            TgyUi.Row r = TgyUi.checkRow(c, null, modes[i], i == TelegyouArchive.mode(), value -> {
                TelegyouArchive.setMode(idx);
                for (int k = 0; k < modeRows.size(); k++) {
                    modeRows.get(k).check.setChecked(k == idx);
                }
            });
            modeRows.add(r);
            keep.addView(r.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        }
        addCard(keep);

        // ---- extras
        TgyUi.GlassCard extra = TgyUi.card(c);
        TgyUi.Row burn = TgyUi.toggleRow(c, null, "Сгорающие не исчезают", "Фото и голосовые можно открывать много раз",
                GhostMode.get("keep_burn"), value -> GhostMode.set("keep_burn", value));
        extra.addView(burn.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(extra);
        TgyUi.Row full = TgyUi.actionRow(c, null, "Большой предпросмотр", "Сообщение, голосовое и фото", null,
                v -> presentFragment(new TelegyouPreviewFragment()));
        extra.addView(full.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(extra);
        refresh();
    }
}
JAVA

cat > "$UI/TelegyouBadgePage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.view.Gravity;
import android.view.View;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.BadgeManager;
import org.telegram.messenger.UserConfig;

public class TelegyouBadgePage extends TgyBasePage {

    private static final String[] TITLES = {"Печать, чёрный", "Печать, белый", "Печать, серый", "Печать, фиолетовый",
            "Печать, розовый"};

    private final View[] cells = new View[5];

    private long myId() {
        try {
            return UserConfig.getInstance(UserConfig.selectedAccount).getClientUserId();
        } catch (Throwable t) {
            return 0;
        }
    }

    @Override
    String pageTitle() {
        return "Мой бейдж";
    }

    private String[] names() {
        return BadgeManager.bundledNames();
    }

    private View cell(final Context c, final int index) {
        final String name = names()[index];
        FrameLayoutCell fl = new FrameLayoutCell(c);
        ImageView iv = new ImageView(c);
        try {
            Bitmap bmp = BitmapFactory.decodeResource(c.getResources(), BadgeManager.bundledRes(name));
            iv.setImageBitmap(bmp);
        } catch (Throwable ignored) {
        }
        fl.addView(iv, new android.widget.FrameLayout.LayoutParams(TgyUi.dp(48), TgyUi.dp(48)));
        fl.setOnClickListener(v -> {
            TgyUi.tick(v);
            if (BadgeManager.ownMode() == 4 && name.equals(BadgeManager.ownBundled())) {
                BadgeManager.setOwnServer();
            } else {
                BadgeManager.setOwnBundled(name);
            }
            refresh();
        });
        return fl;
    }

    /** Selectable square around a badge. */
    private static class FrameLayoutCell extends android.widget.FrameLayout {
        FrameLayoutCell(Context c) {
            super(c);
            setPadding(TgyUi.dp(6), TgyUi.dp(6), TgyUi.dp(6), TgyUi.dp(6));
        }
    }

    @Override
    void build(final Context c, LinearLayout l) {
        l.addView(TgyUi.caption(c, "Выбери бейдж"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard seals = TgyUi.card(c);
        seals.setPadding(TgyUi.dp(10), TgyUi.dp(14), TgyUi.dp(10), TgyUi.dp(14));
                LinearLayout row1 = new LinearLayout(c);
        row1.setGravity(Gravity.CENTER);
        for (int i = 0; i < 5; i++) {
            cells[i] = cell(c, i);
            row1.addView(cells[i], new LinearLayout.LayoutParams(0, TgyUi.WRAP, 1f));
        }
        seals.addView(row1, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(seals);

        refresh();
    }

    private void copyForOwner(Context c) {
        String name = BadgeManager.ownBundled();
        if (BadgeManager.ownMode() != 4 || name.length() == 0) {
            TgyUi.toast(c, "Сначала выбери бейдж");
            return;
        }
        TgyUi.copy(c, "{\"badges\": {\"mybadge\": {\"icon\": \"✈\", \"label\": \"Telegyou\", \"image\": \"badges/" + name
                + ".png\"}}, \"users\": {\"" + myId() + "\": \"mybadge\"}}", "Строка скопирована");
    }

    private void refresh() {
        String sel = BadgeManager.ownMode() == 4 ? BadgeManager.ownBundled() : "";
        String[] n = names();
        for (int i = 0; i < cells.length; i++) {
            boolean on = n[i].equals(sel);
            cells[i].setBackground(TgyUi.rounded(on ? 0x33FFFFFF : 0x00000000, 16, on ? TgyUi.accent : 0));
        }
        String s = "Нажми на бейдж, чтобы выбрать. Нажми ещё раз, чтобы убрать.";
        for (int i = 0; i < n.length; i++) {
            if (n[i].equals(sel)) {
                s = "Выбран: " + TITLES[i] + ". Виден на этом устройстве. Нажми ещё раз, чтобы убрать.";
            }
        }
    }
}
JAVA

cat > "$UI/TelegyouLookPage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

public class TelegyouLookPage extends TgyBasePage {

    private LinearLayout hero;
    private TextView heroName;
    private TextView heroPill;
    private final TextView[] swatches = new TextView[TgyUi.ACCENTS.length];
    private final TextView[] swatchNames = new TextView[TgyUi.ACCENTS.length];
    private TextView accentName;
    private final TextView[] modes = new TextView[2];

    @Override
    String pageTitle() {
        return "Внешний вид";
    }

    private void paintHero() {
        GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                new int[]{TgyUi.mix(TgyUi.accent, TgyUi.WHITE, 0.35f), TgyUi.accent, TgyUi.mix(TgyUi.accent, 0xFF000000, 0.35f)});
        g.setCornerRadius(TgyUi.dp(30));
        if (TgyUi.lightAccent()) {
            g.setStroke(TgyUi.dp(2), TgyUi.glass ? 0xFF1C1C1E : 0xFFFFFFFF);
        }
        hero.setBackground(g);
        int fg = TgyUi.onAccent();
        heroName.setTextColor(fg);
        accentName.setTextColor(fg);
        heroPill.setTextColor(fg);
        heroPill.setBackground(TgyUi.rounded(0x33FFFFFF, 18, 0));
        int idx = 0;
        for (int i = 0; i < TgyUi.ACCENTS.length; i++) {
            if (TgyUi.ACCENTS[i] == TgyUi.accent) {
                idx = i;
            }
        }
        accentName.setText(TgyUi.ACCENT_NAMES[idx]);
    }

    private void paintSwatches() {
        for (int i = 0; i < swatches.length; i++) {
            boolean sel = TgyUi.ACCENTS[i] == TgyUi.accent;
            boolean whiteSw = TgyUi.ACCENTS[i] == 0xFFF5F5F7;
            int ringColor = sel ? (TgyUi.glass ? 0xFF1C1C1E : TgyUi.WHITE) : (whiteSw ? (TgyUi.glass ? 0x886E6889 : 0x88FFFFFF) : 0);
            swatches[i].setBackground(TgyUi.ring(TgyUi.ACCENTS[i], 20, ringColor, sel ? 3 : 1.5f));
            swatches[i].setText(sel ? "✓" : "");
            swatches[i].setTextColor(whiteSw ? 0xFF1C1C1E : TgyUi.WHITE);
            swatchNames[i].setTextColor(sel ? TgyUi.fg() : TgyUi.muted());
        }
    }

    private void paintModes() {
        for (int i = 0; i < 2; i++) {
            boolean sel = (i == 1) == TgyUi.glass;
            modes[i].setBackground(sel ? TgyUi.rounded(TgyUi.ink(), 18, 0) : null);
            modes[i].setTextColor(sel ? TgyUi.onInk() : TgyUi.muted());
        }
    }

    @Override
    void build(final Context c, LinearLayout l) {
        // ---- live preview
        hero = new LinearLayout(c);
        hero.setOrientation(LinearLayout.VERTICAL);
        hero.setGravity(Gravity.CENTER_HORIZONTAL);
        hero.setPadding(TgyUi.dp(20), TgyUi.dp(22), TgyUi.dp(20), TgyUi.dp(22));
        hero.addView(new TgyUi.ScallopView(c, true, TgyUi.WHITE), TgyUi.lin(TgyUi.dp(64), TgyUi.dp(64)));
        heroName = TgyUi.fixed(TgyUi.text(c, "Telegyou", 24, TgyUi.WHITE, true));
        hero.addView(heroName, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 10, 0, 0));
        accentName = TgyUi.text(c, "", 14, 0xCCFFFFFF, false);
        hero.addView(accentName, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
        heroPill = TgyUi.fixed(TgyUi.text(c, "Так выглядит твой цвет", 14, TgyUi.WHITE, true));
        heroPill.setPadding(TgyUi.dp(18), TgyUi.dp(9), TgyUi.dp(18), TgyUi.dp(9));
        hero.addView(heroPill, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 12, 0, 0));
        l.addView(hero, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 14));

        // ---- color grid, 3 x 3
        l.addView(TgyUi.caption(c, "Цвет"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard grid = TgyUi.card(c);
        grid.setPadding(TgyUi.dp(10), TgyUi.dp(12), TgyUi.dp(10), TgyUi.dp(8));
        for (int r = 0; r < 3; r++) {
            LinearLayout row = new LinearLayout(c);
            for (int k = 0; k < 3; k++) {
                final int idx = r * 3 + k;
                LinearLayout cell = new LinearLayout(c);
                cell.setOrientation(LinearLayout.VERTICAL);
                cell.setGravity(Gravity.CENTER_HORIZONTAL);
                swatches[idx] = TgyUi.text(c, "", 22, TgyUi.WHITE, true);
                swatches[idx].setGravity(Gravity.CENTER);
                cell.addView(swatches[idx], TgyUi.lin(TgyUi.MATCH, TgyUi.dp(56)));
                swatchNames[idx] = TgyUi.text(c, TgyUi.ACCENT_NAMES[idx], 12, TgyUi.muted(), false);
                swatchNames[idx].setSingleLine(true);
                swatchNames[idx].setGravity(Gravity.CENTER);
                swatchNames[idx].setPadding(0, TgyUi.dp(5), 0, TgyUi.dp(8));
                cell.addView(swatchNames[idx], TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
                cell.setOnClickListener(v -> {
                    TgyUi.tick(v);
                    TgyUi.saveAccent(c, TgyUi.ACCENTS[idx]);
                    TgyUi.invalidateTree(fragmentView);
                    paintSwatches();
                    paintHero();
                    paintModes();
                });
                LinearLayout.LayoutParams cp = new LinearLayout.LayoutParams(0, TgyUi.WRAP, 1f);
                cp.setMargins(TgyUi.dp(4), 0, TgyUi.dp(4), 0);
                row.addView(cell, cp);
            }
            grid.addView(row, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        }
        addCard(grid);

        // ---- background: two big segments
        l.addView(TgyUi.caption(c, "Фон"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        final LinearLayout seg = new LinearLayout(c);
        seg.setPadding(TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4));
        seg.setBackground(TgyUi.rounded(TgyUi.glass ? 0x14000000 : 0xFF1F1F1F, 24, 0));
        String[] names = {"Тёмный", "Стекло"};
        for (int i = 0; i < 2; i++) {
            final boolean wantGlass = i == 1;
            modes[i] = TgyUi.fixed(TgyUi.text(c, names[i], 16, TgyUi.WHITE, true));
            modes[i].setGravity(Gravity.CENTER);
            modes[i].setPadding(0, TgyUi.dp(14), 0, TgyUi.dp(14));
            modes[i].setOnClickListener(v -> {
                TgyUi.tick(v);
                TgyUi.glass = wantGlass;
                TgyUi.saveBool(c, "glass", wantGlass);
                if (orbs != null) {
                    orbs.setMoving(TgyUi.orbsMove);
                }
                seg.setBackground(TgyUi.rounded(TgyUi.glass ? 0x14000000 : 0xFF1F1F1F, 24, 0));
                actionBar.setBackgroundColor(TgyUi.pageBg());
                actionBar.setItemsColor(TgyUi.fg(), false);
                TgyUi.invalidateTree(fragmentView);
                paintModes();
                paintHero();
                paintSwatches();
            });
            seg.addView(modes[i], new LinearLayout.LayoutParams(0, TgyUi.WRAP, 1f));
        }
        l.addView(seg, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 12));

        // ---- effects
        l.addView(TgyUi.caption(c, "Эффекты"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard fx = TgyUi.card(c);
        TgyUi.Row orbsRow = TgyUi.toggleRow(c, null, "Движение фона", "Цветные пятна плывут в режиме «Стекло»", TgyUi.orbsMove, value -> {
            TgyUi.orbsMove = value;
            TgyUi.saveBool(c, "orbs", value);
            if (orbs != null) {
                orbs.setMoving(value);
            }
        });
        fx.addView(orbsRow.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(fx);
        TgyUi.Row hap = TgyUi.toggleRow(c, null, "Вибро-отклик", "Лёгкая вибрация при нажатиях", TgyUi.haptic, value -> {
            TgyUi.haptic = value;
            TgyUi.saveBool(c, "haptic", value);
        });
        fx.addView(hap.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(fx);
        paintHero();
        paintSwatches();
        paintModes();
    }
}
JAVA

cat > "$UI/TelegyouPreviewFragment.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.SeekBar;
import android.widget.TextView;

import org.telegram.messenger.TelegyouStyle;

public class TelegyouPreviewFragment extends TgyBasePage {

    private final String[] titles = {"Сообщение", "Голосовое", "Фото"};
    private final View[] pages = new View[3];
    private final View[] bubbles = new View[3];
    private final TextView[] timeViews = new TextView[3];
    private final View[] dots = new View[3];
    private FrameLayout pager;
    private TextView pageTitle;
    private TgyUi.ChipGroup chips;
    private int cur = 0;
    private boolean animating = false;

    @Override
    String pageTitle() {
        return "Вид удалённых";
    }

    private String timeText() {
        String l = TelegyouStyle.label();
        return (l.length() > 0 ? l + "  " : "") + "12:30";
    }

    private View buildPage(Context c, int type) {
        FrameLayout page = new FrameLayout(c);
        LinearLayout bubble = new LinearLayout(c);
        bubble.setOrientation(LinearLayout.VERTICAL);
        bubble.setBackground(TgyUi.rounded(0xFF2B2B2E, 22, 0));
        TextView time = TgyUi.text(c, "", 12, 0xFFB0B0B6, false);
        if (type == 0) {
            bubble.setPadding(TgyUi.dp(16), TgyUi.dp(12), TgyUi.dp(16), TgyUi.dp(8));
            TextView t = TgyUi.fixed(TgyUi.text(c, "Привет! Так будет выглядеть удалённое сообщение.", 17, TgyUi.WHITE, false));
            t.setMaxWidth(TgyUi.dp(230));
            bubble.addView(t, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
            bubble.addView(time, new LinearLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.END));
        } else if (type == 1) {
            bubble.setPadding(TgyUi.dp(14), TgyUi.dp(12), TgyUi.dp(16), TgyUi.dp(8));
            LinearLayout row = new LinearLayout(c);
            row.setGravity(Gravity.CENTER_VERTICAL);
            TextView play = TgyUi.fixed(TgyUi.text(c, "▶", 16, TgyUi.WHITE, false));
            play.setGravity(Gravity.CENTER);
            play.setBackground(TgyUi.rounded(TgyUi.accent, 22, 0));
            row.addView(play, TgyUi.lin(TgyUi.dp(44), TgyUi.dp(44)));
            TextView wave = TgyUi.text(c, "▂▃▅▇▅▃▂▃▅▇▅▃▂▁▂▃", 17, TgyUi.accentSoft(), false);
            row.addView(wave, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 12, 0, 0, 0));
            bubble.addView(row, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
            bubble.addView(time, new LinearLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.END));
        } else {
            bubble.setPadding(TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4), TgyUi.dp(4));
            FrameLayout photo = new FrameLayout(c);
            photo.setBackground(TgyUi.rounded(TgyUi.mix(TgyUi.accent, 0xFF000000, 0.25f), 18, 0));
            TextView ic = TgyUi.fixed(TgyUi.text(c, "Фото", 18, TgyUi.WHITE, true));
            photo.addView(ic, new FrameLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.CENTER));
            time.setTextColor(TgyUi.WHITE);
            time.setPadding(TgyUi.dp(8), TgyUi.dp(3), TgyUi.dp(8), TgyUi.dp(3));
            time.setBackground(TgyUi.rounded(0x80000000, 10, 0));
            FrameLayout.LayoutParams tp = new FrameLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.BOTTOM | Gravity.END);
            tp.rightMargin = TgyUi.dp(8);
            tp.bottomMargin = TgyUi.dp(8);
            photo.addView(time, tp);
            bubble.addView(photo, TgyUi.lin(TgyUi.dp(220), TgyUi.dp(150)));
        }
        bubbles[type] = bubble;
        timeViews[type] = time;
        page.addView(bubble, new FrameLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.CENTER));
        return page;
    }

    private void go(int to) {
        if (to < 0 || to > 2 || to == cur || animating || pager == null) {
            return;
        }
        animating = true;
        final View out = pages[cur];
        View in = pages[to];
        float w = pager.getWidth();
        float dir = to > cur ? 1f : -1f;
        in.setVisibility(View.VISIBLE);
        in.setTranslationX(dir * w);
        in.animate().translationX(0).setDuration(220).start();
        out.animate().translationX(-dir * w).setDuration(220).withEndAction(new Runnable() {
            @Override
            public void run() {
                out.setVisibility(View.GONE);
                out.setTranslationX(0);
                animating = false;
            }
        }).start();
        cur = to;
        updateTitle();
    }

    private void updateTitle() {
        pageTitle.setText(titles[cur]);
        for (int i = 0; i < 3; i++) {
            dots[i].setBackground(TgyUi.rounded(i == cur ? TgyUi.ink() : (TgyUi.glass ? 0x446E6889 : 0x44FFFFFF), 4, 0));
        }
    }

    private void refresh() {
        for (int i = 0; i < 3; i++) {
            if (timeViews[i] != null) {
                timeViews[i].setText(timeText());
            }
            if (bubbles[i] != null) {
                bubbles[i].setAlpha(TelegyouStyle.dim());
            }
        }
    }

    @Override
    void build(final Context c, LinearLayout l) {
        l.addView(TgyUi.caption(c, "Свайпай в стороны"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard pv = TgyUi.card(c);
        pv.setPadding(0, 0, 0, TgyUi.dp(20));
        pager = new FrameLayout(c);
        for (int i = 0; i < 3; i++) {
            pages[i] = buildPage(c, i);
            pages[i].setVisibility(i == 0 ? View.VISIBLE : View.GONE);
            pager.addView(pages[i], new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
        }
        pager.setOnTouchListener(new View.OnTouchListener() {
            private float downX;

            @Override
            public boolean onTouch(View v, MotionEvent e) {
                int a = e.getAction();
                if (a == MotionEvent.ACTION_DOWN) {
                    downX = e.getX();
                    v.getParent().requestDisallowInterceptTouchEvent(true);
                    return true;
                }
                if (a == MotionEvent.ACTION_UP) {
                    float dx = e.getX() - downX;
                    if (dx < -TgyUi.dp(50)) {
                        go(cur + 1);
                    } else if (dx > TgyUi.dp(50)) {
                        go(cur - 1);
                    }
                }
                return true;
            }
        });
        pv.addView(pager, TgyUi.lin(TgyUi.MATCH, TgyUi.dp(230)));
        pageTitle = TgyUi.text(c, "", 15, TgyUi.WHITE, true);
        pageTitle.setGravity(Gravity.CENTER);
        pv.addView(pageTitle, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        LinearLayout dr = new LinearLayout(c);
        dr.setGravity(Gravity.CENTER);
        for (int i = 0; i < 3; i++) {
            dots[i] = new View(c);
            dr.addView(dots[i], TgyUi.linM(TgyUi.dp(8), TgyUi.dp(8), 4, 4, 4, 6));
        }
        pv.addView(dr, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(pv);

        l.addView(TgyUi.caption(c, "Пометка"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard cc = TgyUi.card(c);
        chips = TgyUi.chipGroup(c, TelegyouStyle.labelNames(), TelegyouStyle.labelStyle(), new TgyUi.Pick() {
            @Override
            public void on(int index) {
                TelegyouStyle.setLabelStyle(index);
                refresh();
            }
        });
        cc.addView(chips.scroll, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, 10, 0, 10));
        addCard(cc);
        updateTitle();
        refresh();
    }
}
JAVA

cat > "$UI/TelegyouArchiveFragment.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.view.Gravity;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.AndroidUtilities;
import org.telegram.messenger.R;
import org.telegram.messenger.TelegyouArchive;
import org.telegram.ui.ActionBar.ActionBar;
import org.telegram.ui.ActionBar.ActionBarMenu;
import org.telegram.ui.ActionBar.ActionBarMenuItem;
import org.telegram.ui.ActionBar.AlertDialog;

import java.io.File;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.Locale;

public class TelegyouArchiveFragment extends TgyBasePage {

    private final long dialogId;
    private LinearLayout body;

    public TelegyouArchiveFragment(long dialogId) {
        super();
        this.dialogId = dialogId;
    }

    @Override
    String pageTitle() {
        return "Архив удаленок";
    }

    @Override
    protected void setupMenu(ActionBar bar) {
        ActionBarMenu menu = bar.createMenu();
        ActionBarMenuItem more = menu.addItem(0, R.drawable.ic_ab_other);
        more.addSubItem(1, R.drawable.msg_settings_old, "Настройки");
        more.addSubItem(2, R.drawable.msg_delete, "Очистить архив");
    }

    @Override
    protected void onMenuItem(int id) {
        if (id == 1) {
            showSettings();
        } else if (id == 2) {
            confirmClear();
        }
    }

    private void showSettings() {
        AlertDialog.Builder b = new AlertDialog.Builder(ctx);
        b.setTitle("Что сохранять");
        String[] names = TelegyouArchive.modeNames();
        int cur = TelegyouArchive.mode();
        CharSequence[] items = new CharSequence[names.length];
        for (int i = 0; i < names.length; i++) {
            items[i] = (i == cur ? "✓ " : "") + names[i];
        }
        b.setItems(items, (dlg, which) -> {
            TelegyouArchive.setMode(which);
            refresh();
        });
        b.show();
    }

    private void confirmClear() {
        TgyUi.confirm(ctx, "Очистить архив?", (dialogId == 0 ? "Все сохранённые удалённые сообщения из всех чатов будут стёрты с телефона." : "Все сохранённые удалённые сообщения этого чата будут стёрты с телефона."), "Очистить", () -> {
            if (dialogId == 0) {
                TelegyouArchive.clearAll();
            } else {
                TelegyouArchive.clear(dialogId);
            }
            refresh();
        });
    }

    private String typeLabel(String t) {
        if ("photo".equals(t)) {
            return "Фото";
        }
        if ("video".equals(t)) {
            return "Видео";
        }
        if ("voice".equals(t)) {
            return "Голосовое";
        }
        if ("other".equals(t)) {
            return "Вложение";
        }
        return "";
    }

    @Override
    void build(Context c, LinearLayout l) {
        body = new LinearLayout(c);
        body.setOrientation(LinearLayout.VERTICAL);
        l.addView(body, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        refresh();
        AndroidUtilities.runOnUIThread(new Runnable() {
            @Override
            public void run() {
                refresh();
            }
        }, 700);
    }

    @Override
    public void onResume() {
        super.onResume();
        refresh();
    }

    private void refresh() {
        if (body == null || ctx == null) {
            return;
        }
        body.removeAllViews();
        ArrayList<TelegyouArchive.Entry> es = (dialogId == 0 ? TelegyouArchive.listAll() : TelegyouArchive.list(dialogId));

        TgyUi.GlassCard st = TgyUi.card(ctx);
        TgyUi.Row count = TgyUi.actionRow(ctx, null, "Сохранено", null, String.valueOf(es.size()), v -> {
        });
        st.addView(count.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(st);
        TgyUi.Row mode = TgyUi.actionRow(ctx, null, "Что сохранять", null, TgyUi.archiveName(), v -> showSettings());
        st.addView(mode.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        body.addView(st, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 12));

        if (es.isEmpty()) {
            TgyUi.GlassCard empty = TgyUi.card(ctx);
            empty.setPadding(TgyUi.dp(24), TgyUi.dp(36), TgyUi.dp(24), TgyUi.dp(36));
            LinearLayout.LayoutParams icp = TgyUi.lin(TgyUi.dp(72), TgyUi.dp(72));
            icp.gravity = Gravity.CENTER_HORIZONTAL;
            empty.addView(new TgyUi.ScallopView(ctx, true, TgyUi.WHITE), icp);
            TextView t = TgyUi.text(ctx, "Архив пуст", 20, TgyUi.WHITE, true);
            t.setGravity(Gravity.CENTER);
            t.setPadding(0, TgyUi.dp(10), 0, TgyUi.dp(4));
            empty.addView(t, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
            TextView d = TgyUi.text(ctx, "Сообщения попадут сюда, когда собеседник их удалит.", 15, TgyUi.muted(), false);
            d.setGravity(Gravity.CENTER);
            empty.addView(d, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
            body.addView(empty, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 12));
            return;
        }

        SimpleDateFormat fmt = new SimpleDateFormat("dd.MM.yyyy HH:mm", Locale.getDefault());
        for (int k = es.size() - 1; k >= 0; k--) {
            TelegyouArchive.Entry e = es.get(k);
            TgyUi.GlassCard card = TgyUi.card(ctx);
            card.setPadding(TgyUi.dp(18), TgyUi.dp(14), TgyUi.dp(18), TgyUi.dp(16));

            LinearLayout head = new LinearLayout(ctx);
            head.setGravity(Gravity.CENTER_VERTICAL);
            String who = (e.from == null || e.from.length() == 0) ? "" : e.from;
            TextView w = TgyUi.text(ctx, who, 15, TgyUi.accentSoft(), true);
            w.setTag("soft");
            w.setSingleLine(true);
            head.addView(w, new LinearLayout.LayoutParams(0, TgyUi.WRAP, 1f));
            head.addView(TgyUi.text(ctx, fmt.format(new Date(e.date * 1000L)), 12, TgyUi.muted(), false), TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
            card.addView(head, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));

            String tl = typeLabel(e.type);
            if (tl.length() > 0) {
                TextView tv = TgyUi.text(ctx, tl, 14, TgyUi.WHITE, false);
                tv.setPadding(TgyUi.dp(10), TgyUi.dp(4), TgyUi.dp(10), TgyUi.dp(4));
                tv.setBackground(TgyUi.rounded(TgyUi.glass ? 0x14000000 : 0x26FFFFFF, 10, 0));
                card.addView(tv, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 8, 0, 0));
            }

            if (e.file != null && e.file.length() > 0 && new File(e.file).exists()) {
                try {
                    BitmapFactory.Options o = new BitmapFactory.Options();
                    o.inJustDecodeBounds = true;
                    BitmapFactory.decodeFile(e.file, o);
                    int sample = 1;
                    while (o.outWidth / sample > 800) {
                        sample *= 2;
                    }
                    o.inJustDecodeBounds = false;
                    o.inSampleSize = sample;
                    Bitmap bmp = BitmapFactory.decodeFile(e.file, o);
                    if (bmp != null) {
                        ImageView iv = new ImageView(ctx);
                        iv.setImageBitmap(bmp);
                        iv.setAdjustViewBounds(true);
                        iv.setMaxHeight(TgyUi.dp(320));
                        card.addView(iv, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 10, 0, 0));
                    }
                } catch (Throwable ignored) {
                }
            }

            if (e.text != null && e.text.length() > 0) {
                TextView tx = TgyUi.text(ctx, e.text, 17, TgyUi.WHITE, false);
                tx.setTextIsSelectable(true);
                card.addView(tx, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 10, 0, 0));
            }
            body.addView(card, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 10));
        }
    }
}
JAVA

cat > "$UI/TelegyouDevPage.java" <<'JAVA'
package org.telegram.ui;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.os.Build;
import android.widget.LinearLayout;

import org.telegram.messenger.BuildVars;

import java.io.File;
import java.util.TimeZone;

/** Панель разработчика: только сведения о сборке и устройстве, без слежки за людьми. */
public class TelegyouDevPage extends TgyBasePage {

    private static final String VERSION = "Telegyou 1.0";

    @Override
    String pageTitle() {
        return "Разработчик";
    }

    @Override
    void build(final Context c, LinearLayout l) {
        l.addView(TgyUi.caption(c, "Сборка"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard build = TgyUi.card(c);
        build.addView(copyRow(c, "Версия мода", VERSION).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(build);
        build.addView(copyRow(c, "Версия Telegram", String.valueOf(BuildVars.BUILD_VERSION_STRING)).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(build);

        l.addView(TgyUi.caption(c, "Устройство"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard dev = TgyUi.card(c);
        dev.addView(copyRow(c, "Модель", Build.MANUFACTURER + " " + Build.MODEL).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(dev);
        dev.addView(copyRow(c, "Android", Build.VERSION.RELEASE + " (SDK " + Build.VERSION.SDK_INT + ")").view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(dev);
        dev.addView(copyRow(c, "Язык системы", java.util.Locale.getDefault().toString()).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(dev);
        dev.addView(copyRow(c, "Часовой пояс устройства", TimeZone.getDefault().getID()).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(dev);

        l.addView(TgyUi.caption(c, "Хранилище"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard store = TgyUi.card(c);
        TgyUi.Row cacheRow = TgyUi.actionRow(c, null, "Кэш приложения", "Нажми, чтобы очистить", formatSize(cacheSize(c)),
                v -> {
                    clearCache(c);
                    TgyUi.toast(c, "Кэш очищен");
                    presentFragment(new TelegyouDevPage());
                    finishFragment();
                });
        store.addView(cacheRow.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(store);
    }

    private TgyUi.Row copyRow(final Context c, String title, final String value) {
        return TgyUi.actionRow(c, null, title, null, value, v -> {
            try {
                ClipboardManager cm = (ClipboardManager) c.getSystemService(Context.CLIPBOARD_SERVICE);
                if (cm != null) {
                    cm.setPrimaryClip(ClipData.newPlainText(title, value));
                }
            } catch (Throwable ignored) {
            }
            TgyUi.toast(c, "Скопировано");
        });
    }

    private static long dirSize(File dir) {
        long total = 0;
        try {
            File[] files = dir.listFiles();
            if (files != null) {
                for (File f : files) {
                    total += f.isDirectory() ? dirSize(f) : f.length();
                }
            }
        } catch (Throwable ignored) {
        }
        return total;
    }

    private static long cacheSize(Context c) {
        long total = dirSize(c.getCacheDir());
        try {
            if (c.getExternalCacheDir() != null) {
                total += dirSize(c.getExternalCacheDir());
            }
        } catch (Throwable ignored) {
        }
        return total;
    }

    private static void clearDir(File dir) {
        try {
            File[] files = dir.listFiles();
            if (files != null) {
                for (File f : files) {
                    if (f.isDirectory()) {
                        clearDir(f);
                    }
                    f.delete();
                }
            }
        } catch (Throwable ignored) {
        }
    }

    private static void clearCache(Context c) {
        clearDir(c.getCacheDir());
        try {
            if (c.getExternalCacheDir() != null) {
                clearDir(c.getExternalCacheDir());
            }
        } catch (Throwable ignored) {
        }
    }

    private static String formatSize(long bytes) {
        if (bytes < 1024 * 1024) {
            return String.format(java.util.Locale.US, "%.1f КБ", bytes / 1024f);
        }
        return String.format(java.util.Locale.US, "%.1f МБ", bytes / (1024f * 1024f));
    }
}
JAVA

cat > "$UI/TelegyouStreakPage.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import org.telegram.messenger.TgyStreaks;

/** Telegyou: статистика переписки в чате - стрик, сообщения, график активности. */
public class TelegyouStreakPage extends TgyBasePage {

    private final long dialogId;
    private final int account;

    private TextView heroPlane;
    private TextView heroDays;
    private TextView heroCaption;
    private TgyUi.Row messagesRow;
    private TgyUi.Row bestRow;
    private GraphView graph;

    public TelegyouStreakPage(long dialogId, int account) {
        this.dialogId = dialogId;
        this.account = account;
    }

    @Override
    String pageTitle() {
        return "Статистика чата";
    }

    @Override
    void build(final Context c, LinearLayout l) {
        FrameLayout hero = new FrameLayout(c);
        LinearLayout heroInner = new LinearLayout(c);
        heroInner.setOrientation(LinearLayout.VERTICAL);
        heroInner.setGravity(Gravity.CENTER_HORIZONTAL);

        heroPlane = TgyUi.text(c, "✈️", 54, TgyUi.WHITE, false);
        heroPlane.setGravity(Gravity.CENTER);
        heroInner.addView(heroPlane, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));

        heroDays = TgyUi.text(c, "0 дней", 30, TgyUi.WHITE, true);
        heroDays.setGravity(Gravity.CENTER);
        heroDays.setPadding(0, TgyUi.dp(8), 0, 0);
        heroInner.addView(heroDays, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));

        heroCaption = TgyUi.text(c, "подряд подряд", 14, TgyUi.muted(), false);
        heroCaption.setGravity(Gravity.CENTER);
        heroCaption.setPadding(0, TgyUi.dp(2), 0, 0);
        heroInner.addView(heroCaption, TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));

        FrameLayout.LayoutParams heroInnerLp = new FrameLayout.LayoutParams(TgyUi.WRAP, TgyUi.WRAP, Gravity.CENTER);
        hero.addView(heroInner, heroInnerLp);
        l.addView(hero, TgyUi.linM(TgyUi.MATCH, TgyUi.dp(140), 0, 0, 0, 8));

        l.addView(TgyUi.caption(c, "Сообщения"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard msgCard = TgyUi.card(c);
        messagesRow = TgyUi.actionRow(c, null, "Всего сообщений в чате", null, "…", v -> {});
        msgCard.addView(messagesRow.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        divider(msgCard);
        bestRow = TgyUi.actionRow(c, null, "Лучший стрик", null, "…", v -> {});
        msgCard.addView(bestRow.view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        addCard(msgCard);

        l.addView(TgyUi.caption(c, "Активность за 14 дней"), TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        TgyUi.GlassCard graphCard = TgyUi.card(c);
        graph = new GraphView(c);
        graphCard.addView(graph, TgyUi.lin(TgyUi.MATCH, TgyUi.dp(130)));
        addCard(graphCard);

        TgyStreaks.Data cached = TgyStreaks.cached(dialogId);
        if (cached != null) {
            apply(cached);
        }
        TgyStreaks.load(account, dialogId, this::apply);
    }

    private void apply(TgyStreaks.Data data) {
        if (data == null || heroDays == null) {
            return;
        }
        heroDays.setText(data.streak + " " + dayWord(data.streak));
        if (data.state == TgyStreaks.STATE_BROKEN) {
            heroPlane.setText("💥");
            heroPlane.setRotation(0f);
            heroCaption.setText("стрик прервался");
        } else if (data.state == TgyStreaks.STATE_WARN) {
            heroPlane.setText("✈️");
            heroPlane.setRotation(-28f);
            heroCaption.setText("напиши сегодня, чтобы не сбить стрик");
        } else if (data.streak > 0) {
            heroPlane.setText("✈️");
            heroPlane.setRotation(0f);
            heroCaption.setText("подряд подряд");
        } else {
            heroPlane.setText("✈️");
            heroPlane.setRotation(0f);
            heroCaption.setText("начни переписку, чтобы начать стрик");
        }
        if (messagesRow != null) {
            messagesRow.value.setText(String.valueOf(data.totalMessages));
        }
        if (bestRow != null) {
            bestRow.value.setText(data.bestStreak + " " + dayWord(data.bestStreak));
        }
        if (graph != null) {
            graph.setData(data.daily);
        }
    }

    private static String dayWord(int n) {
        int n10 = n % 10, n100 = n % 100;
        if (n10 == 1 && n100 != 11) {
            return "день";
        }
        if (n10 >= 2 && n10 <= 4 && (n100 < 10 || n100 >= 20)) {
            return "дня";
        }
        return "дней";
    }

    /** Простой бар-график сообщений по дням, 0 = сегодня справа. */
    private static class GraphView extends View {
        private int[] data = new int[14];
        private final Paint bar = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint axis = new Paint(Paint.ANTI_ALIAS_FLAG);

        GraphView(Context c) {
            super(c);
            bar.setColor(0xFF9B5CFF);
            axis.setColor(0x33FFFFFF);
            axis.setStrokeWidth(TgyUi.dp(1));
            setPadding(TgyUi.dp(16), TgyUi.dp(14), TgyUi.dp(16), TgyUi.dp(10));
        }

        void setData(int[] values) {
            this.data = values != null ? values : new int[14];
            invalidate();
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth() - getPaddingLeft() - getPaddingRight();
            int h = getHeight() - getPaddingTop() - getPaddingBottom();
            if (w <= 0 || h <= 0 || data == null || data.length == 0) {
                return;
            }
            int n = data.length;
            int max = 1;
            for (int v : data) {
                if (v > max) {
                    max = v;
                }
            }
            float slot = (float) w / n;
            float barWidth = Math.min(slot * 0.5f, TgyUi.dp(14));
            float baseY = getHeight() - getPaddingBottom();
            canvas.drawLine(getPaddingLeft(), baseY, getWidth() - getPaddingRight(), baseY, axis);
            for (int i = 0; i < n; i++) {
                int idx = n - 1 - i;
                int v = data[idx];
                float cx = getPaddingLeft() + slot * i + slot / 2f;
                float barH = v <= 0 ? 0 : Math.max(TgyUi.dp(2), h * (v / (float) max));
                canvas.drawRoundRect(cx - barWidth / 2f, baseY - barH, cx + barWidth / 2f, baseY, TgyUi.dp(3), TgyUi.dp(3), bar);
            }
        }
    }
}
JAVA

cat > "$UI/TelegyouSettingsFragment.java" <<'JAVA'
package org.telegram.ui;

import android.content.Context;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import org.telegram.messenger.R;
import org.telegram.ui.ActionBar.ActionBar;
import org.telegram.ui.ActionBar.AlertDialog;
import org.telegram.ui.ActionBar.BaseFragment;

public class TelegyouSettingsFragment extends BaseFragment {

    private static final String VERSION = "Telegyou 1.0";
    private static final String RELEASES = "https://github.com/faermeng-design/Telegram/releases";
    private static final String CHANNEL = "https://t.me/telegyoumod";
    private static final String DEV_KEY = "telegyou2026";

    private Context ctx;
    private TgyUi.OrbsView orbs;
    private int devTaps = 0;
    private long devTapsFirst = 0;

    @Override
    public View createView(final Context context) {
        ctx = context;
        TgyUi.load(context);
        actionBar.setBackButtonImage(R.drawable.ic_ab_back);
        actionBar.setAllowOverlayTitle(false);
        actionBar.setTitle("");
        actionBar.setBackgroundColor(0x00000000);
        actionBar.setItemsColor(TgyUi.WHITE, false);
        // the bar lives inside our own view: it slides together with the page (no second arrow, no white strip)
        actionBar.setAddToContainer(false);
        actionBar.setActionBarMenuOnItemClick(new ActionBar.ActionBarMenuOnItemClick() {
            @Override
            public void onItemClick(int id) {
                if (id == -1) {
                    finishFragment();
                }
            }
        });

        FrameLayout frame = new FrameLayout(context);
        fragmentView = frame;
        // solid base color under the animated background: no system-default white can ever peek through
        frame.setBackgroundColor(TgyUi.pageBg());
        orbs = new TgyUi.OrbsView(context);
        frame.addView(orbs, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));

        ScrollView scroll = new ScrollView(context);
        scroll.setVerticalScrollBarEnabled(false);
        scroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
        LinearLayout list = new LinearLayout(context);
        list.setOrientation(LinearLayout.VERTICAL);

        // ---- colored header
        TgyUi.HeaderBg header = new TgyUi.HeaderBg(context);
        header.setGravity(Gravity.CENTER_HORIZONTAL);
        header.setPadding(0, TgyUi.dp(96), 0, TgyUi.dp(44));
        header.addView(new TgyUi.ScallopView(context, true, TgyUi.WHITE), TgyUi.lin(TgyUi.dp(150), TgyUi.dp(150)));
        TextView name = TgyUi.fixed(TgyUi.text(context, "Telegyou", 40, TgyUi.WHITE, true));
        header.addView(name, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 16, 0, 0));
        TextView ver = TgyUi.text(context, VERSION, 17, 0xCCFFFFFF, false);
        ver.setOnClickListener(v -> onVersionTap(context));
        header.addView(ver, TgyUi.linM(TgyUi.WRAP, TgyUi.WRAP, 0, 2, 0, 14));
        header.addView(TgyUi.pill(context, "Проверить обновления", v -> TgyUi.openUrl(context, RELEASES)),
                TgyUi.lin(TgyUi.WRAP, TgyUi.WRAP));
        list.addView(header, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));

        // ---- sheet
        LinearLayout sheet = new LinearLayout(context);
        sheet.setOrientation(LinearLayout.VERTICAL);
        sheet.setBackground(TgyUi.glass ? TgyUi.rounded(TgyUi.sheetBg(), 0, 0) : sheetShape());
        sheet.setPadding(0, TgyUi.dp(18), 0, TgyUi.dp(36));

        // tiles
        LinearLayout tiles = new LinearLayout(context);
        tiles.setOrientation(LinearLayout.VERTICAL);
        tiles.addView(TgyUi.tileRow(context,
                TgyUi.tile(context, "@img:ghost", "Призрак", v -> presentFragment(new TelegyouGhostPage())),
                TgyUi.tile(context, "@img:trash", "Удалённые", v -> presentFragment(new TelegyouDeletedPage()))),
                TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        tiles.addView(TgyUi.tileRow(context,
                TgyUi.tile(context, "@img:look", "Внешний вид", v -> presentFragment(new TelegyouLookPage())),
                TgyUi.tile(context, "@img:view", "Вид удалённых", v -> presentFragment(new TelegyouPreviewFragment()))),
                TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, 10, 0, 0));
        tiles.addView(TgyUi.tileRow(context,
                TgyUi.tile(context, "@img:archive", "Архив удаленок", v -> presentFragment(new TelegyouArchiveFragment(0L))),
                null),
                TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, 10, 0, 0));
        sheet.addView(tiles, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 14));

        TgyUi.GlassCard channel = TgyUi.card(context);
        channel.addView(TgyUi.actionRow(context, null, "Наш канал в Telegram", "t.me/telegyoumod", null,
                v -> TgyUi.openUrl(context, CHANNEL)).view, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        sheet.addView(channel, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 16, 0, 16, 4));

        list.addView(sheet, TgyUi.linM(TgyUi.MATCH, TgyUi.WRAP, 0, -24, 0, 0));
        scroll.addView(list, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.WRAP));
        frame.addView(scroll, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
        frame.addView(actionBar, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.WRAP));
        return fragmentView;
    }

    @Override
    public void onResume() {
        super.onResume();
        try {
            TgyUi.load(ctx);
            if (fragmentView != null) {
                fragmentView.setBackgroundColor(TgyUi.pageBg());
            }
            if (orbs != null) {
                orbs.setMoving(TgyUi.orbsMove);
            }
            TgyUi.invalidateTree(fragmentView);
        } catch (Throwable ignored) {
        }
    }

    private void onVersionTap(Context context) {
        long now = System.currentTimeMillis();
        if (now - devTapsFirst > 2500) {
            devTapsFirst = now;
            devTaps = 0;
        }
        devTaps++;
        if (devTaps >= 5) {
            devTaps = 0;
            askDevKey(context);
        }
    }

    private void askDevKey(Context context) {
        final android.widget.EditText input = new android.widget.EditText(context);
        input.setInputType(android.text.InputType.TYPE_CLASS_TEXT | android.text.InputType.TYPE_TEXT_VARIATION_PASSWORD);
        input.setHint("Ключ");
        int pad = TgyUi.dp(22);
        input.setPadding(pad, TgyUi.dp(6), pad, TgyUi.dp(6));
        AlertDialog.Builder b = new AlertDialog.Builder(context);
        b.setTitle("Режим разработчика");
        b.setView(input);
        b.setPositiveButton("Войти", (dialog, which) -> {
            if (DEV_KEY.equals(input.getText().toString().trim())) {
                presentFragment(new TelegyouDevPage());
            } else {
                TgyUi.toast(context, "Неверный ключ");
            }
        });
        b.setNegativeButton("Отмена", null);
        b.show();
    }

    private android.graphics.drawable.GradientDrawable sheetShape() {
        android.graphics.drawable.GradientDrawable g = new android.graphics.drawable.GradientDrawable();
        g.setColor(TgyUi.sheetBg());
        float r = TgyUi.dp(30);
        g.setCornerRadii(new float[]{r, r, r, r, 0, 0, 0, 0});
        return g;
    }

}
JAVA

RES="TMessagesProj/src/main/res/drawable-nodpi"
mkdir -p "$RES"
base64 -d > "$RES/telegyou_hero_icon.png" <<'B64'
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
jOK9AAAAAElFTkSuQmCC
B64

base64 -d > "$RES/telegyou_badge_seal_black.png" <<'B64'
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
B64
mkdir -p badges
cp "$RES/telegyou_badge_seal_black.png" "badges/seal_black.png"

base64 -d > "$RES/telegyou_badge_seal_white.png" <<'B64'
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
B64
mkdir -p badges
cp "$RES/telegyou_badge_seal_white.png" "badges/seal_white.png"

base64 -d > "$RES/telegyou_badge_seal_gray.png" <<'B64'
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
B64
mkdir -p badges
cp "$RES/telegyou_badge_seal_gray.png" "badges/seal_gray.png"

base64 -d > "$RES/telegyou_badge_seal_violet.png" <<'B64'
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
B64
mkdir -p badges
cp "$RES/telegyou_badge_seal_violet.png" "badges/seal_violet.png"

base64 -d > "$RES/telegyou_badge_seal_pink.png" <<'B64'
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
B64
mkdir -p badges
cp "$RES/telegyou_badge_seal_pink.png" "badges/seal_pink.png"

base64 -d > "$RES/telegyou_tile_ghost.png" <<'B64'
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
B64

base64 -d > "$RES/telegyou_tile_trash.png" <<'B64'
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
B64

base64 -d > "$RES/telegyou_tile_badge.png" <<'B64'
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
B64

base64 -d > "$RES/telegyou_tile_look.png" <<'B64'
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
B64

base64 -d > "$RES/telegyou_tile_view.png" <<'B64'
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
B64

base64 -d > "$RES/telegyou_tile_archive.png" <<'B64'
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
B64

python3 - <<'PY'
import os
B = "TMessagesProj/src/main/java/org/telegram/"
names = ['TgyUi', 'TgyBasePage', 'TelegyouGhostPage', 'TelegyouDeletedPage', 'TelegyouBadgePage', 'TelegyouLookPage', 'TelegyouPreviewFragment', 'TelegyouArchiveFragment', 'TelegyouDevPage', 'TelegyouStreakPage', 'TelegyouSettingsFragment']
for n in names:
    p = B + "ui/" + n + ".java"
    s = open(p, encoding="utf-8").read()
    out = []
    for ch in s:
        o = ord(ch)
        if o < 128:
            out.append(ch)
        elif o < 0x10000:
            out.append("\\u%04x" % o)
        else:
            o -= 0x10000
            out.append("\\u%04x\\u%04x" % (0xD800 + (o >> 10), 0xDC00 + (o & 0x3FF)))
    open(p, "w", encoding="ascii").write("".join(out))
print("zz-zzzzzstyle: страницы Telegyou обновлены, иконка добавлена")


ap = B + "messenger/TelegyouArchive.java"
if os.path.exists(ap):
    s = open(ap, encoding="utf-8").read()
    if "listAll" not in s:
        add = '''    public static ArrayList<Entry> listAll() {
        synchronized (LOCK) {
            ArrayList<Entry> r = new ArrayList<>();
            File[] fs = dir().listFiles();
            if (fs != null) {
                for (File f : fs) {
                    String n = f.getName();
                    if (!n.endsWith(".json")) {
                        continue;
                    }
                    try {
                        r.addAll(read(Long.parseLong(n.substring(0, n.length() - 5))));
                    } catch (Throwable ignored) {
                    }
                }
            }
            java.util.Collections.sort(r, new java.util.Comparator<Entry>() {
                @Override
                public int compare(Entry a, Entry b) {
                    return Long.compare(b.date, a.date);
                }
            });
            return r;
        }
    }

    public static void clearAll() {
        synchronized (LOCK) {
            File[] fs = dir().listFiles();
            if (fs != null) {
                for (File f : fs) {
                    String n = f.getName();
                    if (!n.endsWith(".json")) {
                        continue;
                    }
                    try {
                        clear(Long.parseLong(n.substring(0, n.length() - 5)));
                    } catch (Throwable ignored) {
                    }
                }
            }
        }
    }

'''
        mark = "    public static void capture(MessageObject m) {"
        if mark in s:
            s = s.replace(mark, add + mark, 1)
            open(ap, "w", encoding="utf-8").write(s)
            print("zz-zzzzzstyle: TelegyouArchive.listAll добавлен")
        else:
            print("WARNING zz-zzzzzstyle: не найден capture() в TelegyouArchive")

need = [
    ("messenger/TelegyouArchive.java", "zz-zzarchive.sh"),
    ("messenger/TelegyouStyle.java", "zz-zzpreview.sh"),
    ("messenger/BadgeManager.java", "zz-owner.sh"),
    ("messenger/GhostMode.java", "базовый код мода"),
]
for f, who in need:
    if not os.path.exists(B + f):
        print("WARNING zz-zzzzzstyle: нет", f, "(нужен", who + "), страница не соберётся")
PY
