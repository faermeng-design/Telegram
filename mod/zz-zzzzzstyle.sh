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
        actionBar.setBackgroundColor(TgyUi.pageBg());
        actionBar.setItemsColor(TgyUi.fg(), false);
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
        orbs = new TgyUi.OrbsView(context);
        frame.addView(orbs, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
        ScrollView scroll = new ScrollView(context);
        scroll.setVerticalScrollBarEnabled(false);
        scroll.setOverScrollMode(View.OVER_SCROLL_NEVER);
        list = new LinearLayout(context);
        list.setOrientation(LinearLayout.VERTICAL);
        list.setPadding(0, 0, 0, TgyUi.dp(40));
        TextView title = TgyUi.text(context, pageTitle(), 34, TgyUi.WHITE, true);
        title.setPadding(TgyUi.dp(22), TgyUi.dp(6), TgyUi.dp(22), TgyUi.dp(14));
        list.addView(title, TgyUi.lin(TgyUi.MATCH, TgyUi.WRAP));
        build(context, list);
        scroll.addView(list, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.WRAP));
        frame.addView(scroll, new FrameLayout.LayoutParams(TgyUi.MATCH, TgyUi.MATCH));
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
            actionBar.setBackgroundColor(TgyUi.pageBg());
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
import org.telegram.ui.ActionBar.BaseFragment;

public class TelegyouSettingsFragment extends BaseFragment {

    private static final String VERSION = "Telegyou 1.0";
    private static final String RELEASES = "https://github.com/faermeng-design/Telegram/releases";
    private static final String CHANNEL = "https://t.me/telegyoumod";

    private Context ctx;
    private TgyUi.OrbsView orbs;
    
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
            if (orbs != null) {
                orbs.setMoving(TgyUi.orbsMove);
            }
            TgyUi.invalidateTree(fragmentView);
        } catch (Throwable ignored) {
        }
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
iVBORw0KGgoAAAANSUhEUgAAAYAAAAGACAIAAAArpSLoAAABCGlDQ1BJQ0MgUHJvZmlsZQAAeJx9
kK1Ow1AYhp8DS/gJBMEEAnHExAxkIAhiaogGRwok61DtWVeztc1pCTcADoHFkRnuYLsF3EhIECgu
YSEBTU4bcmbKq568ecT7fSBeAGotGMW5dp2O7Ho9ufKJQFDEV1lKdQT8vJfu294/XlXW+mGmgDnQ
0F2vB6IO1KOSm4aDktuGb/I0B3FmWF+4JyD6QDNa4GCBVaqNfw+0R8NrZXezEcaX58AqsEuGi0PH
3F8qyRiOv2H5wXbBI0zvYOfDdo0n2LqFycx29iepr/2iqgFLgwF8PcOmB9uvsH7194iKbbLY5pCQ
EDEkRHJKjGIfySEtDjj6BabWPz+CHaivAAEAAElEQVR42sz9abRl2VUeCs5vrr3PvTfajGwieykl
Ui1qkZCQEEIgMK0BGwPGgI1xi11+Zb83RlWNYY/6Ub/qx6sf9Wq8Z5cBCxAIoQ51qEMNklK9UlJK
SmWnVGZK2WdGRkZ77zlnrznrx9p7n7X3avY6594QFZYZkRE3ztnNWnPN5mtwy39ZUPdLVQHQ6r+h
ymAhAjO7H3A/o6qqFiAi9/OsqsysqkTkfoCIiKT/MP+Tgx8b/0Dml/9PRv/W+6vVlUx+GoDw2vK/
Sn7e3V1wYUqk0ftVRXgx/gMc3VH/mbF/Fb9a9/qIqPskhBfsfhwY3JSIEBEzu9/0N+W/9NGLCK+n
Xzn9Woq+voLnj27VUfhUR0/D/Ve/bvslF73CzHMjsgD3n+P/QP/54Wt1v/cfWnrF5tYnbfrL/5bR
dhutotE7DZfZcJFMbIrwBt1DCBdzlVu+7UIcLw5VIYqvsMwz9W+1f3OTUWa0TPt/m31zKIw+blON
FtDGQXD0yz3xzAIa/hXCd5YIENNbPXWR3icTwOkFpOGyi26kcDlGn4z/Nv0zLBpMSzaVavLGh1uO
89sjv6P8x0XEfRSOXnMYVf1t5r5FRMJ/PrnMog9qKlwOAoofK/00YvQc/KcxWmlrvSD/ezNX635V
qS3d/eFoV/j/d/xpk9s+epOZoyPMNcIjN5og9JddGETWij7R9x0NbZmTJ7wcd8AGt5N8XJmnVBKm
R9/VZzdehEqe3uG6LAkl/iVFz8OD+uVdmKZi0Oil5BMN9+D96LPuzvRXQn5l+vla6vIyHxLm5n24
z9cZ/g+U5BDlZ3MqlrXbJBN9Ynn7ODnvzof42RLGlKDuUD+vKc8nM38b/n2+ats4+pTXjJkLSP1J
yaE3eZH+s41Gq8Sy0Pw5Gc1JM1mq/zP7KSg2OB4yy6DkqvItgtQZFt2EsXqc8udouFk22P/9G/EP
sOi9hAnBZE3jr+3JhRr90qow+AEgEiJXka3KaXcB7pP9WDtKcUe1aLQ/Em2spMqQbFoxOPfKS9bw
5JnMjaPX5rXJNAzEifjS/sHoAapKuFtSR0o06y5ZuKNAM4qYJbltWHGk9g8Av5eU2Q/Zb0HBvbjf
T7z3yUqhz2dd4hYGkVEJ5q8BAH3ZNdqr+ev36+vR9iw/9qJl5mSCXJisxbJ1xBawZkpgAFX0fOv+
GadqwuGzli45QtBPSQaL/IYfHarRF59+HOS3qEaxILXyRoF8g9ecOnzWPRyiHxhGmfzhmfrnqVxs
3WlAJhqG3zWKRyIy2lqZu/AfcipPzyT5QU96+qydTEzyETO8crd6S74xeqcl/zYVbqIHQ75ALkm7
8ttw9CHRXKRfCVVmKRCJKofjmOCe0f82unujG2OtHV6et3eDOUy27qOXEU0oyrPK0SGQyvxjtylE
XL7/oy3PNfsj+c2m+VKxpHM/WddkWkjB17V9vTC4TGW4yJ83+fXgfZpJX54GXdENf6VeaxjWo72e
gt0kwQBxunuw7mE8OnczpZyqVqMzPPZlyefbRYdxRuN9PdxdZCqF8hsrySOiAWjd7CYcFqw78uwf
SF9rbPaZ65515RmWSPyYKowg0UK4sMTIIBWG4/PVfNCNvfyJYSqsBJ3m0gvLd45SKbwfrycbT+XF
bH6m4ReDKZgCoP3t+wEo9Y9SOdEoBZusy1K5amqhVqMqafhzkX+YOEnihZ8/O8jcYeGJ7Qey6K32
RWHfXM8EnVE6nR/GFXZ8U4Xx5AcCKD+aRs3dzO7KBO58gPCbeoUzzcnVls5B4ouzv61gd9HUkbla
DNF6ZDLahqsrk6zlsQhRnFR66KyZyVd0yp5aeB56Bh70jMNSJhUW11rAmZItdcb0DUHTpQz+//zx
VjR06WQ92GVGa2zj7jDR4gMKAHchf3ALYTwdNe0nD6u1Sr9U7jNMGTK5evuOuh/IZfWFyePUxWu2
NUujxTB+6N6hUtjWTZ0ELkfs3ppLdnI3C6B7Pur1GafvMbXP1+q2BAtV+5lMZsAaXUvhrY3+JN+5
C/5w9L50CJ2hMH/Mz3NHzZp+f402GhGImIhjYQTdQorAwdomNHPVNcl6jIb24SN1xPU7PLx4VWL2
H2WkLT3KokdA2G6FjY+74HpAxH1ZO3qVUSRoqttf3mYrqZZTiaiqpBMxf7H6n4ZM5jhqkK013yES
IpOelGG4XjUFrs1P5XzoVjjc6cdVmewvFhHEfae/qfsabVjWUV+CZZAEmRCZzVglk9eP+iDR4zDz
KvOopSD31DCyROvcbj/2QVz6Tx39WDi2V8UwM/UimvsryHBJYPSsoq+gsrYBBmNR76Vq+jYosV6p
G9Wz688l4nQkVSufMnodUCmBfkUz1cIp9Votm8xCzySl0V1diAmKYltKDswuc6QC+BmNDvlU0Rf+
TGZ6lQc3Rie7qfFTtreiBws+GvZMc22dkAFDaexoScWaTcmRR8aPnme3L1bz4oKORI/CCXgw0ERl
LT0bJowq7o8qh+LZbKjR5U2Zt8v+jKB8Gp1q8g+jFdYdbNP3C/y2z07zBlOtSeDixtfD3HLrSrp4
owM/hTv1c8awV1rABSN/6pppx+wfzxmNyP3JmvnUPAR5cq6SGj7Gbgd+vbIWuWz0gQU9credefIh
hci4aH1a+UFxBJDPF/B9lhvdbl48pmEbbPoESOGGKD5xnwZ3lpCqNu2kbILEnVx2qYU7CWKeSgc2
YTz2RITyEi/EZIYg0mEpPdGoHn71Cvs6+qiDpXRkuj/9BZQ82CglYoNpzFoMsjw5Y4S0KAQZDqtg
Tl+nloNRqvwYpYCEUsJuGQEZBklg0KXW8FEUxogwj+u/s1uvOhzo0lQGR3moboqYlniY5DXXRgkz
vFmYptDeIWZiEmSU5xb5CXP/YcGV6+T6zh8Y0daYx8IZnKh+ZsEMb57l346MyLSpjknhCGwtkEuq
i5+HJkym5PlM1p++T+LaUk8gdhfxPwyT64CeRcwIGx3dhh3jxVIz02p/k5Tyf7Jqcvvt8RLaQ/ki
6VNE9yCAHo/vg0pGRyU2u6NyMYdRytYlbtxdCUZd2P7S8ti5/IB8/VzA70fGH7tb/RlMeWZj+MVX
j4T2kujwozScqK6LYnVbYAPJl00zI0ohdPazj6JD/WE4C0njEyhnv9U7ifZKLD8d9RD9xRPVLYmu
4WpEeDnwDkLH3GFV6009kkWyf0T1yX/Yn4+hJKTvDvRbyE+7Ms3O/BRm8qwoVmPxa/XI9vDX02i5
5HuQk1yzxOgnTBU37zflW/gZeqrbDMHSXA0EuxNFMzTmEKS3URTebwDKr9KSYyPVM8qsvdHIqfCg
GuEnR1cbzZuGt6MjTR5/UUUjSfR1VIVdg8IfyFD+VB2LlUb1c3APo3dgVO0keqK8D7pP5HF5yhMb
ThftiD7s7lOQaDItKuFFjdZ9dLKTge2H8jcBP04nk9BU9j66vHXpcpME8f2IEOxbSCSPdY6usQ2X
yiS3OVz/PVPan6UCULWqLRW8H6n7RNHwe6ty1vh6xBABWGNSYVMzFGUiu1HgQBb+sOFMJCXkeEmH
XGFVkgGJ5JmxYcgIsoMBuTz1ZPr9MCL35glZmb57D3QKcGSaH5+70zUVX4JkOYU4X31CJvGn9akS
eWBHiWZWhvia+qvCy8/DuP33GxMqk1jvUjuuFfeVYDCgzLXPqxFuqvtRpkDpcnR89Qqe8U+HToqq
eIA0r1BSEFz3EVl0yeAHvHSdomCqcPQbZfqELYM8UrH/2x4ZHH67x+bnAl5CD18gv59X0tzJZ/uJ
6NO/CL+5oHnqeXokqiH8J1U4DCXQRESNMd4D5Fj80n5Wm8IWx4JRWDYqYPp+f0n08SVEugfII7Jk
SRY2qfoy2V2OLr8e7OfzojpVZQK0P51V4BCDPVjZxfMMFCi84FhnTUU07OfolDjXJBlVQ/ZNWRKR
IvhoFoKl3tPJf1aI6NdwMJFqjoxyb/+Bjs7DydWZEtkcaY+um3x5regx5qWECTXZYuibTbHooHlJ
yWh7YhI5kQHs9ULRAY5WY2K7yKQJo2lUOOHt7lqjKHPaVD9zLWBH2OuJZut5fFO6ZOmHG22Cqd18
RkQcrT/TCZokOZaovJdIR7uHUB1IxZCKF8VEfgrbkFNTMB3hR/pu5XBjZFSiN2yjRGsiX7EoTF8L
cTeTtUx5xClDRcb/2Ifnb4Y9mbqkMYQPgIPjlyNiJuXWR8VakK9BxF4ihPSBQB9LFGNT4v+rreFq
C80oW0iJfvHkMHED3K87cqryxsok4rYk7qT+eUbeMPG4R5Tf1cLyO9kesGW0tSJ9lkyPc4NGUj5l
zdT5Gf22danJKeHtKZo7+SoWawp3OXjIKsqEbOR+HDHqMTnxwKmbQt5II4w4iVi8dhcvnQjEr2rN
xuV6qI6SoyhkQWUKgpQ9zFoKNrQOfrJHQvtGMeMYubFKcUrNoEBgTKLvI/alrgHms+zQgaMwBCmM
V4/IoFef7/aXbMXo6eefwGMt7qyi2DDcrBHoE9o62ncx3Me634+gHHl91cTA3jWPolincQPL+0D3
fu0wBUYq+oyKkRQbdkTyyLRg/Ob3WuE1kYaswln/4T6aNC14woHyxOp1+wskUwQlOkrKDFVWtV4x
q6Gy4AjPmUlzUgPQPDAVgCagvhoCEfPYofTioLXYFRlTsLV2uNdf5I51jRLN1szdxcQiVsdyYY3Q
3aCKNN6W0xD6HF7AKDABcO4+KUH4TCKZaYh6+2RgIjTi7npzhtTZMx5rRmdtsatyB8BKUKE7CEd9
Sw48TlwTOtITLcnXvPMPoX1NfgGnlLdGIxH/qftTGmeF5HEgJvtEkumyjW42GoIHtVhi2fi/WVdm
c/SKC3udOoTeVqFk8v5H12uN8zuAzMC1brI68LaxgyCWZqQbJN60kT5ZHo+fCnxlJLicHnMJzH/K
5wOFBiR5te+11kxi1BimXVomclaqOesNHyiTtlCW/ZNHzfQPKug6RQlZGvWVSm3SrLS59cfZed7p
BtEnRGnHVS4IgVYGBjiglIR1ShpuA5hplIMb9jU8JaCeDcRecF257gSNXlpL7Dbf5U3xmCan4DE4
70oTZy3sYlSeeVLTNhWb8qo3+a/LWGiWGyeE8+MgPyqcIjnuGFJeAyVInG6Zjd7XIOkI0ElFEuPB
+br6QR92MJzHbTAspkKzoIQ6Wr8kkPKbK+nwpjireVOWMVQ12sBbS9l3P2SxkZ7WKC0K3mtEbIwO
gi+SNzxYl3sRZX7sZw4ySijWxbbmRdQuHV8hBYPIyxIGlqSeQCUBCg8ipBl/uryuu8dJxujkmxRI
jt0RR4U0R4OObDdtdDbzxujq4b2shEmjOZd/HhRYA/hmXJpdU5oSYInggEoqjnVFHjI9s5FN7ZAl
3/9M1IJSs4JMawt6JP5KfbCsdyU6HF5oqr/QpTyrxR1Do5TKmPpTpBHyONzMUVRrQUhSn9CYsioM
l1Selp0nFgRLXxKDG+++lB2apW+KAdTh3waTu8ztp0VdcpyPWLCDv1r807G/5v51+wazwzSBJlXr
8lsvii/xYKW9tdyAj50Cymf8DkrO+16CMvo50cy9yhTJoz5lFALf7QcJvowz4dGNPIaUdHQtxpHt
nASEUv944RJrismWkBc7rK9DChCRHQ77udsJXtxk7QQu4ctlpc7PTk1NJ41bfZ/StPw4+fjgjEx1
UAdR4CUbza79/rTrFpuoBF9G4TjaQe9LEg+KnUVOOdFPb7W4Zn8qcfYdIj2qs88t0BG3IHXNfXXm
helIaOu9RrqEjTxL4TC6aQrnManSOSVJzt7lDfRY+705OrQmi76pHxj7dxUiJ1nbnDai9x5D+m3Y
nM6rc29W4rksOl9HZCTWEr84EBnwsbmRbIhBneStk38UbziYyjsG0SeTDeXxO77VX6E1eyZAZKAc
Q7GFCThsuWzT1KRsMnsdIJ7TqLxpmF90klsySwldZKOozlRHuaS1V1x5aCw91w16/4VuCPkievTD
DgISflE10h7PvMV1/AOwsfP6miUeyoNXhgyVaHhh1JiMJ/BQUl9Ff5TWYegzsQZ1MFrcRXdvyWGQ
gfav5fTkj88LLUY2UxcoufgYOJNjajDJPpFXqmimBAt5UlGZrtj92uHbGYfyhClDns2LkWGBKqly
zBMbJS6+61MXNApYWcsFZyDJOvI/mNSvHR2eIaVr49ZmofNZedcpHA/nRyeqyGjdD6m2bYQaqYj0
EWMSRJ5hq3lNE+S5jtHRQ4b/kVEIygibpOXfIjg6T4o3uZd8YOQGuqJRFfPYuVKknZpCMOU9F1MA
98mmaigAEL64FEe/eymcYj5OgqRHG9nB3NbNFTLktejZlhqKMfbn0rkfOcGURMgBzmXWVQIfxuIJ
aW6HnfOrfe9vpdxjcwrJrpsdU/lyJjqbXycb7b2bokj6pFzGxvrNk65KG6+cteaeebDiuk6W65J+
AnurTWSJ9pn+UMT9QlM+epM1fpWS1y9MhkviUXllvua4itaynVunnEbAxkbU0Y3aDqgMNWf7fYhC
aEzG0KbPafOQv8mFGDYdS8xzKOdwPUEiScjxxDF7kwjmKJ5+hK7aDJkxqRtdSBLMiNWWdHlHY4Ss
HPhKMJsC9YW8Snd+ilqO4/MrJ0/4GMU2ip4ka0AUlEnP4t5tLvYDWqjvWTiuStEOM1E8v2PzplTD
VY4omD1465qxEio3oU9InRVh3ibF4Ut2e0hh6x3EOtHbUneTcBCeQnWUJ/9rcXdK3Gv74N6ruKbe
XUaWrwSUG51X5kfdqZLZJcU+4COTX6SiXpiHZsLH5APpG4IJcTHK1GXREowLCQ0Hq2ZwgKXWZpDC
knFM9gMjQt+ZSNSvHp9rdlAEl3BYs26710c/BnbjpSo532drtgMs28OaYrS7Mp60YUpSsl9SFKiE
I/l6emYlMSUlPY7hLwrUNVdA0dh6CwOo/1EVKas2AZUhDjZNpYUb6TZo4US/8CejcbdEPj08FvKt
3NFPDkf1OmwhaT6XjKK/9tmVmxw/FeL6E+VMUr0hATXKtflK8t99muqEtjBRAfISjdQ8uTea/YWz
4PJRVAhN8v/TZWxhYTUp5xoVCw2JhJlKLdYumGg/ZXiqlZKkknP34b43U+AeA4/aGjEX30g7TvwR
0ojR6xP7uxR64CHRvw6/SJz0q8g0KULpSY+6Tb6/bWcxhgzQsQgT0D9naOpMzQRNPxakpFF9fyRf
UCLNBfOh/ciUz8FWz+g2kBfOVsz7lqkY6wNsMB7NZn9I1D5EJPmHnEJ45k0T1lJTCEJSL3sC5tWa
d1c77DzGnUuj59wI1ZGayoX4TB9H6gnCwkeBR/PEkY5zlVoiwXgeaZriGKBcUp8ntLgGyz1U9gmw
fDrq/pYjykrKzHDFjO7MdxnsriRiXDepIDeM++gR8/62L7QG6mU9oti8mGujzwrk2AhPJzVDE/dF
KT4HjYkg2mKIlbTUru1ASjy/k5pzBp5ECY82dphfTIpMjHaNr0Id2NiFm1F9O8D8jGy0qgudfEZ/
mHhWWtxmaQl0VYE4A+WZu+s2dFJkqK6Y5M7TvjUUSzXt/AcdqLq06ymUCFhXYHTSkGt4XmFdd8BY
j1ZpYA2oI0njya8Y9XcDzl0e16OTc8/o4RbF4BQPNy8J7XktfFnBRC+ZAqyVbpRbCWTsPUYusmt5
w5fow5SPUPIYgrQxLCJcsExUvtRNxFHNVVIzp1JWX2E6yuibnPgaY5xC6NCnIddz2efzGQTlVlEP
EZODod1tHjU7GpREi6DMk0i0G5PWJvvxPl7p/gWCnAcynShR1M4joQIlDRTujnzPPsOwKV5aAPRA
UsVyVk1J3zaVp3t5A8ai9FGJqbUazKk4Wm6QFGOobiI9MUp/yu8iaomdH95nlfeK8sFxnFVKC9Mk
5wCjt+6PlieXXNQto/y426ASCiwPdcTg+T4MzjJRIG+OGCX3Z878tcZea44sJ4B/hZ+Wv/hCwPqk
LtVQj0mJtCpESU7Cw1ICCJMCxkGLNYcDKF+XMYiapgyaCyFhquLcIBMYvFVrMCpBm8JlTCHHpFhZ
Aqmu4WQ/aDiYW9st1vtSSoml5iP+kM6C/vUlTkREaUdh1lBwzo2eQPuF61JbM4qUk9jC6JLw67uR
LsXwprRw5/ogrxSeJu/AM4puowo0z7VMgdergwJNlBjpbqT4rWuheLJFNYYa6dNz+mA9IRQ29B4r
pRz4UjlROG4LAK89qarPXVEYjvNn4Ah4MdSsWKFsU+71ZbMk7aNntKBOMzN0NMoYjoRzHirMrULQ
OmMvDd9bibfXqM4N+80bwCzTlNRUhjJ4ICkgxQYJ2lrJ49BcF2nppfGv6sDhf3knmYJ0BnQQQovB
0ZeSmEKqw1f4BCeB9ht1MdTn9HqzNoTDta4HORap2UzMG4CTUvMDa0wnYPJ9aYnvcPkoIzYtpY4J
PPjz/oxY58Ylj7+d9Mnaf7M8dL5eSwNoM4uhcj/F9NEe1aVA4ZKoDqR/nJfILbQz37ipUPb0Nauf
Uoj8nuxWJr1o82t0+JQGZpU+AMRv2Qw7XKnJ94SaUkpQMZArGo0IBlS19D0iox9UYky22ZArzYDX
8nMlg/TJnzcbz23yCmFpQh+GA/iJcWd+6Ba4fSQjYJ6sn9js6NWy+h+uDjbulBy8UQbzZG01WdkN
ex/TPTPvOqXLLBAdQAzHSZpP8TwlimkLsLAu85llfYLja4mXN9T7JnQU0OTflwclbR+w910yKbqU
XvEabXL5PNKMX3M2jicpTiV0lqnu7Ag7iqjdUwqmHNabhXlKicdJYiSik7Cj1IYaPa5J2wUKpE27
57PGvMwvvauNs8fhepIA/cGTypKZOU50AB8esKNEptM51dTeTsdm27tc9QqzzD0iiUIqfKq2x8rb
fuA6kMKA9ClPl0q0G74LH4ZIiwHBSXW+KJYXkF6bvef092/MIxnmAGaxhyD+jCYl5TWVGtvuFUys
z37cWQKxy/pGiLeKuGu3OcknUm3SYA70K6d7+xHIn+NdhrbXgZZL6solhtfVlJJUOCjoLya7FEu7
Kylf8tT82hFIfCS9y9ar/QitZqr64cqebhLlpxV5s7BejjdNHNfoF/XDl06SnUS0xKEtzSrWoTD4
hPDzSJEvMxoLw3F59R6l8ASfLyPHRKJLYppengV05zNCh4KQbrJPNmyBCCx897qgPZz8+KHsLGUG
nWH9lYEjTKIi/H8+CpqplZNBeJdM8QqgQzRU4AYwBUQsbp4hhkHQDHzzgFrdCOVZE2VUsgD0jXrD
UUgeARGsRd9FA6leRnY4hdQ8KOoqt5YQRKJiGnh4JiIU9l+nT4ocZs6nYSqhKUHONSkv46HyaIf4
TVb/VY5wJ97D2USpI3NElTTs862G0ZjVt/ld97RI4UgmTcSGJkujaS+qfcLeU5OsUJV9/wP+ydlq
xtkmNYKdhJBnDXnDN73JeZsao3oWxtOt3IxIWIlPbCL3xIEkRGslQXl1If+JhTS93qXnYMVAAj/e
CYHa8hZn3pxnM23ijIX3JJsvEz3XtbqiMVoy/kXTPaAgS4w2/0LimHTvjDLJ5zqhLXMUIyvcV4o9
H6nqjvi+JU6kKdnQqZa8dBC+6FGjXZdB1+r3J3K9VIMTGwT3DbKhVF8v2qgerd30enN3FG2Flrz9
1orOO6gGjdUQMhZbmZNbWvPWY1EWa2EnK2W/1TMie9/zsE026hOlUJ2hO+YotIXENA/pQsMahftv
qNz1uS8Oeh/qGSdJ8EA5reOhI3p6rGmngRFgar1KyX7IvHvVuE9ZoomuUXxgqPCS2f9R9/EMm8zf
UTFtBB019aOiLcHxMHpikvY1QWxuyPskeU4qtEdJvzEAF6Ilf4AkjJ+0Q+WKVMHC/c5yU0i3E/PK
mRnF65Q/T4btFAVYRE1QeqmDqMbTpBhWVOEoKmk0ybTw/KDYY+SrVybDQ6uxF4jdFD/GBSspRCfB
e5N65lHBhzCuEfkN9l5ykPPY8xSKId3PM57gkU3FxKkpGAohRb5NeMzyRYKODHUC+GOYaQlpcGCp
GHtLnn/mGtGnHOqSfxeb4WXK2YVlfQAdPu1SFlUWZY7RTHA0FfX/PD8TnGScRLnKISA+f1pMzp2z
fCDNV5EBpVFWJVgaVoQUntUP1aM2/lqrsFhfZgV4c1EpPM1C5M6U6kX0e3tNnEjvzX+Ro8FcCn4e
XRwprEqgnoPYcXSpKZrIaD+l0JXrknUvnbxGiRNhTNMyvyAjnbhMduBUtCc94IYnK/Jajn7QKWRo
Torbh/ElYx4X9iiGqRllJBBTpDkQV+E4cxJNv0/V58TR11fIvnNuUl8mgOeuITwa+VhFHuoyOk9i
zNtRhAdB15oAjihgfQwanSSpD+gJTZ5CI1KU1LU4w/nTclIdLSU7uX+51TCVKBeRGLU2/ONk5G4y
ylAyoze/S5I3qAl2aQRyEW0YR19rXgo6hbqKNgTzXholDPh+9Ua7Fv0ZB2JSrDojG4g6d3m7lqQ/
kwK6zhO5Rw95I3b3G4epiXBB0UrrM2igWLxG3EzqkGbYUty3qMvdQfOeiJ6at0a1x0ORU0+C07fo
El891tfKS0/3wsbhGooo+1Tq8eEqw33iK8aGD0FDd3YEvwoPFR8mF2bW+VFRChrSN0E6MCfy0wO/
Qi8YCmP0v+4rfNwjZ3xc95lVeAA9dJJyvVpx9IGEajOqfg8oRteGD22Izf+lw9rFH5kPvsx2yNBt
ttEQhHuFB1+uwUPcQElV3DWz+/GSzDw7g5AhXCry+mNnnXowYlIS0qTp5VR8RJadKKNjw9t7K3tc
13L2jx/HKYuqHQVg2Y5+0YvDpk04o8OsvKFoePGuA+BrengCAG0a4q2lwTpal3OX5og7P0VESXCT
XLZANXXwCZMCrGFc87PU/vkMvZJSKl/j4yol6lh4fKazE+476x2bV6NCC75WtC/7CQyNCaN1ZvZa
cyekD9DOHBq9jE6YncaAmz27isfoUkgUR9OdkyiE53Qq3wg1FSfX0OiU89Ff6zbFUo+d2ST630w0
WKmxJU5RzfwuQvWO45skMmGCVs6uTk2UE76SmulS5YXffSuk2Mh/RQPONGtTdl2eSRzK9ecy3dV0
H4fSAu0TMkYpcllMOp4KPQvzOgd9fh39KM4KEk6uRI2qCK8rx+kBLlYRJ8MqDENSIlMVipEzCq2Z
o+KbhVqZB+uYNpJVDey6ODh1JyS4yj1s18eLYl3PuKjjwqXutceaXzRZuOUdhza75vDNFqxS3adH
0yRwkUo1TFqOWygOF+JRoquiyvJ3k+vAh2wlSjApWfRh4joS3w0Be544Yef6xl0ZNjjHZF3cY2Hb
MuWhnK2TaQrBWKqVM+xcUKr4DY16M0lo/1C7na9BUokSI+NenWMt1GxMD3CMWnL5XWqVF0KNpgo0
HpZjo8clBXQzVxnxWh7TffVUgkvYBzIgOa8MVb3XiZ/ixYEkLUZVunc32phDZ9R1nJXgQfVTCFTu
foA7wyyE48yMQMlkpdMlBxIM2qMbjCaTcz8JT9E+oxe8vimV3zQtcjcPl87IHTx1kHqcW6SaWX3z
ZVKCcgSTCzY8pUw1N8v4eiL1SAoikwtER3sjZ86EWg15nePRUk+m0mEGNznuHEGKRw8zeoXDvyp9
pGsJj62lRT0kYGvWEFW7Gn88sFLVatIpvATBFd5Rdy6yd5U+VFdjYOUSUQKMSqRoZzT1asrGtJg0
9twAeJItiAYkjGIiIibRksNVvoI7Jyx0ej2Tvmfo+XQFw+ODcgSZPG/Cfs26VU/xSo7uBS2XzRt5
uuTJ8SWYwCgOqGynHLhdTdztbjKAjFAFRZrQeTOskoDaX/aIC9aPGzKd0fS7QVSTLWgHDni3/ixg
Eu/QIfo11JYvwLljY8hcyD4roJjEEYOJR6ehxHIw8149t/aakSTiTlJ2U4iV/E2lzEhTNV3JpltX
dXQ0fJg0lQtWQpEpXkZPI5pKBLta1kq4fKGyqHp8hqfar7dwVpD3vIpWV6NLrdaSp13rrAuNz9NR
Bn2NUK6mHELpPHEvTuH9p04zFVHmdsw5ghGsr1JS8gPJ/kKGkjbi0+WtgUJee5ZojqiRdFRoPTrf
9dl/5aYU0dZSzByCDvxFlHUApLDKS9X7WX0FjfYNS+wDJyX3Uo3tkVpQXvLNG1ghlOLOqLuGVrFj
C9+SvT0Jpoj+Gj2mrL/ogN9cLtcwvELpx17DPCLljJ4aD02MUUeXxzxdkBcCwDKNW+/K2R97+X0B
0mQW2ffvQ7DJ5Mvt8Zb5qBGSpwubLyXztdS//T54h/WPYd0aZzKLKRx3hK8s1VmbfEpRT5cUXDb8
0hJpgRSJP/VFVSYzT3F/0/mwFnqe9diqoUtZUv6mzAGWO3yEBteMjNpTAOswvgmPqk2ECe04seWq
YDICQATTxrD9KSVaRaqqohQxOO7hnfC1IDKjxrDDOikBEWC44rPCUDA/Y1c7qefbPQobbYdlxNXX
z6ldk84QIaqZ38mw6jA7gI8hDE30ht8yEc0TA1BNuJzLSIEvpQ8TVtOjqx32rai/6ijza0RqiR54
YWFbjRRAJmXlChUCRxExvmcOSBqxoHOkeX/uBOFT0yo8faTgkVBJXudlA3G1/FR1tc14dadB7xBT
smdJJOpkGz56WvrNdU+6QUdV9sZi5BsnPlH/tWjfIBsBEbDnyTMmg19YTJK2JrPsKLZr1Dn1oIkY
WjxSlI0RBtkM56t3NwhzujA1KWmxD1hN9P365S1uSsEuS1K79Qcccb5lHu06JMcj+B/HRGqSyLqE
YuQBTJH6r/LxnCW1QHQSf9ADlJylTChavJkBXH4Db8B+GhU4BZNQP6S2GXHYi9jACi2FSFZtaZhd
bdg3HzQKvp18Dil6SkY2N3pha92j++FqPwoseYZhFkg+ljGdHBUVlzk6aeGwFpjNL5s95su4N5lx
K07Fjc3U1FVD/C4RweUXYUs+BObkfaAy9jKFOzmU/Q9f4uRoaS1ZhfJcqWSkFdaVfj81cbXIT9+z
xtaa6bIXJIyaUT6bpGVEn48nM6YluLyU9mbJqq7CZD7aPy5XOI0ZG1DgkEPDHhAKyR8l7uaTGjfR
tZWnMnppAlIpaEmjcXJRZmQPux/QoHqXzTKYlBFVmEiXM/5TQxagddfqB4s9RW7jkmo/imjRXKMQ
457lW/EGAuojnESMmBJv7ZfIaGQcLDJgCJ+UH7aGU1Vq9CtSCWbrCzapCNNXgJsBLkbXlFbejCha
lmP5MtL8LkfIb6ESqM7kwGhjLZtwbXmPYmDS4qQUgwiFENgp4lJxXkvop/x2St7UKKSKaMorNYW6
GgmVhjip/DDEr6EC76ppnf+U2mkiiKAwZYsVOJrvFvlDm5Rn1EgmNT8gy4gpp+ZrGR3oFFwuRPOE
6LBqYxDXpF1ctBLJt3IyElNTAMJkLdD150opwvkWw+SNTP7D/GwiaOcPEjeXNZS4knoOolzC6k4N
XDJJOJXJ4w9TRR26zmt0TJEairngm2CBJtVCN+55p8SIMxIIm2agEwWvrwadekSTRsRR8JcvHlDY
FkgV1ClJ6dRB5YJpdVCOzBRjDGXy27WE5TdrlPqi6yWlxFpNrpSeS5m0GyaF7Dw1H4wS13U8v7GW
3dBmO7O895Gibk26CafW1fdhcpJPzS6RsCxNSBdRvm1U6EA76jRFM/FCLaTJ7wrljdZwPtjPMXKJ
EKt/t78O5FJLeKopuW/vb1EWMalQ87wg1oP25yVXyIkvQYEGFiDYv9HmZCZ7gFug0O121LfOdNBL
QOcp1OgGJMe1mMZRa8xqg3+2wagis7xC7NNaus5Zx3cdmaZPKmDFiAXxqUeZCm8KVK0lyIOh3L2m
1fni56TXd1w7k83ggPqqNlC6Q56L5GffJfz1vIrFqDXpKYEi6hqw8Ty01VsYfx3Ka5/9I6dT7OhQ
mTMc1aX2b5YalfucqPzYqPGURxT6f1tFezc+rjHTajooSeACx5vSqtAzzxiBtdZ4HwMzb2WwZkxQ
07m0TNr75NNjAETsoWl8FJx21iDaC3TGRH+0E9ZRVaa4qWRuvDL8fchZ09HQNxBFQdDSIs+xUkt6
eZM6AT5eHDB5T+3ykUJvGNMP7DINgfz8PpxDDb9r8PpEepfElX6jPxqPcixSrjD5RCbVb86gt/xw
U+IWnzr1403osAWbGh8UzhQ2k9crzH2y5BedlAEv+EZVUkSKDhnNPhI7BBsckilMeZA+wBdRX0sV
JKACoCzrznAjeajYnUzZ+tgEiLNRXte1eWrhjUXsCw+zKKI3nChFYSXRvMBa6zc71hKKdPJ7gE55
OmM/qL0SJnmmSNwP5oNSbPi1Rl0l5t/5xxHOdPaTuA5hXShEmkav1ltM4WqWjR69lovX5D1VovpB
U1nDuCGdSfjXLbpHcg1lGPyxeGsKhlPSbi+Uo19XKHYSGRi9uz5bMcZshoEYOtbmsrOAsF5aHubT
wJJGUmH1GvVB8n+syluRRemzeUH/SSZh+QMqH0h5ODrKDKcma8Ds1fY4wAEZJ2V7P9IJ6hVCugeL
EuZdCGhIob3XOvHcZ4bFwjpWkZM0UQ0Pm/41OWZjPtKtaz3Ye0IUvtlQjSxh2kWBI8U09KnQt3rS
T61wdtYd5LruG5x8d9HgMIm6yJNDBx5E6+iNr90eX3eWsbFXr98EDbozlDFX2axR5R3jPAW/dg/Z
mTRxpzrIaym9h8phI9L8yOKxfKQwmmJMDjXWktb2xOd60xvppJ012jvPz55GArKx3GE9h8XAWw2Z
iqyQXhBVMtr0oNVCWJmHw+YDmU6WMJ8mJfRTQh/+O6pCinAe5REmOz06rjC1Kcc3r0OoWa2fAPeM
zjJUC5lECcxBSEGkzq89yYMb4iH9y0M+mU8OXAa9ZB0OwpxpNWJWv4jijPLo23zXPISxjZBy7k5T
Ni8ZubxMZzSjHLKpDGv/tPskAqFK5wh/nO9wR32ro681lYR2uXzGSM4l44i5uayRQobO8Rnkd6qy
yStMpMz1Bj2gdf2nS+qyfahSbBq2W0GKiE3lfiS4w1m+x5Pw+0Q61KIdtLfyflUZKlksn9eRLH/v
6OBPzfIGUuF5s+5kusRDqlBkLsrVKtHciwVNFAMs1UeZA9K/Qd8ZvPetmyzoCvWwJid9KfyXx9Ly
i/G+/9A3QLUQFhQdtGfGefmabrPmN6vaTktQOjq//5+bCG78nf1SdMuGJ6u/NQX69mt/dlDgxjYJ
6jTkpx64HtSkMixDol2eA7fumlTDWNeGLPVywzFzFLeVUvYr8TsYB02lrBT0MFgMnEtIZFWTiogq
hSTBfA/kAF3t9gN3qqIwvLX8zEKA1gFlHNMEzoLwSqHNzpq5mCTSfhn5c6Qk4MpbYJMnSX/CDydq
nGmmpDKvjHJwvtMcqFmuJ5FRyCXOTMRSvMq+R1Z2MZLCc2bIyXk2QyHaKzrqjRW/6rvF9fgCEUtE
xrAxpvsziIiIWmuJlA1XzFTaQuGRIvWkk3gqUUodTqkn2bLhoy+7n0Bni16k0FCFXZ4RG3iC2qdu
xp4WA/fyTwCdMOjgOjdFVGp0zKxKvf5kdGIa07XUMmug7JxHlbTvwmBSfzPak/KbGhljhuFDi2Bh
fKTM5MgsqsG21oDJJ45Fq7AeLRnVMPZmW3GkYtpLEmhVt0cKwmEjxl/KgAIKdfVE96No/5LQ+tEr
oQWUgkAKtURsCer+zIqKtQI1lakqriomNItmd77ca5qlKtVVXc+2Z2bLcKUidtmoMMAQNUpgV1Ea
UQg35AwUFUSMrsTsOppJiRiNQQFSBLTy2XxV3IcfQeAc/BQb9HdSvjEF9OKB7kRe9Hv0KPaRqGP0
vRtL7W2AcsoWg5gcqab43Pk4mGZggkhCl+qodFRKhHetRti6MFTPmrXI5SrTph1/MgmpWeHMUGyR
rNwFG1mVcuo2/tA3gV3dZUmYFOwcPYFGLVW6tTMTah5+9MEHH3zgwYe/++TTj545f/rMudNLOwfp
1tahE4evvOKya268/lk/8MxnPfumZ0PM7vmFiFRgVmcfDLj/T+0Z5u7LOUIQRabF0dZPhv5a7mTT
v7sq/CCf9pKQffG5TmvjeqZYSL0Y8/jkb19kqqIeL80DcH0MRVuCryiVK8lzvqPApUlCzWRF0Gco
fnI6qbwTQsBSngdhEp4nc01K6+elQtd1085o1Pa+WiXgSWeRptp0ICP4g7PckUMqpERgdCmUglTF
xRdXQPX+a67xpKQQqmDViLXG0Pbh+syFU9/45re+/LXP33nv7WcunGpoScRKoiQEC4IqHqB7QcZ8
pToyO3rzM25+5Ste9fznvOjo4cvnczJSVYBhAWmXkbml2/TC3aTTFXqBmDplpIJCrhkA3PJfFvkz
c4jxQ5hwpndseQDSKOQhk9yGtJRi84w1SrAgAKlfdEwd5vBNGfPgzJL9uT4tbj1nrtEzHFkwh62T
QrWjVMcnxSSa9MNI1V+JV5yShZmADo8x+q4dIU5fyRX20LYo07YuHqXw3YtXZ4pNqlAoKZSUQVC4
k5agzF0tpqxKKiqoeWunPnfxzBe/dsunv/jR7z1y3x5dmJmK2AIsahSkYpUEXe1WcW2oapaLRuZK
dM3JG3/6dX//ta/4qS0+avcaQxakLLUqqdoui1AQZKXTvoY3b1+Dj0Cb4XQ19yGf/s/ztFDb6M3x
wDYzndWvX+mkApBm5lnr6vscEKvWH4flb5RTCItwsh4AjnQtsZR1jZIysImhBna4BCXDTshrm43Q
oT0WPCNQnS++RizFFMEtfIzdlD1n4zcmnXe2awBDAa9eEWrrGdbxolUVYktwUNGWKdSrGygpMYEY
lklUCILGquVts3243rPnPvfFT37qM5+4/7FvCy0qw8pqVRQKcZUd4CleMoiUQMTGNliCeLG0oJ0X
PvuH/smv/NPnPPM5u2d2qSHIjITI2Rmxu3KAWIc5UEluOGQgIE0V1hQ6fJwBZXjhoe5kCne3Acsm
JN15QmK8GR8tBYxcK0FLcNwp72nrcR0iDFKgVKetr2z2I5aS0RWN5krRUbqfAUVhaSkplagNTg/F
TDUmJyu4MLMbPcngTOYet9kT+jLm0SPxUxBDGICSuO9x+Yq10jZ5VJihokSkogQwDNpxoZASwMZw
x3T3e6tCCrEiKpYaqnTr6Ozi8sJt3/rqJz73obse+LohmApWG1GFM/wRhqqBEpHoqnfj1h2JKksD
USXjEqJGL9u6/Lf/0e+95uWvP396j2WbiUFCEO6s0wUYNtcjLY7MUKyEhZd6uVWxLgmiSlT7H66n
dEZCF/lCDn0UMTXKqPdzvR4qBF6YaLtXKaUCfx4XRSTH4GrkcWXa9U3QwvH5ZH2UcnQqidSjMZmn
PM/Dv4o0y12g2xhaFboqZnD8oe5HPt9JvAsIkYplQ1YWqooKxlQ1mECmZkDhhqSqYrXjo0IatQsh
y6JNY8Fs0NZgLaDLkhqgmmG2VS/Vnr7w1Fdu++ZHP/3h+x76jqUFV6zQhV0ABIZY4rYWVMviWMnd
aEbbyzSuvqtdmLRoZjOeN6f/+5//v8+dPfeG1/zs/OySuGYGa8eV1c5zGRKaRJcLpEzqfw5ZAW0e
WBUL908Qu9bR5SzKX0YjcNqfzOVa45UCPcCQc7/iqSfYGNP8vdxAbfUJeulAYmuZYk/i2aIsvKgh
+kGxlrru8uiqEF1FUcO/UKUUgBWrTEpWILMjzIaW0lxcnH36zJnHH3/iqdNP7u5eEBElNkSzeuvo
kaPHLzt++YnLjx05sX3oMJNRYgAMBog7c7mmEYhtZO/87oX7vvPt2+/+2t333v7gUw8ILerKuKxN
RQHjGDYuBwNZZVgiELvTSNsyU5UMQdmFKSKHWBVZApUx1Z++701ztT/96p+fX5zPuCY1YsFdbjg6
D9ZqpxTUQAgp/m7WVBVoHWwuuz0JxxoZS7o/DLTHtdwyNMp7WBetMNV+Qz/upcAgcAAeSytvFnZb
8+oiB66LOmk02MNzR1J4KVW5jQ3dSxQj0z+j3msaiNVNysiNP1PJWoGh6pAB4/zFM9++99v33H/n
Q49975HHHj594em9vb2Fzi0JtyNaJhJD1RbvbG/Nju4cO3Hs8qNHjh09duzQzuF6trU1m9V1rUSL
+d65i2dPPf3kqadOPfnUE0+eecJSY0B1xUqVFcvuUYPALOpiFwlpB0Zi1/HxcXLQvrpra0wGE5ml
kGJpjX3r+//oisNXvurlr51fWAAMY8i2jXIhpW48drAnXIDMUF/Sr8q+3YEi3+CblB22Kr/USiBe
I+lCEQtwECkk1YSKlqMjDc1e2jGGsi/AcUCicGRyR83gb7X3VIr2ZTNQrhGH08t32OO+rpG85CmC
KTuErOJKRA/U95DybUi6+jHVA5IRgmFSiKq/pP7NTgLNR2yGIVNsRdmFKlG7eX31FVErZHeObDe6
uPfBb33zW7d9486vPfjI/XPaE1qCBGzYcA2qCIbbyKAWqnah5xZ7OLP7xINP3QNi7aqkDgVEIG5o
oWSFwIS63qq5EpFFswSByDBZQAhs3ZsSUteEIjDBKBGExCEhtRWfpPbHCEIqTKRai7ISCJbQWFr+
5Xv/5Bk33nDyxHWyECKWTs+uL+1DmMWBWJb2bbU+vWi/7pb/0tCl4e9E/YmiU4xh08ctL/bunw+E
aZW6nrAFGzZWCqb44ikEFQ0gJ3PanmWaUcNKNT5So/3Q10lVGaxdJI29L19bNjL7CFISjvEMJBYo
OextT/Jm1oJ0jYNpm8Q5aRTL7Ty8PeLEDZLADo1c7fCenLvz3q9/4nMfvfPu2y80Z0GowcbABRSH
JXK4Pm5H82DAqrhmNYi4LbxI+zpa3G4HkRBURJVIVISIfY1NUoBEfVR3qLytLg/yWfwDZjyBwM67
WbSpqmq5tD/6kp/897/7v8zPUEVbZFUgQtLjlDLzqEJFrWC5ImQI90uoOhATnrJR1xg2nbJY6zSM
Dyz6lEtDRdFMhQZMUep5FPiXd1vLxJES+Y4MXjEJYsZKaG1kPD3KT/0IOxrYZw5DAEQGfe+1fUpm
cua1H1OmOL+p/Vhxm0IJogo3G3fbnWF1YWbVbKf66h23fvDj773rvm8s6WLN1czURCJiSbt9qqZF
h/Vvv31kKwKrkMB6OWSHNmzVfnsAka5I8J7kne8KJ7HQ3PJDYpj1bmDRucgDsNbOTPXlb3zhi1/9
4mtf9vrdpxsCk6rDNA3ywyk5lA3ai1FBkuqgjMAKJy+ZE9svssoR1f1m2I9abdhKj9oMFNqlr2s/
vxY+cF08VMoDM8uM7Sd9mu0iD/q4XoWrBZNEV4jBp1ymgu/+dYi1d+3pbSohTu7brR6oO/8bocXs
aPXYUw994H0f+OyXPnVRL9SV1qhglbTdzCJdSgIhRcbwRJXYfZEqmIdcxWHcCKW/VVMUXJ1uymqv
zbJCtBArCWAWaj/x6Y+/9AWvhKkcjJHUYZUORk86/cYjMag62DHKWtlHwSeXtooPRNr1QDQrJudc
oUdC+fB7rcNgUvg5nVmsZiKp3Hsjsyb49hV+Vzi0l0kzyFDIXkwqRvXcZTfRBkNBgFBDtZgt+sxX
/vZdH/rLh888vGVmNaxQQwp2GGZSR+xUb7iGnI0iVs9TZZhiUP7JcXDPPe0V3eAmyg7XVSpuRcgT
DwLAS2kqnt374F3f+e7dz33mi5YXxZBRpR7MPZmSbxQcxFcp8OdO1SWKPqnb8KNg1HV+aGfK+dx+
gxRsA2OAQjq7b+s+Kh9Cde0UTi/a8piciUb7TVF6Th7w0g09Jf/EXL45YpmVed6yb+A17P0VdjcR
LuJANgFRUhIRqbI67IkCBNsWHmplWR3hi/b8W9/+p7d85RPgZrtmoTlI1VqG6Uq0lcZCP2qLxqAe
aqA6fLnFQjcY1b0+5MxHqbrE05tVo5O8JQeC9FuZxAQ1BhcWZ7/w1c8979kvtHYJmoEMgR2t7EAT
iJQo1WoeX4WLMqMvuZZc3qSSeVQeZYhk10mVnH2ifvKLfhJLPTylBm2UDF04tN/Kw6/3BxooAkMH
gMmcfUjhJHHUbhw2nsVXU8hnbb3YY3Cdue/t3Sm8J2OUQGKFxIFlDFGjVmh55MTOtx68/Y/f8Qf3
PXznVsVKTQPLatSSIUNCTvptZH8YFbEfiqVIuVtpuTjvpOuMduOdoVYyVMEMK7YC3/Gd2586e+pI
fYIWjiurNoBQZRVjERK+Ak01zUSAtgl9IELOa5UJCYY9pZg7awsGbprvZFjsBd9YKoiRar3vp4TM
54klvgjeW+stDykvVTE5+M9ezFovKKnss27y3jaI26YMrFpUsr3Dn731429695vOzJ/aritLc5El
WVZSJkAcaasHDQ8UvqMUEGKQaq+VPrjmjRaqv+GLyvA+VK1+tOuuWiKjXOP0mScfP/3o5ddftZgr
gUUbR1grUT4ZRZ+1dtwobFWTL3VdsntJzpLS05tc9Ot6Zh44kiol3OULQmeki6MV0PdfPDvNb+jx
O7ofT9GNxxfRRtVIW4eQt2ZDj8YKKgHrgK5EqhBLIpWaHXnPR9/5no+9fUnL7S1eLHcZxGQgaL8J
qiRt6rMp3Roemi7EhcWHmx0Gb91nCKcs5Gx9VWjgfONgCCLaXFyee+LJx170zJfNdQlWVRt65KSU
G33Pj8JNNzINj0/BytfWGmYVU/q4mzmlbYQHL3WqyeAa0u1YSflh7Ce9OpCkr+ArfHn2UfGYzFby
yfYIBLhBYPWUUrGW7lvEqaAlfSuj7a830qCuaYY/fdef/s0X31PNGlZulktDxMqkpMoKUqiiUSgr
+52LodaKrtQshs0a9bg50Ra6+qlU0AMaL7zu3RRGcbBDEmn7HwooMbFqI9o0RKdOP6HUqnqC3Rrm
TAaQtzZJaSRmWOITU7B1h6DlPK+80X1U4OoAI85BbewOKcNrqUHGsj9k9vl+lJWLy+TBhDdBvkHY
G0qMGtZzgu0/yXMuQqJSG7s+RORExCipwBG8XRbTywuyUQhkqbtmhy80Z9/853/82W99alabJS1U
xBADRsUBdlVbkA16UsQA6qU9VkdJCX5l7Z4DoCKGWf2uWUy2opCV22vNUn4yhR6W1L0CoJc0JpAl
YoalvTNnT3WvTKCcVd+i0MF4s7R3JCFfHeAIqbxKSrQn4/dJB6Tdn+/79FOqvGzYcM5FoVNzpoWc
wltPSq+Vi4fs46hAtDXTN4M6tI6dtOQeztpzl+cD6gaVlvoepzpSxcyIGUEBZYerdvTN7rsJpKwM
4YaW9ZHZkxcf+cO3/Lfbv/P1nbpa2IWhChDt2Bqi4uR6AEC5IiMqfn9WVR28uRPhibUR3HW6Rng2
GGvUmChEBg1Nv5JQMlLxok+rHuKiHLonQUoki2bPaQs5QBPA/mLOgM5SnMqUpWqG4lPlJbsOQsM4
J05OWY2IwhwnOiybrO8y2h1r/ViGcRKCGFMvLyR5plLW0dcVWuWti+zITF7CachmyenGSyt7+Kuw
KlmFBUAKJgYxg1VFWefY3T5af/ex7/x/3/y/3/v4XVtVvbQLBok0mWvJFM4am6wPYA1DmbdSlnmX
J4yURvqMCZtm7koKwx0kgkVEnYcdEROhGx2GJfOkh3jJOw3/tipB0F6K0iY/5B5ROg9qVJQSvtlA
MTpP9cwLfeYdtTMz+AN5GhuP4UYJYwYV5WWIl6o0Tq1MgdtRBLJQZ08DUbGqWs0PXY6v3/HlN/3l
Hz7+9CM71Wxp585lC8ZpBE7Py1d9iU7/qWQYV1JSjCkjw65QDy/sydnYAIjZWaAxDMhsb+0wQ53S
FJSGK3qNoVsWyJbvpVab5fD7d5tOta82oB1G73kyOcyL+6f2fygR2R1y/QHVIutGnhx5u6VwAFGo
0LiGrPo6tt9RerpvQ5AajoTl25pjcuzPW4Wc0B8TQw0UqhCWhSzMjGdH6UO3vP/t73nb3nLXVFjo
QlnagZEyFSgURQXMJq+t/OFnrNbQUVfKyTeJACQADHNNW1eeOMnGids79v9AjiNDgc4DYjON3Ygv
WHnP5QCHMlHz7IOq+CYhy6PKKCobmjoH0t2TgfASwKqSQngGZwui8hejb8ywpdbqlJV01lK6y7HF
tGrfhODkPMAiCsLMVOJFaFhRBrNCiQlQ6J7szY5gd3nmre9624c/814DNlW91IWr0axaECDTWjjR
UJ4RV4hmBGu9qVFXAfsAEHmtJdeZwhbtXHXiGiYDtm21l67tMkaV6TMV+cGU+78V0cFbDKfm2WuB
bg4q1Urxqvfj6jnpHz9sF2peL62cfHsgzfh14ewT19ayGUJP+pGvHPbh1LQG76zmWhtRgCssrFqz
3Dk+u/ehb/35X/3RnQ98c8aGQEuZ9xNMkGklOEiU9JLuhQ14heOQV8KFC8jVq9MOBDYqFjQ7PDt2
8oprSIQBIleCyv5Hsev+cHWAFVYqL416uUblLwvt/SYbYCU/M5lUF3JEA82ggUPeuvPy6KQg5ZJ+
aYjL+Wo0cFjtvdp0jPdtjdxwMGt60tTIPR6xBMMCWepidnQG0Ic++Z73/827zswf367qRhpfB03V
CZGpQguIbElSQmYkMhIMKDxpxBNP62UG1GelljFvImLMQgZomubyq6666vKrl8vGheDWHWMj5a+N
4F3tv60OdsnmYUv7VyNeV3NkY6GMQg2gdc/zcpmODXDulxQYlfJdyW0qrCFgsp+jdZWyKQuplWa2
g0OH8Z2H7njPB9516x1fYNbtWTVfLpxBjjokjduOzh05q3oeuSS9hMrchdIQKT7TVA+IADTUvPDm
Hzy0fWT33LyCaXGLQPllbiSHEBkTV1GnsbUC9qVQzCjkXmQcMtYSFQqVRlMqYoXDyC7DT+V0msPg
Zz0eLr0stA4lxMfpPwAlFRFRUVGrtjXG64RZ+83iUCU96XTdMzPb+BzXIgBExTaNsjl0dPb03hOf
+Ou//sgn33ehOT8zNTHZRlhZWFaAmIHwiBC484coetS6ztmw1lZyKSQCFxAaEbLc087slNhQDES2
sTs4+rIX/1Azt859vpU/YGym8LWuMIb/+2pSxnCSoZpxdNn4QC45YFM0q/DK/XF+qqWft/qKSmpM
8aq4/7wOkU/DTmIc/ZyHt6dM4CYfNasQQYlbLxcFnAMniJkakla/E2RtK8utStaqAVSWykRQGK6q
igCwaRpL6sRcyTCrkjQiVq1VJgaBjBAvQAz3KGBagz8V6hyHnFwFkQGpVe1kJHq5P+3UmzvvP1Fi
ccA5ZharDGOtBchwvXOEzujZj9x6y9984v0PPfWdmsnUWMoCYlrpkLZg9I2VPM1QeBAY5WjjfyUJ
4E1ABzlRq8QakaNUb35PneJ6a1o2Iot5EIbBt/sodY/GMYzNaBVdRQkghlUnjQYowWhj+bk3veSG
a58135XazIjEXa7Th8sEgQytPwS4dbIWLaC0L0lHD7PKH/I+KimjVvF9Zk6OWrnRDZkiu+bb8pmW
3j6rGyej512hbmaRvo+6Fav1qdx2PbgFzqLzvBWwMZWqWLWkpCRq2GxXXKGqIbS8sHf2/IXzF3cv
XNzdVVHDZquebW9vb29tb8226+2tmanhJKYtqJkt5o0LKQbEYEDRQqWdJhhIScW2nAbudyajN0Ru
MxMltSCGkkFlXQqmtsFidmRmtszF3fOf+8oXPv2Vj9/xwDdBtjJQ2KW15Hw/ByoLmjEdaDfKFMAn
fBnaIUpXnJGwQzQ8c9Q/o4a2OElvrekd18k/EhzzlNkIiFQNMwlvV1s/+8ZfqGhLCFDuyL3I8BbK
9RWGv/EjSdzXu7rUissH2NkpB1Ac4MVciltbF980GejLLtJzgHKHIoiZCGStGq0662Gy1sJQVXO9
xUu7eOypx554+InHHn/k0ScefPzUw0+dfvLi7tn5fK+RhQoRjOHKVFVdzw5tH7riiiuvuvKqk1ee
vPyKKy8/cs3lO9fs7ByZVTOxoo26/1sxQOoID6qELgMwfWEEUtsQnA6htDbGqmBSNNSwXahWxDXN
dqolFg+euveOe27/9Bc+ef/D94JkZioLERVxkU7h1UyaCc1e57gTHSuG7cRVlMoXw4FvH23NN1RJ
nNw+lI1ZLug1r3jdi1/40ounbc2zPh/LqMoc0JpfmeiMgYj5+jw1HiocWl26GJTBOB24av1+LC72
Pyxfr32Q8j5b8ZaI2oKLyGHwwWoJQCNLYt05MiMjZy6evuf2O79625fvuv/Opy6c2m0uWFowqSEG
lA1gXJVpFqK6UJ3rk+f1/ifvxF0MogqzI9vHj25fft01Nzz35uc/87pnX3XF1cd2jh+a7TDRYkF2
sRCotQK1DCMCYjhMHFjZ1Yeq4iq0ipVEqDEG1TbP6mphF0+dP3X/A/d++bYvfOOerz19/nFLy1m9
BdKGdkVWlqyt5rHznoi+iNaRZwih0LUb/36lfOCaKmuMmToiGAAhVUDEAmQML5vl5Ydv+IU3/rLM
qUaFYVY4CYLLe9vlh7l9QjT6lirP/4yq7ZSMtw+2mb1/AZAS5F5e//j7lgdNKgdMiljGa0AWr+3q
TKRM240BhBvL1hwC1fauB772uS/fcte373jsqUeXtCRaUrWsa9TOlosswKIuI2FuHWna9cvYcpBd
Vd3dO31+99RDp+/54h2fPMRHr7z8qsuPXXnNlddef90NN17/jCuOXbuzdbjaqkBgGIAZUGk1ewAS
64zUwSCuyYCWZC5ePPvoI3d/+7t3fPe7Dzzw4HceO/XognYrMjNjlGCttbBEbRwDwelMAApWN8ie
hDURemnaaapg1BRE/SRqo/HiPk47OLVJkCEmUijUcKWi7o//0c//5o0nn717dllRDSJxFTBJvszP
kAR671JHVE44x61gYqOHWU0qqId2ESVHdEnhEIV45G2wUhTztQTZCuudEJJXLn52UIVbChNUYjo6
7ia2nQ6wMrW+Dq2Dl8CaQ5htV3fcc9snbvngV2//4nk9Y6ieVVsGhkiVpGtugF3jQAmu09xTr0nc
Rzmgbetsb6qaGcSNXHzoyXsfePIu+53GULVtto8fuu7aK6+/8oorjx+97PixE4d2Du9sb2/v7FTV
jA2pLK2186Xd25vP5/NzF86dfvrJx08/8ujDDz925qFdOc9EFVVVZbaoUhErfQlhAOZO54QBFQu1
Cp0ipXfVX6AE4uuNRj2OxmqBvkPjkOGViWipD8z7HUWHlWDjiYYwEVfMi2bv773251718tftnl0Y
reAqU6OqSqLMaC3LcvtXo1lMNzllVenkZdC1xRDV3lk1oVOF1eTs6VIAiADyBR9G1LhwAV1qSaBJ
Q5uwS5cndlzSjlhB7FaASZkBoQZGl00DosOXbT+5+8Rfv/u9f/vZD12wpw3srGaBLGSuaoySodqL
99yOjtw4vjMEbbWEICCX2oMAEYgq0BCAGWZUKRmrdi4XHz133+Pn7tf7CMQVVSBToeKKiZnYEi1V
VBXWSmMbJbG0JBImmGp2qJqpipJaXbpGTzcUZ6J2mo4WCmoBKAPFjrjdmy0FiIde1dzZyEYO2nVs
lDYzpVC448G2Sapqjdm8Wb7iua/9tb//W7IHiFOtF+lEO9xEEiNfjTEUDn6FB3Bb57b8R/ECbBiz
kNIVqFIKzZPD4P20o3z9reHxTt9HwMt+OzgZFM9+1KnLvz3z7oL5qLNzYHaaOaTKWMi82tJqG3/7
pY+866Nve+ypR7YqU1UQkJC6kQVUSJioJrhBirT1FikgQqpo1ZIHgmFtU4VcLkREKi4DYerEu0xl
QWoYIKg2RI3V+UKELBHg9Ekc597UIBgjrGoJBIFYcRMeF2aESElEiVSNcxztn4SqM9RRMgr1vJFL
3Z9SbO8M7buw64wiMAdN4r/jIzkFSJh0Vm3vLpbPvfYH/9U/+fdVc1gsGzKkJN3h4aQe3eOjbLYy
LGBXnfu+4vRsyEYXyf2HjVKcal2M7/67zp3KVE43L3WAZ3RzLumvtRLjS31566qutP1C15hxZQqT
xXLnstljpx961zvf+vmv36K0tzXbaqQRqYgrUmEXMNTZ8VmQSjsR15b0Sb1uGANOxtRH8RBc8d85
jLE7J5WMw7sqiEkskVpysCP3c87fmLg1ZVUREacuCBjtIC3qKgYXS936FxcgpP0oVXK5ADpNebWd
AzpiMtIDWE+5TFKce7gOcpUO1NuyU1UjJTWgvcXetSdu+je/+/tHty9vzitTze71QUCuO8OkZJSU
yNIgzmas5XrZOYeG6SBymphiaTSjHIzhD0JaeAMvh0H7PdZehecrFNHr+z4EogyMKOO/fuB50PSu
aPVHO6CvO/o7H3NWiLqtTZabIye2b7/3tj996x/e+/idO1VNSo1dEBkiQBgOLORaAhCF7Tosbq9D
iUmFABJmYuiQ+tgJJ1NrHuoek7QWnK1lqCHpsLzEziG5/QpRQtOFMOd97DhbAkDAtju9WJ3GvCt5
mMgZIQvcj5N1MUhXeo+Fxy3Kh5JRT13tS5EAi1jS3JwQ58+6G4pDXKiyUGP18NZl/+K3/+21V9w4
P2MrqhSqokrSwlGddAy1AtggpOXMJdWWHt77NKp2MIb//pcz/VVmdEZG3oQ5ZYA+nfbgZGHkXhcy
34OnC0+wlCPS5JyyEPO+esfDKW/XS+4VAZWIoZDWhI6IGiIBQcmoQkgbXRy5bOvTX/ron77jDy7s
PX10e7a3nMOlEdQATNS24aQFIsOTC/anBIaUhBQkPdm67eO2mKJxYQbXFR6doi7GaRub0HaU4Of8
fl+4/dT2/2j/da3ju3ZDmb790HoO97465MuM9HsWtFpLABO0UFR/pG3Qa865cMNjPLr2DZW+CpiE
XMT+UFbatTTI3NSQkq1Ia56Rnf3zf/j7L7jx5btPL2YwUBEigU+XcY9TBBHJzQzFLJ5lt34qvbJ4
X+5IsgeUl/zYvy13COf1uuUTJr8lU3WChhSe/RgT5oWWJ6WYUp6cG1dYqQlj2OoWQrtz0BoPU9tr
M0qwAoJtaD47xO//yNve8YG/ICy36q3FcgEYXXUcxBNXK/FKLn3gfgYb/YSRF3EuRnscqMHxOyKI
FejGZsw4N4BNRNxNg5Rgjc5T7rji5I+pMrjGbN40v/HTv/Gql/3ohbO7NW+ptPeglHz4aw2vY+WI
DH1WeHKpVwfY6I3iU1L90YMcEkFGMShVsW8s9Fk4Ey0UVyvh76XErRGrCu0q0WAQgYTgZNUBGIIR
S8QivMTW/B0ffNtff+rdM1MRqBHLxCK2T8hHlIDCpuxaVY1P981vs+SDKniwqVOkENpTPnDMYUSK
t7Sf1WY82kM0QL/1/RzcUDVf2p98+c/93Bt/Ze+8NVQ5Wh2McZPE/idH3q15eOH63WHkzZZdCabR
dMOH5kQ1tNaCBQ7fQTjvjxfnQYtHk4fHMGHezxNcl6id8cAYdYXWMuTNfFEqU3MagKQKEBMxjIBE
hcDCItyYHfv29/z5Rz7/HsNoiFTALQccCtfmWW/aoJ6pUGaR9A5ZGDrblajqhJ4iFESuzcwpRzq5
Yc1eWIJtIFM5at6EPt1RXPUguRbnAe+YvYMHYgjLpnnWlc//h7/wj2mxXauAINYqWMTRZDWjcrmZ
SGlC7Usnf5I9RYLUbqdLKn3iKJB+Raw6ACX4Vzj8/bgkvqRa7vt0QzuoVnQ09eh2phIsQCQMW5EY
EuLKWFqamVC998d/+V8/+vm/rio03DRkO3ChEDWOB8oB7XZkXOX/Roolk/Lq/ZP9hbVE10OR3BT6
OQU9XUuObvJmRxYA7ePtGc5D01SvEJ6U9XGtH+130EoNT2jHbP/aL/3mFcdO2j1iNdziK12PTPwk
K+ZQ4G9A/3+FdtBJJ6GUNzx7rpjw7R8Lw/n6fs0YKXV2w/WVdFw47fNA35HhvSqVaNYe7MA7ShAb
STgXqiOvq2cWRZcyKVRF2IAdSo8qEtk7ctnOw499903v+INv3vvl2YwbXZIyyDAMqVVdMrvBAGio
FxEFAQ+yg+4kz6iUFZY8Iyf1VVblCZe4ti660iZdIPtoFe3RLSHUOMV5jEpSUNplJKl71ZMRgjnu
aljWJzXDjZdTmyGv5YAWf0NEdVUR0W4zf82Lf/z5z37hxbOLimYgUhKCOGRDzIp15D0ZVkIok5HS
tOz3+Kn4JRiCTBOdlodkTbi5ZEPGdiCGkibweSLFOYv4n/N9hgUV9qQnfaXLGRWjvxqZN6HTggBp
BadbIQtZzLZMvcNf+san3/7uv/je6fvq2iztUhUM04611fJKQ9X1kECtkJiGdxHu0vAeI6yoAubK
KLTZzgdCh/tzOpPqBmqrP2SH91UXoiddUlK2a5NWd9FNab3rV+2FSMarv9++OursdO32QFdMvY/R
lvimbKW58tC1f+/HfwmWod1iWaUWm7Ca89YGXWHdF9SjmC7dCokDrKv0lEc3QNmUB4Lo3pt0F4ol
40U4xrUGUoUdyknlxnVT94zgkzfHbQOG+v/KzT6YYUVgF3aptWwdrU6de/SjH37/J275CMHWtbHa
kAJUkSo7809SN55v0x94jzXt5z05nY1L2aU7Nb4HnFNELpc9DZRY4qhAUpdN84Hw1POr1z8Y4m3j
EuhRDLm0yhB5hSpwXR1mBnihzatf9mM3nvyBxflm2zi+hShROCkO5KLV18zbJ+TYEVBLtlWVATUc
bFYR+lJEoTSTqoPezk+u0g0A8pMutGtNQDwwXhFgul8EPaK0+wNHAOWuWaDt5gR1GF94iPhWXHD7
UL0rFz75xY996G8/8NDT922bGuwmZczMai0TqS4ZIGZRVuKWz9AVwO6sDp0VhssDk2KSEYRuYnbm
v31kkQcltuXR6wG7IlVT3lCpanpylLNWd7ZkTQ58UDPFJqnDUBli9/YPzY684mWv0cWsgnFzcKV2
q7ASK0lsG/aWdiUj4AR6RlvtgpXYHlxaFIt0q5HfJBARnjhTOCnTqOVe1Ji4UNvJB1yOgJ4xeGgR
78b3I50Ue04FnWhnJ/xXHiqnHVRAWr1Bp4aqLd69grbsYyiLqBVLrFaXVcXGVERkbdN9V2t2bq2I
KJyCoesYGyKjYJiauSYh++gTD3/5y1+49bYvfOeRu5UW21VldclEEFaCqHWRiojdpWnXhRv7CvWo
La9PIQnPzzCjGeHZ+nS67+lwVtSlVwjs+z7dBShGAqQeqh7DRCLjdBK+RL+q9a8//8bD7Gb0n44r
Gw9D3vKViJCQ9Jy6lV9Q36wg7idIDsRcMc2X8xfe8MPPuu652EOnWdBCSd2/Ee9W+tq6BLBTcIpz
gHAabLeopXgEBxTjEAxGqIUdjckCJGXd46Wc6rd4Nta3z8+2U+nxBhjC8SmNXt+P1YltdXQpKIko
u9sSIQgMz7ZNtQU1Qiwii2XTWFgLYTZ1XddcEYHUOCFSJjbGcEVCYnW5u7jw6KOPPvz49+6+/45v
fOvrj519mElmplYi0SUr1GprBrEaefIAM9atmR61CpcOM0Ao9KgpyUB1HYsr+OrN0+9CJrjmmvvO
DQB4I03uOETT44VNQhB75rDjsdEASU5e5utA247Z2zglOSajJC/7wR8+vHVo9+ICBu10LJCb8Hrn
6Jq5+3cDHS6ntJzrWA+o3A58gwp5cv4ae50TqKLhJaFENTEl5J5BYUxav2e6zq5HYxwemVRhASYG
1Kglo0SERpul7JoZbR2qhJtz58898eTjjz3x8MOPPXjq9OPnL57b3d2z1q0ezGbbO9vbO9s7OzuH
6rpihuFKlZpmef7CuTPnnj799KnT5566sHd+ScuK+JCpBFZkKaQAWLltBBQOt30worbanuQJ3CRO
jmm6XD5KJdtMg6Ij0kl1WbPbsX2dGCnEAFARtjDqB5u6x2jfYMWScRyP0UwwvZu6i08aHbn/p+M2
KCtphfrGG24Ql1Y7XmDwQV410Lv4rkZPkzYtZSeBZsRMIoqI5R7hKXWubJWkazkLZk5X9eap3jhf
+87iZvjDqPN6EbcgASFxj4yFlCAkjgnaCKDMYAg1YlE39SFcXJz9xh13fO1btz7w0P2nnnri4vJs
Q4slWRAbYnXM8JbWJE4bmdvBDvx8hYkNM9fYIqhKQ42zu3COFE5wWalIEKe1ahjFBRFKpDn+7Hw9
UFh6IQ9Gb67jnnMfk5TpXR7+Q2u68uYjV3Q+ONpErgzh/asDr9JHJSIVBbBo5lcevebY0eNNI35H
PzwPRgFlLYXyMjTyNG62KACFuWWmpT/F7slJLg3fJY94PEO4SfQy3EieS2LQJOatENaUt5MnEnEn
EAEKaZwusQgs1Th0uDp1/snPf+6WW7/5+W9/98492quIK1OZGTEZQ5USSASOi9tDYLRlTIoVANzZ
2kgH4xS12qpnONo7OtBZf2jqVPoJT1Q4CTIbHUJ9JFprWWsw34nAMYZJEMJ/CAlOKZCyOknGbvSj
LUtlhXnTTDXk4q/fgOwHc/uo1HyEW9GH9HOr0YGtY+15pzqrStuzQ4e3D6v0YthxWFM5/W0DpeO8
pW34UdWkEc0IypGBw5V0/kdtvwwhfvieBhvB7/+VWzCnnIUybvFrEdYcbqO3XhBWEjJkIO6ItMJL
cwgNLz/xpc/8zac+eN/j94AEUKdnLFAr6gQE1Wn5tqZRWBG/QW1apKSdV68rKzpFhW6YrrRSmIKQ
chTWMeq2UsCryLPe/H/ikIQl2UQJdjxQ1NfoUgtF5lmpn4/ysG0Z8n0yWXy/h50GVX69TTL4VmiD
tOpxVnBu1KZxHmkO/oxWfZJ4Z3Zoa3aIbCmsJLpH6CBYASlvwQgbPl/1TbZsNg6T+QgVpm3dYG/V
qE4l/6khV+oEGH3OZnqPLusZ3JABV0wNiISsFTRbR809D975zg+/7Zt330Zkt2ZVYxtlaYSghsHs
gIQqil60odWz0b4FoLbvRMIzFYaqEHvPq8e1uRmKIC2rFk+Yu2jiHycaHKSuA+J+YCTilyKj7BOJ
g26U1vZiMe5QINVa9vrZhbpXocJBjLuwtrdy1DWz/2QR8W+n4yqNfDzUEY8dwtIYI5Zn9bZBLaII
XKoS5jffJxW9KLg8PoZPtXL3T6eKBoW1ZJmG8GstbNNMttLDaLvZ/TK7cePq1qBEbBtdmkNgI+/9
6Ls/8Kn3npmf2tqaierC7gKkKkaNExfVXu2069dAB/KhHeSilYBXKPtwcGIWeFA8170ReDpCKcxn
aGHSt5k208wsrNMzyWTq84ccNIxS48zql/XyWV2L0zPZQORgHKa+TH2xHsPY460zlHRvSm03Jvv/
G1+//K+qkOKUr5U242eu6yrtF7Z+ACoEdI3akyFZKSPpULYW0ffFAaqFVdXScvtE/fiZR9/ytj/+
wjc/C9bZbLZcLgDu/K+qjviiAiFY7YAbrbyhtg1gOE1BN7AACVTbprRyC45RkG2llzscf6rzlSLK
9sfvqmxBzpyTmUP73DyEfzpHjgPSXMoTypOvKBdRrqrPx1rLvTJato/wLCnMfQiSiQ7jV5/vpXWT
ooid8nufDbEqgcxysVwsFhXvqFjKls+T9MmDyjYyU2x3p9Xk+ti/UE64+TM0k7zrYb5NQFMyPZE4
MhaxmqgXRgedU00ncmYefiCDipKRwye273zg63/wlv/2wBP3zepK1FprmQwpDBjSA9VUSBWNwoLq
liIDn0pJuoKBcD/OlfZ7nauBdX1X1//uIdOI+ZSnHIcy/a8wFwqnli4ebSArM3iwTk6WyMccdmg6
cDsZc+9OVo4pOnAZXLmADApGYWYpCYIjT/conCebL/dyE6G8ANDLOmpPrMkczyO4tmrXCmzLc6iS
IVrM5/PdvcOHjyspdzfudxj6Km+k3n1J86A8gq8q6d1ukK2ExoThrcbvVhmcatH1K6FvSjpisHsp
zm+EWp1PB9t1HMB2tAEIdfyFlh0IhZB09Y+4w0pXwzcwwQ74vk5V06UjLOo8zLXXhGJmIWqsNYcM
b9NHPve+t773j3fn53dmW03TGAAqSmIVFgCTWMuAMosKKTM50XfbTwF5cP/aMn9oOBbofCDa1pAv
3Z9u4fmYQ4QUNqwkC8RDBkWZ7v38vmOKQEEauk+kW7m+HCJYLS2JWtQCHIQcEIhTqjba+weSwqgK
WjNQI8TqzM7VVgaqwjAKhrLCki6VRB28sl0aqp2FD1J5t/dXo+7MtJYujWbm4xRPh08+pz2wujbn
jYTe1guwQnZvcXGv2SXT6rWOdop7I0ymHyQyg9Ys/dLNGUnlE50lgrtBmSjBUoC9dQVGMyXxRJbE
0UOm1+ns6oo+DKjbfAoWZ9vgAlIbD1pD4vaVC6+sL115o51zG7ozVjvkmBIxG9fToV5wR0lALO2c
FqwQVWmYAWJiNGLB5vCx7cfPPf6ud7/lli9/VHle1VXTLJwthTPF6Rc8mEXVQ9t3OuHt9a8yO+0p
miAR9VogOonli1dDZaVledEUV6BKyIylRzBujlV7e9UyjEKhrC3HxSnRm3ZXgYWUyTkRW2f1I2oW
TePM7ltdfiKQVjDu0OhGg071XliZNoO8r3kwh0AWP6KlhpKB/N4qoClUSQz4wt75C3sXiEFKYIhM
QPz3PwVLATWHQdP/4XWAiH+H/aqheFCvWM4ePlfJw6M7KooT/EfHOdJWXZxYoV0vtiOJumxCO0M1
7gZK/SNDOz+CQmkla+5kz+EagYJ2LdWqtGyEKqp32NT4yu1fescH/uzeJ+44XG0tVRtZgKqWnKFw
uZX7wLi4t79YR6851hXDvmt1SZS660oiYCWb79xUCTxBQo5ihJiM63EpAyTisE0kTLAMC0Pqumis
pMaZfShZUbXLuQio2qbDJ48/86orrjx+/LLjR48d2tlhY5548qkv3PaZC/PTqFVsO71ua9Z9mKMc
iKLLpCRj4nrELWVm3rO75y+crWuez7tTdthEC6mT+/SV2SxmFbliZIrD74Mzl/foxT9WlVo+U1uD
EIGMc4XAUlmJmcTNBNA5pYFUhYWcEj64Ms4yD87qigWqsF4poa07lWsZ0CAWtnEBzgrSMblqUdOo
1tumPkynzj7y/ve/45Of+/Cc9naqem4vgoehTQeYOtC4U8PDt2BHTZbAgGHz1+83jIFRUNOhbE0+
6GAkH7GiFKetLmOd2p7kbUgURMRCcCxuhhBZalHAhhnsQD8NNbpUEhBtY/vEiatvvPZZz77pec+8
7jlXX3H94e2jzMygra1aic2OufLkVW99/5ugQkwiVYejUSlip13yBV+UW3XgA7QQIHZ6vGLlzLmn
6prmuVRUh065m7eig+gTFprTw6iqwLpLS4Dq+/E7z/IbPKIKkbJLXAhtqcakEHcYAqLSLBuwVJVB
ZUzlTDWJlOxSl0vRhqRZihKRMWwMWJWIrZDljqzNgCix6+FK643n0KatixkTQEIqRKIsZLni2Q7O
z8/c8smPfeJTH3jk7HdmFWZULaUhpkYVqKizyyMSVQEMaIBYLZEEnVRpKdFwWME4UyuvU94oOeIQ
6L5gGIpSSQQHN47ByHwJNtJqj7ZJKhOgWhMtmr0FCajepkPHjlx2+dErb7jhpuuvueH6q6+/+srr
jx8+AaqYZrqALmmxaKySNaah5fZldPLya9CDN6HiWrj4PllapoZx+SFsDKztDJWVwL3NjpJ9/PRj
QsRgVeXQ0mr8RnQ0X56Ul0j3WAbYopG3tadIORY/qcor9o1VcvcjGj0YyrALRQRxzrOAkqiAWEWW
s6baMtt1vbu4+MjTj5w589TFvQuNXQpJXW9V9db2bPvIzuEjh48d3jk2Y0MWYrVZWBFLpIYrh7/p
kqPV4SBkSEFtt4GsqogVCJuKdqrZFp4889BtX/jipz7/0e88do8hrqutJSxZl0UxwxHZe+Ee9W2p
81JBrgohf4zVKQqHI+ESbHFIC1jXBXSseRxctnETQY3MxIvgf+46UQkpGesKZeaKLJYCItqi6trj
J2+8/lnPvP4Hbrz+B647+cwTR0/O6kPawFpVIdmzthFDwsQ1G2NmQqQWwkKkX/jyFyxZA4jCOE8y
l0dozn9h49N31HcPuz+T4OlwNAkGqbCq8z5RYacPrUSPPPrwsmnaBr11I5Ii/m0PtCTS8jtt2W3M
sbuLcrPGy6Aq1o3XUJ7qEoucxnuaCiI2KqKqDFrqvKrM4cNbp5oz9zx6/7fvufvOe25/9LEHL144
v9A5tTNKAmrD1fbWoStPXHn1Fdc847qbnnnDTVdcftWRnaOH66MVtsSKWrKWmqWodBKBICHHuhJ1
oxIoz8zW9paSXNg79/AT3739rq9/7suffOSp7zLprDIKWoqSGma3KETFwWeld2iLjl2TIcn527l4
27qxc0gEjaKc0YncxSERyeM1LhWQE9kYeSoUaggPwc1eDGIiJii0mRk0y+V8uXeYTjzz2mfdfNML
X/CsFzzj2mceP3Ziq9omNSS8XOjFsw0UYLAxBlXNQiRkGyVLTAAvbHPo+Nanb/3ord/6wpbZauyC
fSa9c+jb1EZp/5Khec72GN3taicdSDY549lTTz95Ye/8No6oc7AOQI/Z0URrNVACoUipIOTJleHP
VOUYn++n+rIHOPTehLrD37iE3EqzRLN9zFxcnP3cl2/9+Bc/dv/D39ldXgAJExkDQqslyMxWdpci
u7tnnrrwyF0PfqO6rdrm7SNHj11x4qpnXfvsH3jG866/7obDO0e3tw5XtWGwMWxMxcxqoFZUSESs
NAI5s3v20UcevePub33zzq889uR3z83PMWE2m1m1VqRtbasqKwB2uaja1kzdJVEYa9cPQAk6hv/1
ZZFT9EFZYjzSiAhLaV0Hr1HSpHCRUsvQ7WEl4KEKlAgzrsWavWbv2OzKH3neD732lT/+7Gc8d3t2
nJa1XZDsyh4RERkSAmrTyS4zqUIgJAKmRhszw9xePHT54dvu/sJb3/8/2IiASJkBsgoioRVwwdeH
1WLbjw04SSkZP4oJUbqLMcZ45wHTalcLiBttQLS3OD+fz3dmR3uipWuzu2UjNOk3VTz3HKLkfHpg
zpop+FWtK5N8UAEo/Wljtm8bjx1HoVV5g4jW27Wt5G+//LGPffaD3334viXNZzw7VFdWlkRKsKqQ
xmmBNUxiHDSYW/Xcxl586syFJ888fOf9X+PP8aH6yBXHrzpy+Pixw8d3dg4fPnz40KGdqqrcyWyb
5sKF8+fPn33q7KnHTz3+5NOPXaSLFVU1m7oyxNToXKwww/W3GVhq40DJrS1BO2gybn+hcx/WkZZc
5/bUF9YeykI7DFsROCuPvQp7QCHeJG8VO0iUunaWdldYon8Sa3woERuGUHNxOb/y0LWvf9VPvfz5
r37Gdc+ama29i/PlYknSGK4N92KJULIiFnBDsQZgUlYyQtyoLqU5cuLY127/6h/95X+72JzuBAYA
cRNUgYJcitrt9hGpba1aLNCoRuFDWNcvF0qEjvbVwWmtNNYuGbAt/LrFtHHLDYqLZo+gSCGtb7Lh
mFEijJqRFPWAKKHLcUlTIYyzdGFiJ2pBoo5g3pBsHZ898Oi9f/XBv7z1W59Tmlc1trQiEds0DipL
xI7U2ePWFW1bTsUqhEirilWJmUVlIeceevK8fVJopQ/Yj62k3fxE6oAklR5i4zItJSVrncQyO91B
IoCZWFR0lc1xp6bR7thOsGosdtNqxauCeSVE4i6LueU0pWwDwqrbG3UM6r5YmCjh33SGPL02zSoC
qTcCGTy/HpTdzhhBK+yfEFlASY17bArda3aPVVe+8dVveMOP/uyNJ29eXqTFedugqU3NANequhAy
ClYlAasQoXKW3wQBg8SAadksxWDn6KHP3vqpN7/jj+bNmarmZdOATefk0GlzKXxuRBxpuZG1ZF7s
EUMTCBRUu55wGcPBP4lVLDO3GLOujdk3lbXUT01H1kEFqvmRmj1fto/+SbVWN2ey35l3Lh5Jmic1
qAmdskQn9SjqdqxA5zSfHTVfuP1Tb37H/3ji/CM7da3KpOL0A7vqpj0UlFSp6Q9n25uHqHIX5ttO
LsFUZMiMO6/UShT1UyxRcetcVYFlh4s07vTXFoTtooTpBtq8mhF0TPdB4hrrj7Cfh3dtY2kFfno0
gBdQKOJpMeqA+m8qhbTID+D8xamjBrn3oy04HEwOaN42v1hbViZazDfUuEBsWNU0jV1S85KbX/2P
fuqf3XzT82WBC0/NGXVlKiIVErB7fJUSSBlg9ypBLAoCQ6GWANuoNVuKavmBj7/3PX/zVstzYiuN
EsH5/3ns+M7dunssKeH6dW1Cw7SFg93EHii0D0kMNEOixAg/AUBZhAwps5JxewQVYEzN7ZAWRjvn
AqVAMTvmxdx5MkUn6Ekp3tSgI98Pcl9abZzIjJbpuk7hyU9F5yLiWihE2q48UpIGunN09jef+uBb
3//mpV7cqStRqxKiroJyemro02teeFA6dCxG7UqMUeaso2c8Bs6nITNaQLkOTYpGSu9rUW9CWYZJ
zc3o6LPzWXaZoXCnAxfPmlVaI2DlviAVgAisS1UFZkvRqjaqtGiWVx257hd/+h+85hU/Xuuh3XO7
jLpisxr0K1QYkE4WUFUtVKAEKDMTAwJRtWJ3jtRn9h7/i3f88We/8cmqMral/Oqkd1OmNXMgSJTR
h0hMhiGj3uCAUAwo2TZ7FoVRVRFra1Nvz7YJ5GnXlF5Mt0LY1wM5cLTNaJxVEV1aQPPaSLmOCM5d
6wMGClgSy8328Z33f/hd7/jQX8DMGdY5TKiAwQQtVB0tEUce7ElN2sis9cmceT5Ttc9mui0oABlN
NuZC7xMn/9C2q3L327btQJA2vnPHAFbAgtnK0pjaNrIUevWLXv+rP/ebz7zq5vNn9xqxjLpCZaHu
MPcQkhU5tVsSqPsWuBmQCIFUIYePb9913zf//L3//e6Hvj6rqyUtFDOoIZXCVZoli9DGVAyakq9d
fXJQX69WoytglZQsgcG8tMvamIbkqiuu3tk6ZC8IgWkdaOUG8l4H8muNEixOGhjWe/5/bnQPUDKO
cwEXgFiVyBIpoz5cv+8jb3/Hh95WV1ZJGm1ILEnFbEhzYPpRxZHKOzLnYTSQ529zBADhMgH2Hofi
y1xEve4K4aNRebr8+D/vO5gaD8eag22LyEkkORoXWoE0BRkoGVNdbObHd67++2/8h2983S9Uy9nF
pxY1zxq1RLCNo+NJR2Lkjv3WOdYQMbEDh6mSQprKHjo6++yXPvnmd/7RmeVjs+1qYfeYZ9rYDtFY
imgLhQH2Lxq1hvhpovjtdObcrE6URJwAr0JIn/vs51ammotlNqqu8uUCll5Eb+RAvBujiaT/m6p8
vJUnLqYiaGw+p0OK2sjGxhEznSS7IUijS6l06/DWez78l+/6mz+ruF6Kk10yLStdl8arbyYHxuWh
cXKtjKYGOaX94K9WmqeJx9jDfEYSKpnYtwIrxpxholqRobtD9GhJVosiPe61k2HrneSIiMX13UGd
VIGwe2mYNY2q6A8990d+9ed/66Zrn7/7tFXRmhkgo7USASKuGe8xG/suNrcKlNyq1AJqlA/J+z/+
V+/84F9a2kOFxgIyUwGroMsIQieCaMU6irO+zEjGHTeUKCnRYwoHzUi7hkhbToIZYrUdsCrv0PZN
1z8bwr2gXUt+Js1rt4c6t5OWMCU6Hr2CZmbVVXmRhEtWeSVukIjgYLSVCitoKYJtzHboz9/5hx/+
7HvrWkQW7RRIHRTColUmr0Kgd67OKlNHG0kd538+mkfAk9QvmeOmvFhDa9nxh3TTMXTzKfidnRhx
LOXtlafgjJZKn+tj0LwnBaw6wQzWFrpu2E28G7tLy+svv+nnf+KXfvgHX7ODY7tPLiqeGYOGFiq2
oq3W/KHX+dFWjYBWgx0COXMrKFSM8ra+/a/f8oFP/lVdseP3ia0NzaBWdQ6Qcj1q3E2SWgpZl2Uc
Li2h1CDj+dsxwRx9DWqdJIBhni/t9cevuenaZ9s5gY0DIocuRgWuBHxA6Er1fSUmFBFHMvKFeM3y
JC060I1tRWVWay3BWFKFzg7XZ+dn//xP/uCzX/9EVZFoo8QEhpsndHWXMnVn79g3Nl6zFJthpGqW
VKd2ALTrvnv/btFRMlE/VWxv0FFVVQfBaOjzFQ3QJcCNnLiKN9H3dYi0M6ZSEgIqGAOjjS60ObZ9
4hdf99M/9uqfvPzQNYszYslsGVay0ioPsFMv6OEG/YCG23FOjyQAgRd2qcZWO3j7X7/lrz/9V3WF
hvZAUK0M1dTqJqBrnGsG/leIvw2dHlJJol9K+w5iI8j4Su0MEG/LJiXKusPWIc9EYIle+LyXXnXZ
tbtnGjZmM9HqHhiwvr2V5g7gIaI4goQu11cuxCal0rxuu6q3egeUNhJmVFaW2MLO0dnd993+J+/4
o3sf/lZtINp0QkytyrobqagaJ0xJmLgMGlpEliR9vcRfRlt7PMLwai43w5d1zsxRUZDPlSYFfUqa
i6pqwprLQ6f4N5jxRBkFZXUEYdLaGCiWS9uQXrVzzctf+qo3vPYNz7juB3bPNcvzWnENIaerJEpK
BioCgSub3MiewK0EQp9ssXOstmrVNNVheteH/uIDn37HrILCulEqRFSXTvqHsmdqigI6CWmJrofw
HfV9vTHYwm8XeJNT6UyEkruv60a3j0JxuD72Y696vew512b1l3lq+h4Vad2ouZ7MyvNUx5wgWUmB
kDLfyB/4APn2JH2x0DbSGiLWncN1Yy5+5G/f81cffPuZxZnaGMsi1hgFIEyq2oCgjA4hWPVMq3Co
HC00et87zUpbjKiJA4vh9OJDx8/xbb894/NcSzBEIWfPlol45EvzJWNf5wTs9Ti1ozb0kqFJfNDQ
QWugSysipLK3WG7R9o1XP/OVL/mR1/zQG66+/AZqzO6TjcEWoyFWMrZRAFXXMu3kVtBhx6nX3hJ0
kE73h0J25+jsQ5969wf+9u1VJY7PBGJSVWoITXfvDMLk4bGuKlumQTbq9Km/SXx3lx4Q5K1ABDFj
6LyOlUsKwTAuNPNXv/R111//zPm5xnAtaoeX7Qe3eBbse6VeIuJbnwqNqRihqHjKmSRh2hUah7UY
M/fgBNIaxa6sTbtmsxKpYRBIVEigfMygXt5211c/8LF3f/PerzBLVbGoZV1tLyEomLqxe7e/hBLK
bNH1IZ1Dbu8FGmFLJdQSOiB8m8OJRoIUu2lzL+7aZ+OqCogSfF+EKb/Z6D6J3JfTmMAwYK3c1Kgz
GtNeRxVEikoJ2rZprcM3WVSqLDBGCWRJSUjgJGlVwUbazMR5AKLf+UvbCKmlxlB1CEeuvfK657/g
xS94zkue/YznHD98xWLXzs82ABmuOot6AeCuirsRGcM4zmVvdSYrvVYisQYWwBJ2+/jWF7/xqbd9
6M3EjZAFGdGeGNKzu9Fj61IlxmgjpNy7eieiQj+osTnqcAST6UKKWxquZy+W0CfDznZXACZiBlTk
msPX/Pzrf7lqdlptzxXpAnngT/CHhb1gGUp4592WNPyxpC9YRojAH5GMhsTB2au9e7UHMCdVRzqG
shJgVUBkpTEV1VvVzo6ZL5a3P3DbLV/85OdvvWWPztWGhUSlVXGHrj7WL7i8PCMpJhv3KRxB0Efi
kUTEHO2ktcf+SkA0QrkSkdB3SWnFlsq4tWWKqVxO20Uf8vSkPUVnbV/LijnkFfDaY7BaySUoKTu7
sSVg3djX/TPDVbMUBovaJVkmFtKa6orqWb1z1fHLrrj88pNXXH31Fc+47spnXX/djSeOX2GXJA3t
PU2gigkkqit5YFYdGAf2lmcrgdq26cNOfpSJpAEq2jpS3//ot9/8rjctaK9iajGJ8PJTHRuKTgo5
R7Mhf/I4ydfdp4rruLTpJ38t/NKZfqulBlQRjFj+xTf8g5tveMHFp+YzNtprgcYkJSZdXlJziajy
5YjmkVUUIVXx6RDuK6oNIAxl3sce1dGdsqJ9ymgdnYGssK0PV4rmyQuP3XfXPbd8/pN33n3nBTpf
A1tsLDWrnd+xMTfgu2ZUCNzfiaduseoODskNlNAST/nBhiVPK/EVTEPyL3s92KEOb5+d+rF4Knqp
wYqQExxRI51wLJNVUuWGWBkGRNqIiLUkW3To6KHjx4+dOHb4xPEjlx2/7MTll11x2bHLTpw4efzI
8e2tHYYxdIiW1XIu509ZZtSmMm3v1LKbmgf9QS/T7HNSXRUljuwkS6sAZgQR2nv7e/7kyQuPbNcz
a+cgsyo2pqRO8oORVCtzLQ+oEsxqUkfF5Zstka5qNcudUJ4bONDcsC4b++oX/tTrXv0zF84uTDWz
DYgpu07pIDj98BZyEg0XHd2OvqXKkEujALnRcDrv+dfxv9UZQLh+wlIWbHhru0ZlTp15/Ot33P21
27/07Xtvf/jpB5WaLZ5tMZRkaRsntYrOZ8XVcVo8xSidsIY5c8ycINOg8RFcuT5CYL1QQmcflZCZ
joN6XOe+w0W9K4lmhx8kBKhWgtb11yF4akOErUVjF2IrMlccvvIHnvmcFz73RddedePxI5cd2j68
NTu0vbXDXEOZLC2WYpdCuyxKolKhMaCqNkTErYWOBYTUGclwMkVtNTmEWlsBZ+cAVWJiBRZ2eej4
7N1/81dfvfcLh2YtcLFzGSht4qRAcJPWqSVi7ANXeyBfBMUuo9Wf6qj7Lc/QuREptOZqsZw/59qX
/sYv/VNudkAQKxVXAlnL/oz2qywY6eyk8Bzhtqry0Sf14GjaGqk9stQ19CHC1NgGpFtH6gXt3XbP
175625e/fd/dD5363pwuGFKuFEBjF6oEZWZIi/dxFYJGsRGpnDmDaR5PsjtBjPbHmCmGJfMfx+TB
OO4Zd6bxIxhhdPVHxWhGdxqn2IyQB56v+fhRDIGRCnUtMWLRHnSsqKiyy6UQX7Fz3Ytf+OLnPvuF
z7jhWddedf1OdbhZyHJu7VJ0z+7tEWBb0RkYQxUpWImNhVmQAgSRztS+taeAJ+IZCaku9Dpte1Zo
10JWQMks7YIP8x333/aRT3+griqrC20NkyxhghCXGmhOAspTbLuJgmDYQ56swlZN6tb8gB3ZVlsP
MEsk4IrJLJZ601U/+Lu/9u+OzC7TubCpqGXCpZTMssyPVtiMizlG3KmXrVNPDrE+bQCaclBMojbD
n1ldurKIGna2NSQkosutQ3XTzD932yc//sWP3HPvPQ0tKuK6rnaobrQRtZYUxAwW54wAgjj7z27+
GsjcRgU088XR2HGwHwD0dhqeEOrgRcae9yS8sGerh7EvRUzPTNO5+6gRxsSFLek7hF60Zl9ooh04
ch9VhYjJEIs4ND/IgFnNsrGWcP3lN/3IS97wY69641VXnpSlzveWzXmcs4sKNTCriIQs1J3KfV+b
lCy3bhgMZ6zm4M0EFXTBRbOoUfWiI8ENKcAEaixhhnN7j7zlr/77ueWpWV014jI4xXDAmIfz5p95
9E9CWFkJ6ZddT7Cr9FMt8GGyQFAmYm1dCVpmEphEGkMsDa478QP/4p/8z9df+czF+WZmQCTiaNuD
8T1CIGIKy9oXvMXtKu7nqz7sLAURiiI5qhLxES1AcI6+QISYjRXLBgSxWB65bPuBh77zrve9/da7
P7Ok3Vm1XYNUmqXYdtGogYCYraDvMHe5jzpKKHktofYd93PjNHgs+oerislPc/pwE506tdt1NQnw
/Y81GJYOOuSxkUo0gvfp2Moqoy+m0i3DaHJYGCilTUqYoYaNbXRul1ftXPv6H/nJ173mDVcfuY5t
PT87J2HWylDFHXxLAUalKqQqJK0xvSudQISKaKYrf2fXQm1rCWcrMlGNuhSARMQSt/bMxEL14u3v
efN3nrh9ZrYXTWPYEDWillCK4h1lQIUiGykAOo+UT2OJj0Mu2UAaNWlerKzOcxudJANEBTXXtpEr
Dl/37373f7nhypub882sqpy4frtydZIekbpr7cj50eYRJ+pQZB7eanCdyAaqPA+jEPocQioqw0JK
qktdEtvto9XHPvehd77/L8/sPgFDNdjKnnXDV1mNtECGlFRUoU5fyomLCbXSHEkLraHD5KQWSWjq
MHLgymSF0oWGSZPfUYOpSKyzDz1ethVtqYa0DB3arKwsA4GoLVQPCXX1kFgxXNslbeHwG1/9hp94
3c+cvOy65Z5ePLOoWQxX4lR7xOEpbDs3U9MS3HvOEbcDZFp5o2rLSHW6tB6GJZcBrcbw3GhTAQ0t
qwrbh/it733r5795S20qS0tShhgCk5Py3geMZSS7Ea1TQkBW727iQy4GblzuVSIwi4jhHlfrltFJ
Yjk7XTAqEC+b5vLDJ3//d//j9Vc8Y3l+WVHNENKG1GGfMDUsoUk76QMho45oyT2UbNR8qArBhyXa
/a08LZxfuhCpwjIL1fLWd775w59/H5klbS1VQBYMQ0pCthXwQqv4p6pgV/02LcuQyDpz3lZAbxBu
fK6Wrs9mcLmxY1RGlH2iqvjryHqECmHk1VA5Qch0HzTlvaNDr7HJq/XyKiUIG543i5tPPv83fum3
X/zcVy7P6+KcGGtQqSXrLNVcZ2JluYP2DxzToTt9eeVk2/paazef62dbg30Si0GWWtS7sWLB1Iil
Squt+t0f+vMPffqvKlNbIqW5MQohqFHnjHppXeqm0RJxK9ReUiotcTv+cJCDcTI72baK1YjFkUOX
/d5v/ftnXfeC+fm92mypbdRWoIogaD3ipxepXpLntMnjrFKUn/xEwAH0CWFtCSI1zCrWTcCwJX/+
zj/+6Fc+WDEslkqNoRowbX+UmNChe9qev3A3te72htM5xaAR7A+8hwwWH2gw+ehXNItoqBr+xdin
qAO5RuGOuqbozEAUfajLm0r+Q26RL3cWeZVKDn2jxIARUYUSpDKwTaOCn3jFz/7qz/zjyw5dffFp
W4mZ8RagjWsBd8BRZu6eiygJQGCV7uCFU90Xl74JBvgsdJmNIYIr0zTSrXCaqkRCTEaJwNxYy9sk
1fLt73vnBz/zzrripTisS6XatPUNo3zqPDW9nRiTZfC6Ea1brFom0pn3RvuSI14kSIldW52ZoIqZ
2fmX//jf/+AP/ND8dDOraiVxDf7WpXF4/qQEoDNpzpgXNWyo+Yst71/mNzdHz2MkNl0VohAjPTw1
nda6toVwR9RS2zisb31k9r6Pv+tvvvIeU8lS1Yhh3VKR9mDsQP9DM7MODUtmNcHp0nvpaHvszYz8
bp/StCjZSLSo/U8nKzFW3lUfP55SxQ67eplitp0UI01Y8dZovvc/jj5DsZEWMtoLpLrykURBqqxC
QKXUGKblYn4Ex371F37nDa/5+8uLPD8Pw5UYC1q47zHEraNHX8i1+Si3uQ1WfvbQXn1VxWvKqHs5
SqyyEm4lla5ydKMfZiJ1o2RWUYEutZkdnT1x7sG/eP+bb/3WF3ZM1aiqCsjRAEngkmhtvyat/biu
gl/mP9lr5KuHx+fhVEQ6Obu+yYiYz1WYUsFhddGAKxESIgj93m/9y1e94LUXnlpumS2II2X3IqId
2GWA9+L8hsgCEUgVblt4tLIiC+Xh1qBYW4xWJdiarhX9CS8JRUNVQEgPH9u69Y6vvu/D796qZhZ7
xhU5VghJbkEqSMeYeOq7axWaFHdNHAGtrFd6tYoNnDzCmUKRoRIOOBNG14DoJafjJuJERMb1X9go
1FaoLiwX1x5/xj//1X/zoue/8sIZy1qxkzBsVb+4bx0hMlJZeZzFRLNGeQCIDIGELCvE6flT08YM
FeaZw22oChGrCJlm63AFbT7zlU++72N/9fDT982qSshB6PvGJY8yzmhc3symJcMyje/GdMmcQVdE
TzVAhaBUW6s16qWVf/CTv/aal79h79yyMoZXRma+AgpNSiBGUUjpcgHhQRiu9kmh98wz31ySVTWq
cu34gSKspy8+9c73/Vmje0xMWpM2rpM/QuRmBmopLAbShVhJDwiEjR3uQ/xBNCodLKmvGAYd6VkN
W0IgpxwAYZKtaraY2+dc/cLf+ye/f+NVzzt/ejkz26ICSOuYpZWqQcB0GbiYakT/ZOoVOJiFtuoz
zuSTKrEEQ00jMICReou1Wn7z21/8289+5Eu3f1bJzgyE9kirobh7PzbCwdpGlZjlhasUaaBNuTZu
lzyxwhjGvFm+6jk/+stv/I29p5VhFApt8SKRYpBySrlhyyUl8OARNjUF+tuMYuJ/Y7VPBoAXUN3A
WAFqrMyO1O//0F/e88Q3duqtpaq2IvMWajTdxgsz3rzZeSEYLOW6XQKnzpNRcrp2+Qw/3YTOsN7z
96nR03v1cJz5sEtRxcDszZcvuPHl//af/sdD21fOz9lKZ2q5MkyyJBBp0Uhbh2a7KjSMglF8pnGE
Ysc2g1akZF1/CjI7apSX5y4+df+3v/2pz338m3d9bVfPVQwYtdaCKhW/6FkNg7E6WXQ/IuolwkAh
yWCUh1BAc/dVMXsYV5gHdb281puXma2lay97xm/+g38mF5llBkPKTSeb6tAMqyR0Sqc7ZgOWNEcZ
S3mU8EbXAjSszQVLkFx7YToiIqtabZsnzj72+S9/umaxNBdnY80mZVyRmXEmRYVid7/WaDClp1mY
RkVxDf7Fc5bjrsPFCp/ylG7prZZa4ipTqN4OoyggIaXtavvCfP7K5/zov/6d/7DDJ+YXbM2VKkiU
LKkyXE9X0auHuLkMgsYkDcHio44jB5VY63emDm8uIBIrCsy2K63lfHPuW9++/et3fPnue25/5NRD
S2pqU1UwFiKWWCtqjc40RF90pBO7T/XOzBooUcjuIenxQOY9oN68NBrXGxU2wmpVZ7/287919fEb
lmdh4KyFIOhIzS1aIefFUkLZTwmqZggooz7JZrlntR8LQUUrAKxdlxFMRFpvVV/43GcePve9bUNL
uwC2HIpJFbzS/NdCAm7oTjMgosScGDPqLeHBlXl8UdhrSjxsMsfJ6d4OHaAy892RoIzf/ODEE5BW
2IKFLJHWqC7OF6998U/+zq/+m0qPzS/qzNSghRKIjQoDxkUcEDk/iyiiLG75MOj+jvtRzBAlUcuG
nT69sm4dN0L2vgfvvPUbX/jWt2+775G79+hcRai5rtgsW2gcA0RqsZJRadui/pMTkfJBWKiXEL7K
jA5kVDSaiEyaBNsOdlHmXg0oYdksfvTFr3vli39kflZrNkQWADktGuojBLJCLjlD98lqMfPJ+3GI
2bwHtNq37MOM2uYuKcFgr9n7+u1fUVJhqAWpdKN0VrLUGWr1A6xyCxrfvC3PtygBzqRUxPNUr5Ji
Tb3mS3hheeZaKrenVgqjy+e7tIiBDFPPgwtwDSapGqs//rI3/uav/B43R6xFjYpIqIXwA2CrHQGU
BK2+BacQTBmNRIerdZdnnGyzWhhWUZFGgcPH64Xd+8Y9t372S5+87favnbVniISh22aLVK2SWG1R
kqQgC7YOpeoOzlH0iSAhssdyKKvq10HRpl5IXot0c2M5SP8qJZF9jD1/SJUZSkdnl/3cG36plm2A
yNWpzN1DnZDuXsvUz6k15GNN3nY0/BNrbf6A31cGpOrwykRC3BYJULKzWf3E6Ycff+rhGjNrl8ws
0qD1IGNRC6Y16tSoNkIM8JoBJuynMRlVa5v0p4ZHHDtYdOmEp5oHdx6pgtRstAEp//JP/sOf/fFf
kV1jlAEwHA6zcjbKAqsDlCCoE4ef1NDKvkTranWxVqEwfOhYdd9D337Ph97xtTu+OLfnKzazmpWo
aZYk7Gyt3HcD0nJl0cp0peTe85jA74/zHfICFqXVBYRpbyE//JwfuunkzcvzDbNTSacW+IDNgZSb
lUv7Yqukf7jaGF69oq51QB0wRAmMJ049du78acNVI2TFwiHWWqxaaw7nx8US3KCHa0pGH4T00YKE
BVPCMWGilOFSD1XZk4oCg9tpiVETJVjGrXRAC+jz8g6+YWAAzJe7x7eu/J1f/VevftEbFuekVmYi
QK0umA1pbYlUbUuqaDvQpqUSQ9P9pWRuCIKz8OTO4xqMpW2qurJk3/bet3z8Mx86vXh6u55VZiZq
rQhEKjJK0pCs2uDaFvyilSeaPEBYdoxH6pO1Qt+RFMo/FI5IDTEy9jsD1mZnHBCVHBr/c5CqrWj7
1S/78cruqF2KEYHj8RKvaK05fZh8cRDeV0JBFSn0SSgRM/ahZp48CaqUB3be4ailUHX8Z+2oRqKN
0uzJU080Ot/CNgPd2MuRogd05eigHaEMnTcs0OD9+Ue9BkPQcq/RScUfV/YwDek8/fVEQAqIuvoO
vaXQOTcN4DIOYwUvo1mpNA/4Ie0/BTNJy1ckIqtWmUmJiQ0qVV02y5c++9W/9vO/ddMNz11cEKCC
gagQk5KxDkSsTsHUDci7dhNWXm15uftYg7/Dr2vjqjGxsn1k9vCT33vLu/74K9+5xRDNqrqRPUXr
t0wgod5UaEVicPRmJWLmXu/QE3IHtboJq+vMy6qmQB55xdXRvhgdJO4PR/RAt3rF12eObXh4tvSt
5azVG694xgtvftF8sVDTgqG7JBeFZjuTP5PfF54g3Di38y+413LtuW5R382ooHBV7qAwOutYnUq4
o0QTK6xYFVG1T595WkmIrIoQGSYQizr64pBWG8X4DMAUGTeYmOi6pp1z8vzgEjwIgzGcNSBUTXRP
mdtue8bo3fPmWPWLSFv9CQqx8K31RxuDnGheO3dVke6TG7VkoGRBzDDzxp44dMXPvuHnf+rVv1jT
oYtnFwYVWCyZVnhsyNXyzI7UI6NEwAeTOgqrIbSACI0sq536ngfv/MO3/u/fe/KeWW1ErJUFAAh3
AHGsvlU7o8ouyXaS1W1Lve1Tee1+Jad+V/5mU3SElLRz0caOTcoK4R3D2l9vvuk5O9s7i/PWVBWB
IWCybVuO9mtbmoqzoXdMprhcqcRwn/Ugyo9P9oCSzlnZ1KATCCBx0nVwOSYbGAbP9/bcMmbW1czC
nWUy7P9MkYORnQKujECDTDJ6XJfgWUOPnZEkEIZSkKlOdc7UKXIUrNImCLxAIK0EHvUAKu7Em92E
y32QEEDEoMqYitRCMJemRv2aF7/mV/7er1938hmLC4uL892qmoGNQxIDxHBTLqEhi7q/niBBm65e
vXtcckVCjKqaN83s6NZ3vvet/+1P/tez55/crrcaWYRkWkyJUjk4DcUCROcyu7JRKhFLjZaQI3HL
SY3EdY2tJiUonPT+yatOVmYmpunMwhA7ZzdsAEV3RGa4rgNJf1mVP9SdhR0yK2BeI9MGrTa7EzcE
c4675JkPu1e/s73TkFRkV3ZlTgYrWGLaU6ez/JQ8/apIyahYGWNEE8mfb+Gfl/ZllZVs8JHimjYu
C1Lu8nEVcs7GIFIGjNNw7vFnbIwjVjGqZrkk4m3a+ZEX/NDrXvkTP/i8V7DM9p4WcDWbVe6TWu56
K5HRQ5qlU0EaMC1CR5fCbJ9ZiayVWll3jtfffvDO/8+f/K9Pn3+kMmZhl+hkjuJiRlntF8RgmRmu
b34MmhlNRo2nUk2fjGRoKQxSpK/cDZmjR487EGNLN1GK6sxfIvviUZnpSW+5E1/8XeU94Xh8DJtE
K2/4SaGf+F+5s7mbqfeMUQYdOXKUiWHVkgV3Rzi1bFWXU+dHeuojPRLg49W/FSHARMurvlXiXMzX
fDHlnWxKDF9DKwVPLzVELzusmjgVEmkJnErUtB6gaO8FYEMgUWImIVnaJTVKVBFff+VNz3/WS179
stc+76YX6pLn5xtSW1eVqJAQE7d5ls8qpZU+fOxA7kmUa4rkE2xDympm/MTTj77pLf/t1PnHZjUs
LaCGFdbhA3qXq7L5WsuS7E5bP7iIp09Q7oId9gXYb9itWm3x5tGIh5jSk0gyinyRzB5UQWSoOnz4
iGpnr4b6QMLNqD7on9iGQWCSMZrAUg2MCVONuvKJHQARVREQxNIVJ05u0SGlBUhULcCijJWvDiaJ
44W+oOqRbcuz0HK4Y4gAyIEnvY0RFRIbdhNaV1i0IvCOjWlERJ3RLli0IxiIIVIV94ei1qo6pqIY
yzt0eHvnyIljJ66/7qaXPP+Vz3nWC4/unNjind2zS0Nc80yNCpxbAg88b8YJXNyOpgQkkRCXMKRM
tJzbC296y/9x3+N37syqhd1jMAlEbd+8G42c8uIwKeZdhl++lhzHWE3Vi77+nY5NlmNQsr6aG3lb
9e0F9DZNvo2qM2jr1IcBFrUUtzgl3+gmP5fMYL6HgxHKq0rn4WyjhZTypOn/pMoD9tbAC7j1pBBL
J6+6+tiRy89ceLxC1bQ64a7h4GoGyWM3JxV8J41JIy8pMUONmnyXOGpE3mUxudE5EJNnmwsww1i1
SsRsiAQwFbGILuyyoYaJa6qYZjPePnL06JHDR05cdvlVl1118sQ1J686eeVlV112/MThncuomS0X
TXPeiu7O6m0ita7OcsOC1qk+2qaNN620wMA61kB156qx2tTbePt7/uzr3/ncTj1rpAHVasXAYRx1
UhAjA03wT6d8K3MDx+F1kTIjYldnDKc+SHpszZyw/HTKfKLN7u6uqoo0pjJ2peKmeQpohsMUHSul
5NLXIq9s0B1rS7ADMe5At/0MeLlsrrr86utOPuOp7zxRsWGurUjXdKCu3tcUEH40m5jMktYtcQtp
PnRAMDVKudQPR+9KsCKGayViYrUkIkqY0fZ1J5517dXXXXv1tVdedfLKy688fOiKoztHd7Z3ZmY2
M9tMRkVlISK0PCeGGFLVYGNUZK7s6jZ2hpntQCmcyzi31KlFnJEoCtmVRLTUZutY9aWvf+ZjX/jg
jGkpc6Ka1Hl+2dE3FgqqDFyEu/plM2GDQiMGTUOWN2DVD5KOLEfUkj391CkRq+RM9HiDXdBayaqk
uO8lrXq6ZJKI4zH8pvhIZSJm4yrYZdPsHNl6xctedcd3vmlIrCwZRpUsqVFRsm5ek9EGj7L+R+vD
FLiArT4hO1Vdq9GzH4O3UdegJ065o82gAoyK3Vs2h3DsGdc+4wdvfvELn/uiG65+5tbsMNgoDAhG
2TbWLkQFe7ZRtYYNAyBmAiAVQwiipGBV4k4ux/GHOoqz75Pr0Is2fwtFgtZeyWytrQ6ZJ84/9K4P
vdViYdgB6AB1kmMjvHWh2yX5FbebhGjaY3ZjCY5yb/jJbkjadzAv9qJMeOzxR5fNUqwYY1pwkJMR
7Q6MEngtuqaHT7bIDH83Fm9bS81mVYKl6g71zEJzD71vBKs4Trxhs7e3fNUPvfZTn/74g0/eU5lq
IY2rNxoV0xnGewgO9GJXI9smjV1A9D9TP5bHuYYD0Yxw1Lopemzipx3uufu9okWqKQhYNHKoOvSy
57389a/6iZtvvPno1lE0lZ2T7LIVh0QDacMAK4QUhlsuMEhkyaaz6jC1CqlVwMERrYq03kajTNMl
R94aDVuSPt8qbEL4j65teUBVREUsFm999x8/9NT9dVXPddHNCVxDSqhVL147lHda9iQq6klbbxAd
JktsxPZlNLn2lTlHiHm/DRTVbw3Dk6gC9N0H79ubn9+ZHe0ZAK3vezebSakUBmMQyvvBRpVh88F0
lPkWnh8Rb/hUbI5glId7VY2qa5OC+4EqCKxs582JKy7/mZ/42T9627fd3y+1ARGzqFoi0+lUcoed
V4FTWVpN5dtmqQiH3Z9YzzipzxJFKsd8eFcztc73Aswam52F78Z4BBHtWsrdlAlMAhU3USVhIUu8
ZJoJtkRRgRtZVrT1upf+2E++7ueedc1zjDXzxfLingVsxRUbmMpFZKdD2gdtdB6i0k1InSGAkqph
kEpbsLDRtvW8aiW4Xdwju9NSR9rVab6xRp+/ONdVtDJjIBhpZH74sp13fPgvP//Nj29VMyvWgNVK
B+MGUe17dIzsTPuDOgJW7ln26LyBfMtZwHrSup1DlGRg9L6aUpgvu98bZgybYqNizd/VxsdNed5K
4YBaV94HA56jEJGKVvZ7T91z93due/WLf3J3z4JVmiUTO/aeH8f82Ac4DVbVuC5468Lp3YJ2JyJ8
uOkkR3oUsLxj2z9lp9tAlR+e81y+jCPgKDGuUC8u2Ne/5o1fv/PWT339ozt1DV1oC3ZlJoNWjtyh
Eh3IxQ32NWo/FEV2T0ptq2dxJC5GeHTn/qlFimYP3lCKGQnoxeJyPe1YBa4EcqWSssJY0oqtiO5Z
fdZVz/0HP/cbr3jxj7BUF8/Ml1aYTVVV5NjPnQAuo4V+9tO1bhrtmmzwutornYa1uIIx6SJeseDR
dvDa9YpejcZZUmi1RUttjl6x8/FPf/QDn3ofM7UtDB+zrCixxBkNif0FkVLk1IAAHPLaJ2WAwpdr
rQ1P/uh/rlwhy1rj6aa7GIMFzW/5ymde+bLXM9goLIy0rF5nZBXdrfk3q31HvFv/NCRbJPfaqGLI
BIeMuE14v1WJJ09mDJF0X2i42ZVf+6Xfvvd79zxy+oG6ZiFRUeYaanz8EpGg1RVSUlHiyVlvdKw4
ilMYesLBFSdZKf9BW2sKhRCt7HqCBeAEt3rEATvUcivgDiPKhhuROSz/zGt+/ld+5rePza5cnm1E
dmsz01VkhPMdciEm2rks6R2uDsS0adrEmAGr7IV6t8T2ppgEsAS1zbI5duWhT33pE3/23v9hMTeo
G9uAAIZYmexZhLD78NawwsPFAuuUtlS5005GJ28CJBnE0LUVYAEsZZu3vnn/Hfc99p3nXv38vbNL
MpWoEFHlVAFwAMKyo/AUhTKE5xYPyQCpmFUi/8B5jPmGf6XEDTUX9Pj2yX/1m//h2Pbly8ZCwaa2
4ipZQ233wQBMykSG1JCaA2x69XEqD4XK0803YCG07HYV9s761uDVmR1AjUHT2J3Z5b/3j//Pv/Mr
/3a2PLo41xjLM8wmWO+x/7VIObS/if3A2i3zYa3QEDVEllofFCGyRBawADvjqqXMLS+3DpuPfebD
/+Nt/20hF5StiG37xLLGeGWi6+fhPjHUxenfNTMTbT4uCPfVZiIk+5ldMKDQM4vT7//Y+5a8sCR2
qaQGDOVp55eOyD5K4uEjY/PyWGvJjMW62kX/0Pze6//vm+G1R3cCH6zVsnV4vtecOHHFc25+3j3f
vuvpi0/XZpvZiUOvnAxcI1HUOdxx19xIipxH1cLyouhOGQvtXslpALfwsABNW75kV16tbYHCLXaj
BWJKxWZW1fPFhZtOPudf/uP/+aU3v3ZxliupasfzVmcyw1HVXmbuowwxeiuYPu9aOaAM/5fx/Oh3
bOoo4haS7aBE/TomZvcHIGgjy9lhXvLFd3/kHe/6yF82tAu2orbzA0UJ9XHUzx6oKftPO2ZA2j+B
sJ8A71eG1RXuzIxge/i4VioRPrqauf958rCn0V9BPQEiqrh65PGHn3nDD1x/9TOWuw2DXcMtm//4
7368IMIG1vD6k3LRo0uN3vtoG5VE/HEAGj0UKqDhkc9L6xx7QJaIDer5XE5edfWLX/jip5489fAT
j7CimhkiEbXUzostsaLbV4Cgo5CNQsZ+YB2a6DqHsYYTuieTz2EcKAna+pkLQQ3c+JRrrueLxUue
9cp/97v/6YYrbt47pzOeGRCgAkdWYR8WOIn7Sjkj7gcX7j8lbgfmzGRIuD0nmEUgQkS22sL2MfPA
49/+s3e/6eNf+QhpA4iuz+ccKROGA8d2Gwf8QSkwxc37CETKdu8Pox2A3EaNzfX7wW7B6bWSPK4r
s5TlY48/+fKXvKLGDEKoWFSZIt+SeKRFAyn/aYebrpA4NiXKFhm6RQLQxpL6AxE9ctNCNlwv5/b4
8cte88OvPbJ99JFHHz1z4TSrVIbJsVUhLUqlE1joTxnpICsaqLjns+XVtfk8iQSQP3JfZcXmFKkV
IOcbRwSn8ce12dpdLl767Ff/T//i/3ps64q984utumLHbgeIIDBIPN4SNcwNXIYK/pwNVaIQYTJQ
wtKKkCxtM9uutg/h7Pypj376g3/6zjd9+5E7ZjMWiFjbJk/YXA0yY0YKTxxW1nk+k6XWZAk22WtD
tnWg5TfOYGYWqVA98vQjdik/9IMvl8YCHCqI7xO85kXnUsVVymLBJ+XrVr+55b80+8kvBl6Rg26s
8+k2IKOMhhbVDrYO8yOPP/iZWz/52S998rHTj1hagMSA2XB3+0ZUrNj+fvweHrJqu/knK2mjVx+s
QQHgdLIJnUJUSusGrgSFaoWaUS8a+8oXvPZ3f/3fHeHLbNMAULGGjAi3shedgUVGlzrVySrvOIaV
ReYfMtAsiRlCatUqK9cgbqw2T5x65Cu3f+7Lt37+oae/xyCqrNWlikIraKv2qp4A5lpA26Qrbzca
U19HcroxN93w3icktQXFpO0PNJArS/Ld+tmpWhICbzVi/u1v/IcffcmPLy6AUPGQhn5QLSrHdN5Y
W9pziuBMD34wYfj0f15monuhiuCKUND2r7gBMTWGlNs+SNVALNt6GzTTx089fM+9d9513+3feeDu
x596ZM/uNtRUVDGBDZjhS7r0bBqXexdpwgeID5vW93DMcJWWpsAtfmf6rvOekEIQFSUB6QxVY8XQ
9k+/9pd/5ed+k5oKS53NKlElZbXEMKLqCPCa7eAdkLD0CnmYItmKuCOErEhVV6Yy1QzKdHF5/qFH
77/7vm/de+9ddz9w1xN7j1ZkamPUEY/bWI/evXbSjzykVk603twm7wJQyQNJvbVCVdOQU5oUCAc4
64mgiRlTzCiFlZRoaVRB3Ahfdfmz/vN/+H+cMFfSnIUPphc+Evb39CMwycVL0wkGVfIERvHT/3kZ
UjE3W9HcqwI5hCELqxPMYpBRZqcbYVVMjWrGYD0/P3Pq6cceeeyhBx/+3pNPPP7ok4888fSj55sz
RFKbWt3ktwNzsSqRtN4bzAMdFbUgACY1u7XpsKVoDWJa0MuIF0gYdTrdKlIiOJFebjVM20ffqZEK
uwSHDKpFszi+deWv/8Jv/eRrf373rGhDVfuvDABV7mCc2gELV7YHBxaAfOAM2q9yf6atRJAygwBR
UaCxIiRcma1DOL/39KlTTz76xMPfe+iBe++/56FHHji/PN3QsqZKjAg5x3k4wquCxUWhVgcqnnPl
bSajWQmGgld9a68EhhvSeqI0oLUCUPQfIhDhHfo4wNerG0CiA4cBghJZVoVSVc12l/r33/Drv/NL
/2J+WkbJVLa5VJ4L96ZzE9IoGaGuUI+vJUCnyB9+BnQgHLPI+/Mqdu00zkVElKrtqp6xmZGoLhYX
L1w89/jZJ79+59e+ceet33383vPNuW2eMRuouCyls1/V7iB0ZYsVWChAJk4r6aZgiRVqFdpKpys7
oxsEjgYKdigMbvG8YOowqVAhS4AoGa6dQSiqxjAv99QSXnDjS3/9F3/rB2543vx8U/HMwFi1K2Gg
frJzcM88UkmpaOtj59rKREpwTxQKtUpCrMZUjYhW2DpUX1juPvr4g1+96/O33f7FJ049fvHihYYW
TKjhsMEkJI00WsDICzOgtCGnZpq+Bz4FX7doLRGKwFCbvAQFImGMbtG66iTomCwTdqrL/m//0//z
mmM32d2mXz9DLxYmbK5Y1jfKo1Ko/VAyH4CCI2EMjB5846gHlDelKoQF5x1IoMSt5Dic/I0yiVpj
XPG4xUbOzp/67uP3fulrn/nS1z53fnF6u2bRhSpbqcAwDm6qPalVBZZjzMYVPjVjZaUDo5P2b1v/
AsAbykinkc6d44OqCz1kVah9Q6hgDIxtmkb15LEbfu4nf/mVL33djA/b3aY2tSEwuOlmfCKiBYaW
a/i1JQCsMb86oEtSRK2L65Zk5+gOKv3K17/0uS9/4u57v35qfkpJazIADKMTwBR3HtgsjSij65Si
6U3OsNaFupUSXNO0wWgPK+d/6SHj89HTX58xtR8FAcoCgLQy1CzpF3/8N3/t53/n4lPzup61OjN+
tTsMQGv2hhSIc7D6AOR6Iw6FkDdoiQbkMBvdrzd8vBuaHw22cR0gw65LrapkoCRLErFLWc6qnedf
9+KXPvdlb/zRn/3QJ97/+a99ugWzMJSsbR0iWjknVnAgKLEGYqpNZLStGTAICAohBwJ2GAzxwSZG
iJgNAFZLapumUaI5zQ1Vz77mBT/8kh99zat+/OQV1114em73aKva0UaMYStdCnLpIW0DzY1WBsQh
CcEknR4hVNmqpUrMFr5+z5c/8dmPfuOOWxs6P2PdqY21atUSkVWoiuP6EEhECKbwqE8t0HIe44E8
sZQ17sGaZOXHi2UC0ugzcdUWiEWgW7/1+R9/zU8dr65UtY7jjRZr1iLn9/NswsgVkg2iWPDCsyTe
A9pPCRal/06MRZ0JuRIcHlpX2poEYrJE2qgQo4HuHN2Syn7my3/79vf9xakLj8xqNLIk6qa8jmSl
40cfhj9Jjx5AYAWxq1Nt9yYMyDCzwAqJ2Nb61+VcpoX3OR6lNmSF1NBshtnlR6+87pobfuglr3zF
C370xOHLl1YWewt2Ms9CIIYAhgSOr8pSZum9/1pMWwMNECmrbUlAzAAEmDe23qGnLz721x9/96e+
9LG53d0yVWVI7MK2ZjfEDNs0YO5V75zryaQAaJRpZbA6qTOazSmu9oEEoJGRXC8b5rtRjnpAJSgq
DE1xJ43eRtK8HeuOGS7vZlEiY1UXhqtFQ//+N/8vr3/R39vbXTA6S1DF/mM3AvuTjJNaNC1NfGMO
lFht7JGYFzadKDSpVTR2RkdO38fFIOsiEypVVMSL87Kk5tUve92N1z/jze/8o2/d/9VDs1kjCyXb
Suj2XjLRmVSsyRfoZpKyiNjKUSeJmBhkGisLaUBc0ayCqat6tr3Fhg0ZhhuDNlXFW1uHLjt+4rqr
n3Ht1Tdce/LGKy67+vD2MYNKdunMqUVVg9kQCBAyIIIyekm2sFbKKxtkmrj5yU7fUHeFa1t0snG2
FxayfaK6/8G7/ujP/4/7n7izrmAqWaoVYSgr1ElTiyhgQHAqCI4oHrZj89y0wcLtFqaUiQpT1vZ2
szF/NESGzigpyZpJla9JEmyylG4HEu2/FFViUqil5v7v3fv6lxKzoze3TnI6NIjqsbeBjKgyo/M7
oaEk00rfI+zQl/iCJLJdZG682riKLrmmxNvgPq9UiCvKGiUnn6VSKUiV2M0hFazYPXP+usuv/k//
+j/9ydve9PmvfXqrns1l1xEk0UubxhpPHjccUcF6ON9fFWMMKZjNcikLsjOqrr7i+mffePMNJ599
+fErjp+47NDOoe2tndlsxjCkSkoiyqau67qu6p2dwxWTbWi+2zTzZtksQFVdV9RpYCgcf9B25iC6
8Yh9w59xJibEzo9HoQQIhEh3jldf+tYn3/QXf3j2wqntutqTPWolYlujQj9cSKfB4puxhOJKmTHz
CrGWplBHV1deivTgptETnui52XmZOmqm+PHNUYlIqCEyBHbGnkyqZM+cO03OpJoI4oJPrzmjQ3nm
PiiHfboINLK/ulJ6c8GIU1U6gQk9AG/4kfLOSJq7cGDv+0R2423nskHK2g66HDsMYOVtc9juLrYP
Hf3Xv/V/OlQd/viXP1ib7UaXStajzXG0HFUiJhephlvdNX7EJTwVhFV4qXrVkete9PyXvOC5L3ju
zS84unNsyx4hcV2qzv1XSUUBsoAo6VxloecvLNkRfUhrrqWySkrq1oxpw66qoiFaatuRgY+xpPVZ
FOt0GdyRR6oEAdzcixrBcnZo+7O3fvIP3vr/EizrulrYueFahVQIEGLfMmy860SIWTPOuuEkOwqV
HcWtzPbOy+aX6LqG3YrCpzrKhlJzn/FEz7vT3vQifF8SbQirdiG+VT0hoKL63NlzjTQMiK484qDU
DneCDDQCqcvai+cfdUoZNpyReXFQUqOpqoRxmkJei0hfG68jXy80Hjyj26XEKg497O7JLtUYZhjR
mb3QUK2/+Q/++XK5+NvbPrJd1+Km80Q0VBTFVB+9D52qqlQZmL1mefLQ1T/6qp/4idf91FUnrtEF
7e3O7Rnds5ZBbJjgXLu4B8AxiNk5Vbj8mJhYCWKVyABN2z2En55xh9ZH3pMvFAkvtKxIvjK0z94p
nihZq8utw3TrbZ/6H3/xXy2UmJd2wXDzemhkmuvQoezB9ikFqxv9YczppINUobUwHvlWh9IrKNP6
2RjCO+lQkHnsyZ8B/HzDDk03kTlgAGWFCIiILACjYDGGeD5fzJfzmmYixE7xTwePOvpkStjthc31
KGQ8Gp5STetBAMpLfGWC/WZK3X0TmsjppTsPdLh8kpUJtlXqE2sqdsNhJjBVyz27XOqv/fJvLnV+
y9f/dsdsWbJCdqW/1fZa4aYI7dkvyorwbQNcVdVi0YiYn3jVT/z0j/389Sdv0kW9e1qMGm62KwC1
S1Z6D4Y+MwNDWFRJDMGyS5ilzTmZWQ3UFT7WGZeDQGKIZkQq04oKlNE8amlQIlGybtJ0uE+GoFZl
+3B1x71fe9Pb/mtDe1YNrEtEF4yeV9ONXgbXI4EW2zgijJKd1dLsOn0Ruma370cS93k/6JSCT3b/
rMR/85ZQG4LRe3/OsqvyiRqDtMXJ1jrYAwmoIqogrEQGlYg2YkEtLAKth083y+mnZzpGY/VwHl8f
GlMK6/7BkG8/j2yCJt9IlZEyy2OChtb0a5xCCihxC4Brg4b0D71bnNzKWZJDLrr7NASDZjbjy37v
1//DiSMnP/jZ9xKrGmux5AbGsjGmFe0EQ3llvgdnRCVKDUGhXJkdErNY2Off+EO/+FO/8oLnvqiZ
y94pOzOVIdMKI6KFcrvqcGWi3EKWWZwFvAN7dvq+XedElP1Rm6s0pVcwHDzVfhU6zVWV1Mnsv3i3
kjhqFR3KGxMgClWAGrHYwUNPPfw/3vaH55anqppZalXb3lR3wb18dbj/U73J0d9qZ3vY4q06K20n
Cyo6yFU1zdvIDPjzB2wABteVwhoh1eiJQrGTdkwRb0kvUxg+KP+dqhd3vN6ztqmmUQOQVpZslzlt
g2rQ7vaWYTWtJzeD1SEQe33plVouoJOPNOXJE3p7pR54+FF9ldcfkFG367EofV9C52xIs33o6JAy
dmL4bsSOc9S/SB7WDB1BgZTAZHWr3mrsorb1b//q71198uTbP/yWJ3cf2Z7VzGxcm4bb7S3tNjZw
tBqFQElRVZUssFjaQ/XRn3vDz/zCT/2jw+bIuTO7hqptw+wcAcmh7DSeXnZuFp7oK1FyJ6ymPUTO
H2RVJo5VXzHeb6MuW0+dLWHPeDWRc4JmAKKN1EuqF3/+rjc9dPq7O/Vs0cxdk0yVehphqvdR2Hwt
YI23ItUjJdGwFb2WMlZZB3K//ek8MgCBRGw+xWgpPiI9y4Sdiou2wEJAWp4lSMlefsVls6pezi13
vPlO+7s3FCa/95y3wysETOWRFiHBO8WV939SRKoNBGvXlVyZ+BAt9fkVaSpjROyMK1naC6d3f+JH
fvrGG5753r959zfuum1Ju4yamcHivBmY1dFB23OPqTbby3mzO7c7dPgFz3rJL/zULz/v5hc2czm/
u2e4RTP6uoYTq7AP6rrxToj7OYdyHKmJTOmwkgioBaRMws3ssL7vE3/1tXtvmdWzpShoS2VZjkRK
TaM0kHNPaeTpWMcZmsbplEis/l39mjyD/XokJc+KCFLEqfQRQExGiVVFdKFEQrjm5I1b27NmMTds
dKA0PIg4Iz+M/fjrraXRkRcyHq2cKm+rFPe0DtLUfI+qzD4NU5vVIUNhVJ3HeUWzC6f3nnnyef/2
N//jvQ98+zNf+fjX7vrSfG/PEdCVbHt2ku3pH7I0lx0++eLnveyVL3n1c5/5gzM+tHu6qQyDlE3d
MTOpH1L5tlPRyULGTzKP5vJUeFGIH4uaopTQx1s2nAgzLHR2ePbA4/d++JMfqIxa2WXaEnLYEM0v
0BKfg6ijRjx29MqGgHq+OmHClWrxXuro4z/50Ygn6h6eCi6lz2qo8qMtyllBRluwlLUyPza77Pk3
v5TEOei2nYHV3KWd/Opa2ej+PTtH88fUWhrFCmauoqdZSaTMKVGkzarTffX2EgSht2gLknbMF1Zl
sNOu2DI7zW7DZvbS573iJS994fcevvfue+66/4H7Hjv16Jmnn9rbu7hoFobN9tbO5SdOXnPVdc++
6TkvfP6Lr73yBrVm9+zcLnRGMygUItbdoHHyqQ5bIWRBPPnaSsoEH4sxPN5lVPikJsShU030dEox
tkGwtpHK7knzzve+/emLZ+u6EmmsLNrnmThURm52OZ2wQcvJw19ntW+0G9JOOvmFPNW/q1/RfD86
WeOWQjihl+Y4VjpIplrUqAONGWMAXcjyhTe/9MZrb5pfbJjadm8rz9A1T70Mmgp1jUt67Zm+ciZ6
TAaWagQkTdlXFyb/G7u7dp1cZ5IBD2PKg4IFpDDOmESZiaSuaoLunV/QBXPjZS969mtfZH+ELly8
sLu3u1jMrbUg2prV2zuzne2dysxso7unl6SNIcMGakXUKeS7Y0fBrf2DBrD0kIuYIQqEDTXfAqUX
CR5hKCazjNQbSaWxbfhQMKGxzfZx8+FbPvTVu7+8U+0s7R6orrghUatx3b+85lFY8/fRSmJcIenQ
0wMPLM9MPfpF/ZPcdz8IA0cgp9LdHwbK+WZzODgb7ZcBqsu7WvaluxMEq1D+knXFUAXYMcprql/2
gz/MMrOdXeoQUje6BQLibbUURyQPKy/EVWYAROHAtIpaMkUBHQdC0tuM3ep1Ul2+2RuKOVIrVWAI
2fPLpaolC+Vj9WVmy6F1YaWRZinnsSdLMBtTt7MGKBkiFbf4AG71YceUZsrPC6K/YqPo1JmpqjZq
/r3BM48hL1RVFxZbR7bv/e43/vpv3llVCwcxJwJpJWQ3pgPGNXGAqMKGz8uLwotTtdUlwkBPlsmZ
03eUiE2GbAyd5ke1ZCRDUWIHOxMltaxsLT/vxhe//AU/vNy1NSqyLRwkhSr0l1yh+lpmxjfpFZz/
liTDvjB3+rtKdEcdTO5AHK2b2Er02RnOwxBq5QpMttHGNvOlNJYaNbTFmDktnvbNoJN9auFDGvLp
M9TiKFFgxLHOt+6CXEZLRLzziC0N1LBExFpppKHanl2e/rN3/elTu0+CraWFQ28q4DPafS3K8m0c
pm+jBxLVOU+1UcLO7lrO5fuUBMrstFHUyCMS2w3W0YA0tMiJrZDVh3KnMAprDDGqrer4P/qF3z6+
fQWWBHWKMdrzMFqqsQ5mCZkIWwL/CVfXZJ+hRB92MHkvVqvG9zkDCms0IoUKkzhn1d4jnBRQVmUR
KDEZ4wxIFYAxBKXKiIGFLGEbWHGfQq7jY7rcW928TFX6sTqyW67wHWTGfsMPkVbponjcG/N14MGM
rZUcUgA6233LX/3RXQ/fWc125hYKFm4EjYUIH7DCTjSHDWmcqVRiMze6g5LpWEtIyD1hp4+TXLey
Cj1Im6/1/tQeLsEVhsJs95rdN772557zrBfvnVvMuHLnJ7dAcvV1cEJrhv3UrZkIEB0UjLybJ7s3
VdhuTJ1LhUTezXpAHtso3emknvmiA4HgPlAYaO9ODDhEsrTcDlZSZniHBNr0Z6VK6PBpKuLefGe+
nlim0Qbb6KCIFdIr9qY/ge0Opawyh5LvCKWkXcRxfOi2g2allUcCQ8RyrVzrX/z1n97yjY/NeNZY
CzWO0kZkSSFEBoyEGVG5Wlim6ViyHFMkz0tXfw29SKnjiBdJW4QgichedUpSUB2STrulYglK2o52
O+KO94PMJFrx1sXFhZf/wGt/4e/98uJiw6hWuToYbm4DZ7AXkrA4hAJNjvwy95ta29ENm5G+7r+l
Ksn2S/Kg/Wnx+80zO4yAKyaNtrIpIw5NxxLtegsDeqd2ypbOT1tH2BtpXUzRnzwrXrHEED6Z7kAB
n459xdyAzYDoHtAhmrELn6KQ9iGBu3RQABXVqoOiLWxT7YBq+xfvfvOHv/C+ykBpbvq+k7Y2W2Y1
BKcUVi11d2OKaUwIufwMC6cZ/qlWCL8sPvF4gEeKbYHMYTx6AoPphLduZNgHad9xV+ErNYRK1bhY
BYiIMBsHm1WSWbW9u1w+/7pX/vN//O/qZqYLYWff1FF52rWkHdYChNipmcpW1jXhSTSbyLc8VJUo
JTD6FdW6cqt0aWEXq3e3ljGI7yVKiOPg0kJdyaHvQc1r01lhiU5mC2nVNo+D7VXxCeQkYtpoCVDF
rGqFWPea+aGj22f2Tv/ZW//4i9/8zLaZNbrIq0wdLL5m3Vx4NMvPkx4u6SQ+CkzJNYyz7dhBOPYx
DVoRVQARWyKHbm97AgAzNcZUi0Xzghte8i9+6/ePzC6XBQCjrBsAX0dlY+rpFRqr9YIeqTeQSXj9
g0REqo1Vu5OMx42cqjZIpsbxFbwZKDkKL0w5ykc1mCc/Pw+lSQFDxr7MROrg+m1azUrEUAfTJxCE
nVhIg4Zr2jlaf+veb/zZO/7ku0/eV1ckKtHha5TxV4idK/mxkFO6wagrrHwP/DhMFdQphfZyV5+4
IR+ItILWijnRQskCzKiVjFU1pIbNfLH44Rf+6D/7td/fwQmdG8MVSK1YMEDYf48sWmtHnXgxrDxC
vFfGIDMs33w2bLUxQDnvJhZSZvM6it5HZSRdsJkhxH4g9gfSgMirZ0w8Z9XORsdhY6Wr7ZmkM2AC
iVohaeyCDe0cmz29+9THPvKRD33ygxcX56parS6p5dxRHsKbrzFD5MtmZJ3plmfXrx0v86HP7f4K
f6ylrxRNHCalDtO4TQDK5NzXnDluRWRAZJiUZG9Jf+9HfunXf+W39MKWNqaiiiwUvXAqNstGJxVF
ouzfnmo/sq6P7peosElqzVebawxPaWVuGp5xKZZRuZRk3nQhk/jkbBIKNJ+iyLQOTOyWnILJiAL/
v+re9Nmyq7oTXGvtc+57LzOVg5RSIqVAICY3gy1EYSzAFkZmKAM2UGCgPRTG5XbbTbgd1f7W7v4L
OqKjPrijOlxRBOUuaHfRTFUGjAE3RswYzCwjEBKapZRyzvfevWev1R/2Oefus6ezz3BTqhcvguTp
vXvPPWfvtdfwGwhIsQYBZBZGYNFFoajQ21vqzLlH//Yzt9/+tc/df+reslSq1ACVyAqFbHOCGO0m
3bIZqrmTvieJ/0RSIyO5EQSRjqSv2yQa1F0aUWb6KLmEAVEvkUAacRahPRAEUYgKgUCEBAFEM7/l
Vb/9ule9CfcKqFQBRavPJIQCrMZWvj53J9EJSpCQYnVcolfoQysCZNQRQzt/naWdYRIfYOwEbfwf
pmtGB5sbxIbmD3oS+znllYzIwkpR7RMEpTBUlRZCLEAVhCUC4aXdc/fc+6Nv3/GNf/zO1+89fTcB
lqqouAJkAqZa5E2c/m7Q6jPWbc03zu3Nc/015lmxYXRpRbh4Q2vG3pGubUfjJBEJUYuYDawrJYoE
oJm1gAIgBAFiBSCiSLbf+cZ33PYLb1pdIgFURMi6Fn8mSXeOc/hc6b5kbLQXlMFO+30HIc3OL0T1
gOybnpPX9JJNBpmx5Oc7vVLkfuHQ+/s5sWMQf69t1+V1T6zLE2JgVSjmChHZEEdIsMSdg8VKlmcv
nnroofvv+NH3vvXdf/jpA/fuwy4BlAoEdMUakQxb2ta7Gqc8neh05DiR5UC3HTBeqG+CI/Texxn7
JFBLTk2arlz8tWfJsKKAwhqUURWIKKqA7Xe86fde8ZLX7J2FkraIjAAwG9XDWtON/RZQ7ugmeMwM
Gj31VUW1IltOiRfoAZlMyea2OposMXvsHMatzXvK4XDnwKJy9ARGN+raZFtrDQBKKV9XKf7FQcel
5iNQflXIzICoWQOKOkSo5MzZx7701W9990f/eO99P3ns8Ucu8HkAXdLWolTMK80VgTlAUIwYfW0q
O3OJ2tuA3FB7ToZgo2NF9DiiSQ4ULrveJEAQ0YhcUoGsFO78y7f+9z//c7funZFttQBg4Zr2KMiN
blDIYEG659YGMJmJmZeT32mtg0KdwfyrCDYaM5OXWEIbtC7xc4qJfmT5Tc38CVRMAs7cUF/PJbEh
RbBrUeAIOA1gTgqIZn1gZ5sW8J17/uEr3/ji9+741sOnH9SwLABVSQulEIqKNVcaQStDrxcErFvU
NUqx7mNLUB190HKcUiz3HhIOrDj94BK+qaOJ4LF3CTrEp2vJdiG1/Sz38ogRQKRgvXjXb/zRL9z0
yt2zqwUsFDADA5EACChjikCGAyDCSNPbEcGJZPzAxswZc0u0js067BhUdOQg42lFwvvJbwcGN3PQ
ADchGuJcjz+GSNcIMcfx9BOKNQvsWXJoXC2+q0WLaXZiZSu6IALGq8OAymp9QCCLs0mAUEkFC17s
4J0//cFnb/+br33v9nOr0yWoslAESkC0cOO4QMIMgmImidhl4de6qI2jY1cyAux7laeRnNmAjD0X
p8fZYauaxrP9hw2tGxrF49jYezoKJH30Omd7bxdcaoFdIoMTsRwJRASRkQRFLSt8y6vefstNt+5d
WJZUENf64lTbOnGrzS0QqL8QZYRTVjD6xGVGOHaoE7WuO+EgFSzYU1Owcb7MQz/5XOPDQVOMEa/g
3LLQUpOYxW383jIYRXE0FhQ1lpUAEZV52EKsRRcH8ML+uY9+4r989vOfulCdLQvZKRda6xVXtTWd
cTMCrN0sOuPSdoZtUS1CLC3ncJaNIRsioBi3Lepwc2sHstBIvpdbMAsiMW19lQx5Ao3YLUIN4sKa
dYEMogRXlX7Jc3/hDb/yZr2PJRQIQGTMOwWMkp4ZhQo0+sQ415g4U4PQxjdDQNSB0wunc7p0mxhF
Gn4WXDQTNXrzbSTtTl6vDGOOI8KIxlNM5XoojMDr1K69ybCttkwwMueYghXvbx/ZuvMn3/2PH3rf
jx+8owDcKQstla4qRGzcWdFiLnYyr9FYJ+kqNI/wcnESzyCjMNiK7mzgSIEvkfmu77Y8Ze7un3yD
SrnOiWU/Fay1+o0uR1FssV4dP3T8zW94K2rFWgjQOJe2PRdBIxE9AK+UOeeNoSsTVWSwNmoTw1i/
PzGFLDaH4OqddGQaS8ZEWEakmr0l2LRkcGi2z00rGrHFmgIjCIsIVDtXLm7/yqc/8OG/PLN3aqtQ
zCutW94aJjSGB0XVQPhwso/hj3vcqHhc5mLbxfjvYp+3I557pkxtUKE98F61bRTU9GgiEBJWr/nF
1z/t6mfsnqm2ix0BFmDGxhAb0RbMHqcn27pTxKwp8nEMTjBKm0EmFDvbyFUMopDMJdowhTcfy79y
5osbdfINzDgsDnuLJV2bR4EYMjoBkWDt+gEMKJp0uQN/89m/fv/H3gtUlQVWskTDePYtfSJNRM8h
BzHkI+q3YHwl40w8YbBD1xv002CitD9XLxTQ3h6DloSRUs10NOyDqlIAyw0AQJWWk8duePELb1le
4BK3gNG4lRMJChrD9xFjOz9kBNUm/T7xUFxVulGbNpismTrp+jDx8GJAiRh4aVzPyLH0TZiU9cYp
f3gxFA7T/Stp5FqgVXTtKGpavywdPQbzTbVRn/kfI70ALKj3ZXf7CH367z/5f33svaoAUatV7eas
EIvWdi4whTGv1O3i+0p0aCVQwWchngZVmkmTKFdt5F7w931Ubo7oUvBZj5BSSzHOotNobDVnnerP
n7qICKKqzZcERFBAa3O9IAhSCf/Ci3/p6iPXY1UoUVjDv42vi0CXDMgIkuzQ+cpwg9zr7eXai4Bv
73bMTtZvigd3fTH0XIKBSlQx0HMsc0NvC8UwBTlyxRsajvQh4ih988zwSxBapRgirFhjiRUvDxwt
bv/aZz/4ifcXCBqWuk6dSOpKrbPCbOO31vZP7ClSpD6MEvS6Hu1t/o/OKGrgzD6WE/lSZGkXqt4z
v9cLOPaaFDrVO1JVlnUHAChzn1sNpxBRQ0SAjS6iEfMkk9QY+U3WfOXW8Ztf8PO8pAIVQdMTRCRQ
RhaPW/xE992Dd8DfU0EOcKIjk8DvONVcfj2UEEUj//3yyR0jJmWbZjDDZVGJ9T7Fen02z7jXG1ZQ
jBVgnXBoZkVY8XLn8NYP7/7BBz76vpXsCq5YGEGQa4/k3vEUtiAaIwBqf2d/QudjmskNGafYdoTv
yTJNWRsOy2H0FDmhH9r7ytj37f8OZWLKGpM5a/MLAlZSnTxx7fGjVxMr1iDIGjWbGaaNhRJxUK0z
tSyHbcy0iPW4rSoixVzxJe0HNOKAijm6ZnKOnNwvXz0jR4aymzIYTUVstFz78VoohAatAwwIwqCQ
mFe0hecunf/LD773/O7jhSq0VCIMNYaZsd0HwVHgcJ2Q2E3Drn+DrzbqjMwy5WB6/UVHzNQTrI5M
R4f1gkxaA6V2RFK5jZmpznnRdi4mpRj08SuPb5XbvA+FwgqWgsZBm0AAmzOnpsVhKgmachjnQArc
tG5gZyoRFooYH3LEi+ZExxHY5aFVVYLqnWNUlGnL60+7EdNpgQ9yliZ6sUZg4HKb/vOHPnzXQ3du
l1hVK0QjPmXIPwJQmeDVYh7bKRha6vz508ag7bKTKCfIt/m8h7T656Dl0asmkc+Yde9Ds73T0cef
dTg/sTGrRMYTvJ55WoqrtRjwkSuOiCAzg1JA3Py4qXLNYzXjMJBB2P1Bc8/EWd6WdfbINa3Dmwm5
dhUR+7T7ore+F3STGNSNiFNDRSR73awTniF97+IYaWCmAbUAAwmSKBYUQKR9Xi4Oqa9+50t/97VP
7Kiy0ss6wCEQIjPWMGYREVAYqK6phhV1PPDq/LHJ4SVkXxWYa+SNP+zwF5xGpxF9wRWcuQgH4cso
Bshu2u3YItO7O7mVVm2rpshwPemVqs2YQYC4MTxlAuOJBGpnWyOxESZnFFQgJAiCmmuAWOPgIuEV
1mCgs6Q4e/dsLHL5uYUvodkbGYLJaZEYFcGo+br/CjPI93rz3aEE1MTBOzTYjSuSsRuGEBkFQZQw
VMCLA+Vj5x780F//3yu+pFTk8syoHt1GfisbVJsdiztC4litlMGrDJrTd1QphicyQX2GQSOFYbzl
vD2GtlWAb9SHKbaxPbN3STxm1ND5r2v5cQQsC1WVDZwSrGor5LY2hZkQ0x1uY27C0Nh2eYrVZea0
a9vKDoEphk0l276jd7Y1xeJ9EH466NIJ2ezncXyLcdEnOLyMVj31QEuIATUAK0YlhXCx/E8f+8AD
p39aFsbGo8euIAEj6AAx2jQ+WZjk9yCHhn5n2cVwtHNpPM945tV45eY7DchOtaio0yQiVIQKhAgU
A6+q3aIgRdgkZIxktOXHc2h7YRMxy4qcfmjQNqqNRI78bk67gxJra4j0BFweq6ZBtk2QZMTNNZVL
eCcEhiwCJECCSghECVFF1dbR8uN/99Evf//vCwWVVBxys+zVbREIhCQGYM8rMVhvDsUcp3sxo4Hm
U1g+wYNq2FN2zMuSBbX06WS2I1Fuyz1AQDLfDKRAnTlzmmUlRr3AcN1D2Ppxh7ePzuu1NglNTWuo
SHOikclanAmhkw31CmZ0ekBB4NA4fKqdV7c9oJgR9biWUG+LKqbd6yf5Qbfv0YDvtLIydhxgBISQ
SGO1c7T84jc/++G/fb+ilRYBpFbHo/FTZ2qGsvlUBrs4it0QTH7MXtNeW58waOieECeI+c3hNLHn
MJk7g7BmW6mvX6Q7dVqjxn3ycUQwC63SDJHEsEsbVR+C4uGHHrl46cICDosgkjmboCYIWkyyocNv
PwNKiP+a6omIHPya8bN0Bn0W4sT+CZl61EZm2qSNxPFc9NmxBxZuAnIazOsmqsf7sSOd2kkfgj6h
7DdOPS/bAKieoLMAEi717uLo4rs/+tp/+OC/rfACEYgoZGW7M4rU9NROj9OTy6nbB94ILiGvact6
dbDmGR31rhlJz03LEd8bZIWYjwxqbmAnbVlfTwPXxIaSwswIgBFeZeaYNdJ/cUl2zKxIPXTqwQcf
fuDpx6+o9lkVSqgRARcVe5ShH0ovggQzanDnM6W9GJ3gGHSU8eV0/eVBQ+2Y5/WiyHGb7nXIy1Fl
nbFbNG6KJ4RAKOaUINzVe1tHFnfd//3/8y//90v7p1WBlWhhaDuRfrW4XtkW4n4dOzBVI6QHc2KK
NbCLhbp80yL1z9FgJ5GtX+ZkjpwDBRwxNR9RILe5BHa9UAO7tLnJ7QdnAG2rSVhegyGCTrjoEAER
ZtGdFaHw7PL0D+78NpZcQcXStIEAEIx6Sn0JiNI8nMSNnw7rZ/+mWS0eaFaEbi9DhM26GPEEe7zh
82WoNoS8HEdGTfsWZMo8+pyaUV+drWrWMxYoCvZ4rzyMdz/8w3/7l//m/MXHihJZayWFQmqXV9CZ
L3jwYsuraq5Zi3DywdkNMGcSEeuJBHlGNukprX2XY+g8S50e5O6JRVJJ31WTpGiv2dx+vJxV4S8e
+8gAYBPGK71C4C9/4wunzz1Khcl0NQAjaAybD0roAY6kzoUeB/rXT0QtjCZ0fgSOyZwxxZpLlD7B
NpE4JJl7Kcic1joWeiTZao2lr0Fw5yChg14tx44yHogBdhy84sD9p+7+P977bx4+c19REDMglIgl
1riRvgKz+7DrXo90Eh/3r7C/5zoai2DGH37iE2NXdBK3WVkFPSihJNTQfldx0FJN3gfdvEDa+54a
3aJt3AsggCygAZixIiX3nbrrrnvu3Dm4xaCpQCQGYMBOmuPF99z9Jd5XJnA8tKqHGXMmEoUOBe8y
p8QzDjieJOyw2PprR9/NsWm8TGX74OKRM/f/+Xv/twfP3lMqpaVCAABVV17oErLa0ztxuBh8GxAa
vmq+dhGLsJU6xWbnfiWYGHbkJM5OyrPRp2YbfpN98PgX2XxT/CB0Cd9Jywc/TFsqlYiASLAPe5//
+mcqurDYMg+QgACASXBjEbkzw2o7ys7osDcR6Vb+OEoSCyg9ukv0onLYEhKploMSB35a7pgQJQDK
vU7KaY2RoEaco1uc+KvwW2hERgLEmvxFDCIFX+Szf/H+P3/w9E8XC1rJyth1ETIiiwgzMtTofXt/
YlewPXCUuV7yUUJWA4PDOvR0D/ZgU8OPRLEENrY2YvOvIDZiuuqmqy4CraMNoBitL69KQqwzHQ8m
A9a/Hf2QznAzhDyuCTe4lnZAVCYfJgbSWBbFN+/66jf/6csHrihEGFGJkBmV2jfE5JjNHcPuzseg
YnqwEdH4PKIXhjBYgplXbddXV/6NpAa/UtPPwUZLyp1/+TvLXC0NEsexb32OvKnTIxiKEMH5qHf2
cLSdEDvBJY3JzJFW6dxGw9kSJK5t3StZYqk/9J//05333bFd7lSaa9yrkAgY+CEitY/bqarJylfD
FyOCXbuL9Z2XsFNlUHu0V9opJjcVXEiJF4xIJs0m5xzERpidHH6L1jK56yIVpO8EUT+xppg9NGjx
QYikRSMiC9/+pc9rrFRBdbxCFEzfH0mcwTkg2+CIKvE6OfXUCA18mopz34DwoBP4ZyTrjwh5o1vm
Qsho/NhRC1e8LLfx69/+yme+8jeLRdEMRKgBBrnzVEefELPrU/Tq6px+fAJXHXTmHREyfKnpmPzV
dIUmZjZbPbuUsPxDwmOssNn5OH1xQ2YWEUVKRLbU1h13fe+ffnzHgYOl1pqQMvvckZ9gQixwir+D
91LSo0GS8VX4pPtBqvK9gKA0PG+oddRoEEBCshfjPPIYxiyHuiHAAqJAKSSgSiFe3Dv3qf/v4xXu
1jZyNSyN7HdzYpBYBfogYQBqvVo8GzUf05gg/fsiVY51deLUrdPxZgQu3Q+lTB6aMfTIT3ZiKuj1
f0Lj0ej2VFs5jtgoJs22HbSf3bwDEBlJ4cXVhS/9wxee8/QXxFSfuvjGRq8+rDCfWtVp0GmmGoFt
rJCJvIvlpMWItMIn1yegaBmc8gH658G3Tlu2D8VYxw78HIe8rqiFIBHqevCyfbC8/Stf/eED31dK
i2gQ5dNCRZho3cwTy4Umhtj2RTDXHNRmXpbpp5wOqTlo6UD47gL/wtIBIjwTX8cHuDt9K+nqPYY9
lQYW/vlAtmARp1Ax6wLxzp/c8fi5xw/gMV4JIRDVKOqg27olVCnppAMRnabWFJEcT1nRt/yVHHOe
FBBxaIGdDihTUtYn1ZBr+D0Cg8Yx3boVVN/87teXsAtYMVQRkezQ5Lgvu0wgjzFego3wNRoJ/u7+
W4JqknPDPgdRixO6xYmGyHSkWK2gqQVEkOShU/c/8vhDiISyNhft22Jr3EWvmmOw5T+C5TtOtzv2
KSj20jMK8cxF/vRp07HHM05LZGKIdPXhGYERBbWw2lanzj98zwN3b1HJokH6ucJ2+uMAbfyGsT+H
qh9txNMxNknsNUQaB0GGJCttYgBKTEWDnyjBFuytRPxB9bQljSBCiAKiUZ+vzj362CNKkWijDwQO
3j1TlCOB/fE7YoN6ZE5HvK1cAzpZHmQhdtlF/qb1BaV6m0exYzYWyzKz2Xk70Pk9/yErCxhQEQHL
ipcHt7fv+t6Pz1x8XBXE2sxmtfGPt+g8pjOkQQgkIDmcuUQ6ARoAAXQc9ZdDuxl3K6Tr7RN4fRYE
NLPCuZIvx2Ko1wku7bCSdiqfA8AJBrhFKCvkJaxOnX7EaAFpYaCAB3PsrLUvJ5NFPCjt9RthIqbH
iDFwUM6cChGLkctrSLMqYaczIpOK2RxuYjQ2BZZJiMLALBq40tW99/90CctDaoG6AGFGe59agFtZ
100B/89mXBZu6zREe1dVs8W5RNI9/+m0NE4ZHZFtbH/G+UFzEJxi4wubpZ2TWQc78YPUafKItS2U
GpFAQJarfQONoQaXKiAzqomOMFlLbATEITPQCDu9GEo3TbsdjktVLIUDH0RHObnYxN52frM8/6M1
BEIEXlRLOHPmUQXMzABkTMMANCAIMKyxO2T8o8ziNa4vnfMKk8sCsV2vgRlfV6aTRagJe4TI3U/N
ddzC2hQ8wWyViLFKV+4joINlgQvQXIB3Y4dqlcUMZ1rkV7qV7k+7wDP2iy2DoBS3iLDolgqPZjlg
o+YrDACFQCklarUEVKWScsXEpWxp4ARK1gsEku7nSuTeJraJNeKkxnPBeSmxZBvagGumY2FiZkoT
eqgITtpqvRcLmzmW6jHYQhw0epjLxiR3PxCAEKKsVquLF88rAASUDpBUmoEVNmZTIMJGXjWx/oIC
qfGTCp3QIG306aYqYkkpotSSxDjQm6DDPo/DGtzNMGSQOqVvmLMe7EGPc9rltBrarVv/QxpQAtUZ
b3OcmCYKMxCCKmFx+NCRRVlUtDK4eEyG10ECz7EUITt16lW/Ql982FqT9mLuOMcUG4L5DVJ1Mctv
Luj9LKVZTkesD92HgESIAKK5Mtp4mjWumc7UkgSaS12vOrsJPcJ5IuAn1xwYhNjSndxGrDOokq5b
zcasqdJmhzOqo0wsZ3zbCQfiH3p9rCV+OmPzRgENoMKKkJHUAovrrzlJYPQSGQdc5IA9iJ6NYp5f
2zBnue4aQBuDYTBqbb5WbMgcfYTJTyJyp41Egsf+aF39+SJUPcsgYihk++BOBZWCwsSYtecTuqOE
4JOOea7H2s+BS+2yNNKTARnLd4mJb6RXSI1XjDvcw4YZzqM5AMFRZgvdXPvB2GL0lrgHkjCuWCHo
4uorjp+48il6KapQlWhCRxbBfcSZjN9gdTn8rmJCR7SFfET8vxx52c6rFVOaJpvgQ0x88UwX8ymy
ewn4r6duVVc8i0IdO3xMasUrqsk+YvO027SfE51vh/wJSaBzcJQeC82drN682rrHmKKCYNysBkPO
P0G+uO8sM8gEZYrAZlpWNbFabMXh4Es1OqfYzhrc/p0gIGhkVLRaLZ/5tGcfP3LN6oIGJCAyKXS+
1HymirHdz0obMXfPALZKamlVYWL1Xbc5IzZO0nmyRa+o5SxwtYRlOIC52+tmYRA/MsgZqvdSg4dD
AnDcS00IHEfAwqQABViRuvbq6xewY5iHaPEJLfyol9aFjL3TvfBMJQB7MBSsLIY+6MCdb/hOCSfy
9WTK+m8juEGDVmCQEjma+ehEVb9hlCilyTTjCsVatmHnZTe9opSyAhERgjr62LEsZ7SUcHNwMAq9
xYpfi8Qisv/0E4eomSeazc7MBQzHoed4h+Vw3/Oaahgzd85Xj84XbE37YabvrLsmDAedzTxenvXM
/+bwzlUXl48joXBNP6jzDGw0thtxArTyihxWne89HaOn5JgdcRev3BvNM4vxGDcimGMEe+rj3JZi
aKa5DDnW3Bfr2E/41ts3gRmQiVfy3JMvfOFzbr50YcWMqAgAHX+3WEpoc0vSXjK+1Ek6n+rV84tv
fOc6MaaXkMuGz1FBdaN7VyJvLL88z+l4mpdZTmY78BwWAEEyjixAqHSFV1958oaTz6q0KFIAgsiA
WoQFOAfYnZkDYkiLIywP2qqR2UrpRss1W14zFbhDuXMMyN9yViEiqDoxOgyqWYK6XBO7YL7ElUFC
IBIwHVRH3viqt9Byu1oJKNSs0TQQu3IcQQW4INXJZ8P1CvtOUQT0zmnnUPfwZRZGn2ADSvI5smQZ
5KFJLcPYE0qQBtKfK6YNErLZMr/GjUATiYYDOwee/7ybao9wETH67sTgwT0GkZhiQSoAonVOyPW3
SOf/erJ5Q6wZXZJXUPg92Gxndkj/s9AdxulGzdfVbm8irS0ikVqdVqXUvta33fLPn3/ji/Q+IZZL
qZCQhIBZQHK6wgk91nGeMWkVoYy9LPmpMQ2NO37yFryInJ5ZOwpoRgToQR8EQAZNnUf7SaaDI2bL
JxNR23qTpg9NUlR7csuLX3Hi2MlltURCo4mHAAhCwqqZxQeGB5F10A5JxDY6b2OKHzsa8UtB5DqS
rhVCa1y93X2zI1QGcCYBT8XWndXcICMJFgouTpfdNAvyz5Lo5YEMPAgHrR8yspaNqrxYWhvNT2rW
gkJUWIMiVEmL/dXqF19w6xtu+7X9S5XCAgRQkJlFs7AkDDXbMsdSODN3rNPmSzMHexNMbzIrCVVW
J/Y5lkH2xbQX78px9HoexfoCvWoYQeWH9hKNL0OsU5NQYk0Y+6ZdPUIOlhLMcfyaOd0DXotCSSkA
WjEiAaNc0MePHH/5zbf+P5957xaR1qhAiQgJk8GqCQium9MmOfWunxv6GPI6LtRzNWPpgmCgjJ0R
FYnpUKAAIqjGohOh1dbzK2XBhi/Z3/YOPAvL5q6t+Ox2rIvYtjzFBzm+5djviQghxeaDOWMNxxSv
200jAADUDBVRB5UnAKBEmAmI6vuhFBKqAgBXy+rVN7/+nW/6Hay2RRUCAAxlpRiFyYTMNbHGuxXc
lV1q/eYJGl4BdW9pjpSwL/ZkcxWt5k4N5DFcPmFzhJlfrhvMdrgx7j1mHNbVLRKaHR/Re7zMQl7v
JVgPVXrNV6L0pTYTE2ojrYkAwHjx7MWXv+QV1x97uq5EoYjZklQKlAKFgGqcsikSfUAEUQgFQYCE
zLcChVCCGMdxRmEEIOHm2xzQoEAUsEJB0AiMwgBasBKsBHXgg3RzqMR9CEOxu9ZAEscQwEw4w8R6
I6vVMB1X7T56ZAQBFhQEIIWFAoVSgCjRCnXJQlpkBZoLYcVUKFgKr/iNr3zz777jDws8hFwqLGnN
twG7Mxjr6HWjAzefljMc4UZWrE5zp9bExs4JxCzOE0k3s2mE2mEvUiOnp+XzIS8PtMzPPGPq2b3d
ov4GZ02XEWIgAVnB0UNXvf2Nv13CQQIgRKUKFmJQDIpRGfc/SMq8IWoAjeabhAxuFmv2BmrTWUIF
BWGBWCAaBggSKgSFjCiCZl6zXrVrpEZmwztWFnXuSRyXSCH30Q0JRWUaImbmRH6ajMwIFaEoIBIF
TCAKgRAVEoEAkWIAVqKRBXC5rI4eOv6Hv/Get/3z31xdKni/QNlSqAABiAVFkHtVTW1Z6MTZPx+7
AFMjF+RusSxBl/Pwu9z+Z9W4gcIUHcLgw54COdsoKjKOT0+uVyERBmQEJEFhAOI9vqQOqk99/qN/
9al/f3Dr4H61AkTNjIgkQoYYhBh/3EJ1U6Y2Yq6T9NpkB0SA6jQKpa6i6pLAnNLND0EaBfZ6Kcdt
vHMgMw7Ese4vWjCCmGHZZdacC67ecQtvnYYYsi6SGFsIkWaGbhj+FQtTUSyrSoscpitfcfMrX/+q
X7/m8FP2LwlzoUgRgEJkLUhaULjmCWoESUrxOjQZmkvMJFivmSfsvF2LjOvah7ENU0xjl4qhlC4/
6/bTrRGdwssgddjbYwq2hxJd7Z4kSNpf0yxEqERooQ7off2rt/2Lcxce/9QX/2ZncWBPX0ISgaqh
waP18KTrKI4IyEDMQGTQOowAgMLMzeBbGJuuMtVsUkFgERQWFEQSRODmCQohAMvajnWiXPkad+Ms
teSzmH5+zPIKMceInoVq/HwYxXRgiGtiCYuxFeUV7K1Wx7avvuWmX/r5m17+7Kc+r9rFvXNItFAg
CECAwia35cbchuqWdnTRUut+M/CRic/5swh50juP7htH8CBcaDEUuBUkCndAn9kciJjtVw6lOxgX
0mpnmUjCoXpA0aSgPQkNKUOAkFAIQPEl/c43/asFHvrEFz5WlguNe5WuTFZCVCBQo7dr+76bwZkw
ohAyGJBRTWw1Z58iZGRhXVBpNWEYAZCQUQhRa83CpBSBIBBoXSq1qphd/Z8sIGKCjoR93gTzJq2J
IUbv2CR4bb1LZb0g61YfiaG286pQbS9P7e1Xxw+cePWLXnbby1978sobVnuwOs8oiogAGVHQPD1k
AW5aKo3SV83bDK43Cfm5klWdxVocTi8Zg1bLIf5tDAPZSX570cUOorrIJIUmHIVm1EmYgihLzIMH
WarmbIysa0Y2vZdax4fZ3G0EAK14V73113/7yNFjH/7k+/f0xa1ii7mShiHtIEptcQukCsHkVOaF
iQCQQLPeryqTsmvNBSwIjO69VKArqBhWBahFsVgUC2E2wntUwKpaoVJUr90oeDeGkwpC3n1hnZY7
5KMuL4M56ixamvU0zR0tUR3q66OUCRCYEUoAVS3hpc+97S1veOvTTjwd9ml5loGxRAWKGasGHMBS
V83rgqvGaISAWC3uOnSN3E6XHIR0m910j2pKQOrtxLadatWGLtazs8mAtkpZgikWdcXoxarnqJDY
9yLp1xIOqL2Z+YZ6PRsqAw3WhwDFJNiN8BjvV1xVv/Ly1558ylM+8skP3nH/dwRgi0pSRpYMRXRD
AjR9IUSzDrACNGNO0KuqAo1ABagrDh47eviqE8euvfYpJ48cOrK12FZILAyIe8u902dPP/LYQ/c+
dM+pU4/sVbsK1KJUDKK5EiKYIMqctuXp3FiPEZ5g4c3e9zHT4ESbhEfPT+vv2m1ZBAoqVhUd3Dr6
L974zltv+pUCF5fOVCRSUEmELFrqcQOIIAK11yXQJ7804ajOgcglSJGOxYkd7Bo7XiQiE4xjc4xA
1zi/Ce2zga1xgJ+9c3w1oOfRklXYJz5YpuFPZnYTZBhmyn21f0vCgihmCAWAwEpEQHRtdSuMspL9
8mBxfv/M7V//3Je/8bm7H7oTQRdYllQimRLMiCgiggIgAdCsNYsGXcL2iauuu/bqk089+Ywbrrvh
2hPXXnnk+Ha5UxZbCpBXoCtdVRoIUJEAa9y/uHf+1OOP/OieH/7j9775Tz/5gYblolQVawAGr3TP
FKVL31Ky+WWh3GdAq2Vaj6/NLGJXy97TzwyIJEIIIiSAiKyQKl0dO3zdu9/5x8952vP5DCgssCRA
EGSshSZNcc6CCGL0BgGATVEW7Ch7JeQMZexAPoNtDC3eBicLoJQL6MsNQDEEml+OWhTuhPnZQGKO
YJNBSrBG9evP/CZ/osmVo4ybeq/18KAp0WsFYAO7ZJPQr1gDQbmDe8vz3/zeP3z7+9+494F7Tl88
tbu6qGGlYWXgXgRFCYsDi4NXLI4dO3L19ddd/7znvPDGpz/nwNYhRQWBYmbWLCyiBZhqX0QGFo1E
iEhFVZaq3FoU23BptfeN737901/4xPfv+jZSVRQklRbRhOZkIzFO9qCRDJCSgiBMW/0vimLtroY2
6CilfBZLDjQ51AYWS9fObe6g5eyI8cNMkiPdxAiYBBGlgiUSKthBXRy94vifvPtPb7j2OedP72/j
FiJqrMdiCAanZSadXHd7zLQS2FLuxsTYx+bM+J2HobfR4W11zQTsGtnJAaU7Ea6b4syNt/R6N62B
tYEDPh2A/MQhlFBJq2KTpqrnB6DOfRdLiAQlX/dkCkpgRADy41dM7AIRSbQptQCIRSpeUYnbB8rl
cu/c3plT5x49debRRx976Oz5x7XWW4vtK48ev+aqa45eceWh8vDBrSu2yi0FZVUJawDNZtoiKKjI
BOo6zQQQblYVVUqBMFaasZDiAO3z+a995wsf/eT/+/CZBxeqQKxEViiCUIqQBhFkwMoJQOkiPcdh
IiZkMS0Aia9RbQeg3kvlIbmV/UwVlAwrKZaAQHxoB479j//qT3/uuTddeGzXoOE9ZTiyCnTpxeiH
Sidp1BQmmVt4O0is18fkeMfvXgcAHHar24/d9blw+59VvaOBDFSoTuhgeS0kHGG07jyw4AAyFoAS
Uia9EWe0PE2qlAMgW0UckVGYNUMFKGWxKIuSClhprXWllEKksiAFsFrCfrXc212aHoJSCzNNAWSR
GkBU91sYu3BmAdKAQqgQkUVXeqVxefTKgw8/9uAH/8tffe7bn95WCpE1LxEQQIEQ15rQLBm6tzly
Lr05xcg2XDIAUbyH0B1mYVqqLaruAApJhJYKytWqfMurf+ttv/r23bOXkEuEEsTZKUDY9Ps77tmp
+xO6Mxx0NwnKV0eSHX+z2KlGqrhO2Bxlo6vqxLRIg2K6ECPMJ872uTbjwEpVYwi03Y7kgi2ehFjU
UPfX6Z6FzkubdjSKkEHfsyCAgkIEZQ9XojUwC5sZFpIshRWCgDBiQTuEJMyGV8119BFCi2CMbBJ7
olZjfp3FENO22tZcXHpsdXzr5O+//T3Hrr7q45/5CNKKsNSgAZgAFRAIMrkFdeYaCAoqhR07sm22
Jg4KOqVTF9AsIWexzKmLGL4x0zOv/ZnX3vr63fNL5BJJiXYJ7Wh8UEJ6Bc4NXMu5dvSDOKFCmdAb
65Wm93dToiM2xa7Kjj7QkI/QCfCOe6T1X2HzX+xIYjW4/kD9lc8vG6KQL7NLDrtrXeqD2uAEWTQA
q5qlXqBCKBkLxEJRUaAiVSgqEQugEokKhYQARApbCj0SIDTcK24lGRt0ifFmIDA0VGO+obGAsoSt
5SVeXaS3vu6dv/f2PyzVQdZEoARBSDRoQcm0IR1npj7CbRUuy5d4/7fL57Y+NgoAFrSFXLzyllcf
Kg/zfk22Yxm5cvzDz9FrSxtVZTr9elJn0dM3U2ar10q3nabZOCAOHS/hosPi0UNQS0jiuuLdALd2
to9sePFF3hJU5rRBUAyl7WAc0gY4E5WqfdV3rMnrZhwLAKioEAAmQwdCIKolq2rzFhOBNSIgkCmP
jB0ToEjtpFlTAhFtsSeRmidfE6xFUJBZalEaFFidqX75Ja+5YueKv/iPf36hepwKVckKlRnWkYXq
rjUDWl3hGBi3zZ07nOEWSRIS1srXk00QgO0LcJxtegd2LeDKydLFa3miBXcBBBFerfSJK5763Buf
v7wohZSIrI0/Fg/GH3VVem1tjRYnxH6TIZ2c2lSJuIsGdGWCe5pfsWZxTEA26JtKXg88fOkeGTer
WRjhIoLTyU/oCk4UQvO7YjnF47wnrVONux/BDA2EjC+qyYik0csgFKi57ISmcQQMyAAagBENXUiw
ZcnXYA3sxm40JlQkJiYJAzMyK9aomTQRLWR79/HVP3vBy37nN36/xEPIilABQYUVA7fPwXb4gz6f
Emx4/dQgL+quey3PNbK2TSZQXba6Jyfkw527PkqAXRBTZ34fFMMF0KyJYCnLZ9z47GNHrl7tawKq
25Vi6d9YqvC++lukWlzfZ6Uo+FcOMNhPSD1veGUeS6uL1n6LAHO7hMzvYKwXNsLrvBX/MnjOukPX
PU8we0dNLrQYMgykJUb5zckw+3nMfbjqQW68AwuH9pQlAapp8CAMDMAETKJRKpSKpCKoECoSjbXe
FQKKEV4gQ8yAVo8Mmy3vnzvSGqAK1lANxNqWlpBIyotnlrfcdOt/+2vvYl0QK1hBDafG6BkQVDJt
demx3RLWTk7MSTuVTZ6m+KDqL1R3SIyt1lHgi1+GQqx0hYDPuOFGRarxEjVCpITeeq4h7BjmmeZ7
2Cf0G/p0HTD4bc1IMBYKHL3aYMGYaDx33TABEQu7yZTfXGyd1TI7KU4NFexpRS5AnItOD7nm4itu
iBlgoXK59R9dvymyICMgCpp/NFDqFm1LpnkktfoYiDCIkaRZ8z+7kJc1NaQZumCD+xcUAQEEqaSi
olSAuxeqX37Fa0+ff+zDn/nAltpeyQqkk7cndPuDkxc3CnfBY4mUfsoDNUuCmg58wiM49gptrpch
WqYRsMTFiRPXIiIVyrAAyXCFrTXbPhcb7OOg2Bwtd18eLEYOd9K6OES2/7Bss5UmP8dEiZdTRNsE
QTsC1AEoPR6KUQdzUH8JRcShwh2+YmFvRyA9hsyH9swFjbcu1ecBCpvQUwNmycaEiYA0ObOsY3+7
uplqIG1tAhyM41x71beOC4hCtU4dsihh0CAKpVhd2H/jq99y3713f+2HX1yoUkNlmEkC0ga3pHsi
Agi2O7izQLmFtFGjkdgat/pD0l6cdCMJZj8s9FMbXzItLWIV87SIEdOFeavcOnTFYVKFGRuyMBtM
ADr4HRt0Q72Ga3ZcaLvgXb1BBICqqho54AGOvr6/oFEnDSYsbVOvbwDv/krr9e3FfWQNhd2+TTZu
/PSPEw7uziPPTihcgJMINS3VXInVLK52RMI1jTxM9PwyrRytR0Kuj7yobqcfLclac1PYAsrafTjq
KKB1CmrutkUAgBvLilr2CgxHqk6PdAm02i8ULH7rLf/do3/x2L2P3UlFwSIARtNIsCbZNzLPolvN
1g4qv5UXWd+rlo9hhGWVAiW1e5FF6TYCn0DWadzx3vTB09h0Ekx30rYnNR0XsmYX3GgVtT/RWput
a3sNBucS3t4iEQBCooKwXFAJGsjEaqq1orF5BB4Sg5xKJ2TKJnb640usthHBiQ4iYUmzrol7J9+p
t5isb4JjsBNsR9gJrLnIkBq5RPyjALB5zEHs0wiLm1j21FUgJETTjvSjKQbbAnM5JUx3WfBd1vK7
RZnvbijptt64q4CJMvQTB3uC6/0sUis4C7PWBRbVnr7q8Im3v/k3txaHEACBWSpzXUYzoj7CpE6g
utuHI+PsemkykgAxQkWsSTRIJdr0xYEAFBlEEzM3d0AacIYL0UgrAjvCL74SZnu292bHqc63IOs6
kKGAGPltU4ahJJpcfXZSrcdBz++HhGIxtLMorYDaPMroSMp+C0cM306+mkdXf8VaouZlKN2lCzaW
Bk2jQmlIvceYIeh5lDC6n+gSlRlPM5llvuXbvN2iiS9otzkTaTNinXVbBw+oQu1d2n/hz9z8669+
+161JNJGxJqhns00ivXtVnHWaxs1bF16FCAGAiFAJUCMilEBKaSCBY1CPzMxo0QbE1HcXXi2FZ4E
YS+JwRlc2v/XPhjq+0e4XC0v7V3SoDVr6xThvrWKsfzaUhCItpaDJWTcHSjVog5dp3Sx0SmzOZdp
ZH2lVylletTYRuah/dY7ULSfuljvjvlwsHldemFWeelNK9rMGNRCUOB1+a5ZM2sSUlLsnqte9fJf
/cWbXrW7WqIBzaMwVkDaaqJi6DmKB6YBqc062t8XBawafKQCUoAEoBiKEOnYH0LHKIq90WTQ8eUb
umKXMGo+057efeTUw4jAosVM4UUInIE32CMnB84SM9hKzLnyhoDYO93udqbE9sDIBEB0JVlzE4Vo
EzpCf0/sw54N6+E4kagN8zJIgHmu6DOXGP4I783L+eXDNyz6st3HRUFAQtF1RAEpuELZl3f82rvO
nj3z7Z98a0dtV7TPWEmt+6pACJAbulOwoLY2aW2SBUYsFpv0WwCNLsXa0KG5xGYEzi1Gbr3jkwlO
DByQyVtOI7lsBkYN6kTQsHr4kfsZNItGUIBQexCKtlq5fukkfb6Gwf+E63ZeJBtqpmY93O/ujXJA
RjiUkj2UaCUiFCwlLOEPin1bmLIWbmZ/B3Ld5kknANA9jaRZNuS8gcA9FWcKlNOLzdgh2b6kbWMg
wmagD4RiPMuBCih5idt07Pd/609e9Ixb9rUuoSyElOHPWrOHQMFonDjAqB6b+MaEohAQtCIAJAbF
jCJGzxQFCFTR9pgEWgUaSn9G5xEkjAzXNzPT1yTnJhs5RID7H7q34n1VKujfoj0+2g1mD5tdprqb
y9xS1TSgKQZqaZCYoX5i3BbYnjs7jm/jpOmCu6+p/sfyyoKm1In/GywIGyPjAUZd4+yrL1uBM1d0
c5gHE1/WA7/EkF0IQLWXBrMwKyx4SUe3T/wP7/6TV938utUKCtkqeAuYNGsgsbHNnSsXYBENwpbP
EKFSWBRYKiwVFahKUMrgwIWIygILggJFoQAiqsbUFNszCLLdNdJ4NHvzxcjYwZMvNBVRAFBi+eCD
D+zuX9zeWQgICuAGqWmuv2jcq44yJ9Ht9hwkAR4712P/9s+JItZMypfjiADJ6j5cUDSjT7XKxXSM
MI2DJ4EPx5QvezSTL+cYI8H1Cv2RmEiBDVyu5oOQ0EKV1aVqe/vQu37jD6695vqPffqDF/QZRVtF
oTVrxNJiGLW7QjdFGRARCCEAYSGMwiCAWkMF+wzMwNg896VmBCAgAqXUFhJpbTDzmsRMyNjGagSB
YLYtZ89i7sOaZINITB6CFy6ePnPu8eOHnlIZ5ISAcCAOzbHwEGs/Uu6SSRw4MfkrIVlAdXhvCYWz
BCrQ3G8i7CWHmq8i6EsTVMzPlJdvUAOSAuOIMZCFEAtEujgIgsvbK5mcXMwZ2vyO1RQwd3cFdO9/
DZchaTA8aA5xYuBqoVS1t9K78upXvPGp193415/70B13fevS6vyiLErcRkCu0T1iPJZFahSJAAto
LVzxCmG1AwcPHTh27OjxKw4dPnroyKEDhw4c2FlsLZSiFa8uXrxw9vzZU6dOPfDwfY9efJi13il3
CBWz1potBDGm+Wg+UCgwLLNJp16hEZStwGBnHIxZiRQEXOnTpx/Dk6CZEQiBGAQ3ZjHV1TC0x7IY
PIQabT+JW5VwDEKdqRjnvHvC6r0TgCLMbxi0GZ19mKTqxiYXGMQi/tf4NZdN1XTFX5uGZeWYrlVL
0/+VRhodoeUNEAozCpLQ7rnljdc/9z2/869/dN/3P/fFv/3RXT88u3u6At0U0kbsWLRwBRoAClBb
sH3l4Sufdu2Nz37Wc5923dOvOnriwPYVBZUlLBSWhnFLipQiAWbRu7uXTp977If3fv/r3/zqj+6+
48Lq9EIpUqJZG21sapYnI5PJicS0SARQQ0R43jnPW6iMAwsa9kxJAIBECVSgYH+1//jZx4FBNAop
UHWWspmF5D9c7XH7cZDLS9O0DoyGIvmOkzS0Ywex2+3W4Fv8wFL04obzi+3u72Ps2df8plHIgLk2
cA7UO3NM5tiipRWb8v1hRjgLRXIB9FWgPFgqST1bqoevxrXemqeL4U4sikKvmPTixc962Yue9dIH
Hr7/7of/6cd333nfAz89feax/dW+ABDR1tbO4SNHrrnyxFOvftq111x/7YmTVx19ynZZsob9Pdnf
XQqLFuK6OQhIvBSNyACiZOvqnZPXveCGlz/vl+9//J6/+9InP/f1Ty/h0qIsWUiYCAHZ2IYyI1Md
fdCg/jCj2MFuF8DfqEGiRuhwFRFRUjCUK1jtQ3Xx4jlmQVGIBKAJmEE5OmcJ14rgsgxHELTR1Wgr
K9o2Xu5MkCDoWepL7iRQb7ZqouV1kqrtHNl4+6tIqr0NUCCzxcknTqB7Hb4up/lyPs013S0eNybb
6B3IIaY0akOGf0GIWKCgwosX9hH1dVc/9fprbrjlea/aX+1evHShqlZCWJRFWZSLcnt7e0shsJb9
JS8vVUvWxslVIXDr3FojGM3HJEQxQNq9vUtA6hknn/f0dzznBS+4+SOf/MBPHvrhVlE2Z2wFuCIQ
5AWJAmBBDQKCRVrmIsj8DA4x0sacnQ4RA4AwiwBrXYEIKmAUY5QBnr1ymr3YrqUWQzxo9tSEVolH
UhCJra5+q9VurSoxD/sEUDtagl0G763R/vEbQhvmWE5f/kgxy9grpscmeQrt3RarcRUyQ1MyWGBF
JYDav1TRCnXFQMXh4kq1IAY2XBtewnLJAiyMRKSaCQuKMLAiako+NhGj9WtCYCLFQETF3nnNBDc9
5+XPvuFn/uoj/+HL3/ocIQiyRg3ACEq1mI9MS+Ahc5Vs7U3RUiECgSqLBbXKa8MPIecZ5R9+zGDz
tmJ1H/NaksVWIMtBkIWOKJzeMSgs0mMPJTdhmBGaQFNjlYExn6De+dRlnlX58Id0Wjcoy0uvquCJ
MZfZOYRs54b1thFI1d7QhqpRcysAUMFCqYorZmZDFAMRJEQgKhSQGJnGqu58CwqZoq8x6/DeS7GA
UsjCBSEA7p3VhTrye+/8kxuuf8YHP/4+QBZAlkKRAqgABIQACoBKUKPk5gu+SkHmDbdPiPZDCbOC
4vCBK4gQicx0jxucwuynpicJ4LpWWOutjU2GpofJ4TX2LsicoZgPPLZb1HYZSDkUfj8QBp+Zhy4l
bAwAWgR6X/2JwWn60Pg6COUY1CcagULyv2JCvwmA3IhpVz5Qy1f8ylv3DeMUuRZCEwbNhhXLRCsQ
UAqLUoiACqBCiISK2qxDWAwtk0AIGIAROYC7XV8pAbEmQiiwQl3tFGWht1YX6HWv/PV3v+OPBIgB
EUoW0MiAKzOFExTBFWAPVapF5WGofRkDPcemyLXSLApo3IKdq45cDQwiFYCWGgyN+VD+fN8HTwAX
YxpMtnisI2iZZjI2NDdq/xFiwASpsP3qaA0JGor8TA8mgL7ai+7NKWbJesadJFPAGiNCRq+S0Sxh
qLcnlYeCM9IasnYtbySUhU1/WkCAUDXu9thURdoIyTZzB+NWZnKfhNi2CDKwCCEhsK4KUsxw6Vx1
y4teva+r933o34nWQgBSMBk0zEqQBZUz+E61t2pNyPUv2G0XH0UVXbqIhKgZDh84evIpT10uddtr
aaEDQ8bYIzYg9kokT2xNbKY/EwEiDu3exaJPGqmY1irrxS9trvIaXQTFTD6DxoQ5kmmt0AE8wV8u
61ia4KGQSLjpapqpttGgQBThrqDMerdK40QcW5coSBqYQApARKoIK1QIXF54TN/64l/VS/2Bj7xP
ALUBH+FKoAIkJUWjlyb+cMDnkSYsg4O3PWYcplRZVfr5z/3Zo1ccX12sVKG0EbRk9K0Hx/nKJWev
Eusrp8NH72/2Fl/+DhravqQZkbuzsMx9tsiI0Ovg09PjuRjofkrO1es8EzyW/cueHn2G+qAFqY8B
MqDUuYwQC7IY3lJtvyFU64qJ1JwEhFr72nAImSR9MtYRg5lYUIgAgVkj45ba3j+jX/OyN7z5NW9f
VajUVo06ASJGYkw0DYKUq7DZTmQKFsmASGtY0M4t/+wV2+W2AuoIokiPrntCkCshDpOOTYncOV/m
PK3X0dU8HNOBriu7HNZCitQ3N8mzV3t4aEcmIebmx50pzM/8kOREPWaenSI7pyeamJCy/hYh0w0y
/qyCxICCyGgkfsh0eUzXR5hIiIRACKVumCBw82q+jgcjgBIFihiBBbQgUEm4IIUKuRSqzsMbf+Vt
t730dXvLi4SAQsQLkjKtfxSgqk5euiYML/XymTc861nPePZqXxNiXXN24G6YaX2eNrlrUIKdqXlX
4mYAtdskDTkRILRuIUKfGjgFywmoCcBCmvERa4971Zx0zZfEgjnhiCZUzAEy1mlLv37mVD4nufNt
bRwAkWdh6HrS+mLp3bUb6/iIH9ljsww3OyNw1AuwVZZuGfTNUsQ6gWl+iIBi2USLaRUhADCwhZFs
r3udLtVxyoBiNLeQACLSK706X73tDb/5yKkHv/njL+2UW5XWhh1OyIYUIgAghAiILCINK0LqwYgl
E18vs3poW+tVd24CAiOD8Uoy5FsUQGEUAVCgFrJz2y2vO4CHq6UopUS0aZMxgfn0lsx7T9fWWgng
6dXIWs5VSMwwUGqDDREQMYZcmBBCcB60WZOJtCgoxNFK1gdBHhlD8zZ6NgEof3tnYhl6fyceeiWh
XT9XiZQIUrHiKP+VfVdr32zXL2B9umCEx5s4riVpS5Ar65l1AmUI0bVqP11fCGEckAwj2m+Hjcg8
iWbF5bve8QcX//2FHz/4g8WirFgDgrCusbnQ5FmIjW4jmwgYetxd77YAFAqbXrzpvLNCBShEdHF/
/5U/+7qbn/fSS+eX27gjIETAYpxpUVr/xyY0QDayF8IM+EYAhGp7Z4vcgL2DC/sA88W2EgN1LxLR
BArkOo2icUjlEb10OyHKJKeERFJgtFFUZrj0x9WDCrScGWpaAmVoBHyyCSRldrPHvwgBIJSq5D04
tnP1H/7Lf/3ME8/XSzlQlgT7gNokWAJsGP4EhIAGReDwELNNolFJqQzBAlGjgCIGULBYLuVnrnvR
m1/3Dr1PBAsWaJyV6sfm6GGN200tNtrIZENtjyI+6mcTyN5gjjP0pUw8bcKf14QeumnzV63pcYy4
C+N2xYhO2MQnZPcyO8rsVnczhgbyW6GZyyiC3cDE15SHOPvMcXqXEAVKXFQX4Zornvqe3/3TZ1/3
vAu7F1TtXMSAgoRCxKC5LpWk8ciIiitHJbWasR8ja6yQAAQLWlQVHr/i2t99xx9cc+R61CVBwWLM
Q4xp9qSP6p+Cjcgygqz1Ur2HmKt/mKONP0XxJnMlUD7uzrd8DcqsBZ/uUPpFK8mY3kVTzvnZt5+v
KdfiuHIM7P090BsjfBXxxNdog5C5btRs+BGD/WNdIG7h1v651fFD173n3X96042/sFxpggJRCSAL
A2ogFBINzGhKofVs0aMaNGeG+F14FmI2YzxkESmxXK34qkNX//G7/6cbr33O8mJVUonCpECaCR8K
Kiace4FJU3FZLRUaBOMeMQtuAYdBpY4oYzYD2qbe/Uv/q4OVGOPz2bey052jpkj3K6C1MG368sax
eMbyyyH9AWMHS2L+mgjTvUqXjuBGBHcnbX93KMqxh+m8GbosprtKtSkQEIBCtVrpoihvvukl1S7f
ee+dWmS72JGmQ9L4B4kjD2ABR4yvVqNsTa0qQEMWQaigAmQiQFAFLfar6oYrn/lHv/PHN5589t75
ZUkFgSCBoBbQgmJeBhuOfqY4fLAZ6jyvGgjaMVySHCPytgKKzYWMq5dvG9/opjozCpyQ2Vmf7vP/
8ypTcXpDND+R2p48aNWYAxTIQSKkLMyHXa2kXW7GtYd63zFxwb26XHYc35As5KbBou6CASDgxndL
VQD7eokF0BZ/84df+Ou//djdD/9ki0opWKRi0WwMgtjo7qvQdVJrnUiICCwiRApqSR+soCqICAtd
iRZ42c/e+rbXvfPoweO8K8ViASAoCCC63lgEgEqIBDRqGRmAOBvB5wyRIX+k1c13MC6DDyJs6O9N
KqAmsKO5naAVm5NSdkbI8ZMcwl7mT5yTxKZLjKCiZVo0M80S7Hs7TE8hB9lbDxlobi4EgSAiG3NX
BsCtcrFaaRa85Wdf+fxn/txnb//M33/57x69+FBBSiklelkjjNAwwiEyXjCqgYICZjiNSESFCGyp
bV3xUvjksRtec+vrX/nS26pd1ruwUNvMgKqZsgsjKGlKOkGUmZaT/bCY2Xth9MmoaQSs/+AMe6Th
kEOvjO+kErr9OF/4X/SI1TP0mpIByOYl+sUnzaIfODTFS5d7o6cJiSwm4ZcQm5LaxOApl5TD0U9z
Ai5vqDdCHgqN+zNqQNEsSm1pzSKrxbYqdvD+x376qb//+Ne+86VTFx5B0AiwUAsgDUIOEKZdZrVZ
MDFoY4WMIIoFV3pJUB4/duLlN7/ytle89ujBq1cXtVSgqDSDLhExM3ZgYDKqR4IiClDbFvIyaJtK
7FZ7rDQnc+no7fqLJ77f0RdUtV4HupInNDEDqi/p9j+rMheTfTXZ88twaAi5I8kUskgvBWZ0uycd
R8ZpSDsq8TGZCP+jxUSqnDji8AkSNL3pAWgCVmBkK6HhP6na3ZtYpEJEEVJQKIFKtIYVbQuU/OBj
933/R9/5x29//Z4HfnJ+/8wK9gmUAqWUsQzEWj8fCRu/MRZmrQ1kSMHi4NbhG6674aU/94rnPfuF
1xy/brUHUBFBYdRn69LW9IGZTc+JAQC5cR+nDmp6ACqdHQsPZoMzTAUgC19p2HjiO8rHxacwCBaz
ApA0uEcUGd0DotYyVwQ6AWiEY8xQiQx7rDgvwsVTSIGwmdxwZY+Eid2M2s/52r3Ty0BHdi+GkByN
Ao18FueYsQPQqOO03uBoVVBELAaKrTULaFpAsaUq3H/gkfvvefCu+x65+6FHH3r0kUfOnDuz1Hta
Ki1VJSsAIBCFSkFZ0tahg0eOX3nNyRPXn3zKDc+44caTVz91Bw/t7620FqVKQgUiUiuLdFAtAoLg
hIaWork2g8w589oMqJeY3UKOHMFmEXOF6CsfxQ0F02hVyOd89J1V9UsW49x4HOTuUEbJhvo782oJ
Xs65T74X2ywBOieDGweJGvJXOPWDoMdHAhZTAAEqRSKoq2pXL6nEk9c8/YaTz2JhZt7b3zt34cyF
i+cuXLqwu3uh4sqcyDvbOzvbBw/uHDx86OjB7cPbxRYICUO1t7qo9xQpRYWh8lvOnd1M1rOobq+W
CNMP2YspaVOTAJjbaQPF2FFD+UPB15xrJFWMjgWxDH/WLH3qoK23jBq05zP/aqi8XqY40TiMZXps
Z9v4jhZU8lub8dR4bco6OpgGbeys1qsQGj5aBYgKFJFikWpfeJ+xQhbYVgd2Dhw8cfA640CmChSA
SkAzAIMwV0vNu7yEqlAlMBSoRDUR0xBqQQYNBIfW7LbVdVq6MN8ss7eFFzLs61ebmfj4ikz4jDMx
mbKANh2JckTXN5f+TPQXm12hLSHjkEPEHaeC1LWpCxJi1+f80DdP9h8RgIx4GjbOQgJgZGABRClQ
UIhwtVqxaEISWEHtAV0YfWoQrYBKIgBBYUJgBC3AIEZ4kFnbABzn+fjKWS3+KBOql2BuJ5qwbWTv
orekdxdY7yKOIX1C4mou0EbxBJqFTre+uqwA3LwB2SZedgqFJ4F7nB38FVPUdQixDQRfNrOoCBAE
tIk/AozGjAYQEWoBMwLEQokyyE0TqhQrAQYEpGLtYYVGV0OAVMPnsG8jtjVNyz1u8wgryEKO4Z0N
lG+6vBL0C9rk8ha7lEvEoInrvH2poheHEvvMvoR7Ajd8GRzcg6s/qMg5zoo6x3Uzx1DIlijKnHPn
I/1iZPqY9ZXtTWif0pnzUEdp1JkPeqYL7Rio/Z2G2DVkZaeelCBg7bfBoBFazx9A0ADEtXpsw6oX
o6wByGC68Y24OwICG+JY3dgJ6rGiYxHRLXmgfsls6HDCmCyW0fvewlNaNnYeFHys03Nz56WK0U4M
/mhpnGpX5o7KDxO9lLlBWD4nykwfVLVd/Foava+FP+jR+HjF7AcqTbxobzg3O4ps7XHnH2nAW8BQ
rwOWg9GKLtE7UDOlqNupMf9gkrqP0xA60JC/pCZ8SQNpRhAAMpo70M7ZEiSb2EcyJ03szxOf1JEc
DAokBh9Bd8GMDhBa6rq1Bzo7cRhSADzBFsZzvVRaa3IThd5crZMpE4DL/+UIyoyQOt5g3Y1GCrbB
FELHewNNXBE0HrGIJg51DDLqyRqiGGFZMpkM5nAJE6QZx0WrV5TKswDEfEUqDyI0VKan5s45H3dD
660Y5wU6+14dREHITF8jSm6Qo7M9esMMdT7Ief2oJ2cGkW0cwdgr1sINVBuN4as12oQAG7pmGfsa
iYz1JpmMdRRCTUhsnDKAAAkbUlVrztEy3hFQ1oaIRjrRkFNFiS3LyQCFBS8Ww1+tVcrQd2ofcEg4
N7ztWLcZ6BRA/8AMyHjD2z1p8a2cJ8JQnKO3sKew41T7XXg4Agqy5w+brmYHecJlTBMlyGBI9GUc
bL6tJ+28TrAkDA4sRpiu5Ei0pO9n8Pd9nfNek5Iul9UdadU0ccGuB55Tldsyg+g/8fbX/b91hsex
fkT3/gtiDUSulQstH75O2dhstTpnWlPWjVm0oKBgqzSIAgrAXrG4fnEER2jVe5TUENAQXRmNgHaq
hXoX2/s4vU1ExMIc0lB4l+Ma0vrKJ0x0RwiHBv9rMT8BWlINN/Qe2JPny4d3Z7KfMg+6zX3k4Iv7
oXOQ52/38/qirggAwiAoRvkhAgFNyQwO3SRJCBWsy4d4CtDa2HS6tm0K1lhYrGu2fvZiR+HeoT60
Q7EEFLA3988BuFmwAEmP2xKrt72BiJdvexajE6pEx166SsDNrKSdbY7rkmYlEUFDrkEFjlNWxNw1
p9RoE+NvrKJM2AdMBKDb0+X1hoeAbZmfZPn5Uc4dSKMN0/4CffBrCaGHRqmCoFu8tPWEI2bYmzWH
HpDkt7q7HbqOEktQNz6zng3emZg52qQe0OxtHZ/p3x1J4CZwgEFptIQOYXBcnW+cBMMVZmNqRJvw
g52oIZlVBloCMbFuaM41BKHYQaGPHGPyfFuX4Ro9gazKlD+26Yh3aPWkMLFOdmzy2KdmlaruM7Fg
/gTNfiIzspGK0bOJBGnb6ZK27HsHMTEvJTXY4MhUq/GfSm/JPc7iNvH8hgIg5iZnUXq/dV157KfJ
bVPFa3lmbe/0DYlBzKbUpwnu5aDcp20SJeZiJknMdUBaXyrWLS0JIx76WnhoB5EYGbWPBoSDJCLG
DTeLhLxDfvbly0XHaCzStettLI3seEE56n/BWxmLHb2o30yNkXw0UCaz/LKhwG1Lssycy+4l2zLE
jfdLqwDbTYk6pRbYlsGD1IIT1t6RqfO6COq1sZsC2e+qoIp9zrZyE00S3ZIh2ME0N/DI1ljZTvfE
GhqiV0AMFeFK9e+DWBD78dnFQKwVlUFmdGed9ssU+WtiHGO7vacR5BvGEGsjsoAp3ILL03XbdNxx
VlsCXRHMyILCtS2ut41mDckA/BltjAiWfi7BHGEgwLW/o9S9+QPSn8QuCE4km8grYtlXBGUk2zju
3DQjxuh3/Sd2LRJVS6gC6Fd39ftckdRBQsOoSOKdpi8Ocukz5XF8E44vQ2bkf+V7w/s3/XL6/4wA
WeSbqUHcXsNZRuPINJltmiB/La+1nCsuwcyji6/MeNfFH+QceHiZtYNjfuu1X3s9WPCDSOe7EVMW
AGkE/kWEGym19e8Y7beg9UuRlgoeemh76iE8aPpjTtRML5pE2Zio3RIfZygdbCjwbEY+ce9t8YdQ
Q1M/7w/FH9CKcExkK+YCEBvH5Ax6ErLiMciv39eICZAPXPbRWbWfdaYXTPyT4uzc6eAisS8jJBSN
zlQuYcVhpTYSM5p1bkLhvF87M5os18JxzlFUj90HgM9lvzOlFhuk7BMbutmpk2GBtZZhM2qbJHzf
g7VVpt2203tuqgyZ5RyOVDE4yOY7L6zHV7WsdUKzjWX6BS5aeJTfK4lCWDag0tcb8nJOfWcuFgT6
BrmNfrCzX6TIF3WOQft9NHPb3AlJFLs0k+556HesMXPXZTaAekehmQpkdb9cUKAFoXZWMBFYdFMV
dGr0XeRjNXk+XiY4ExhERgtNkSWdZPlrw7Ix99vAYjnhSFq0IXuDDU4ZOgsbayHX2J4MtVo7hJJg
9ExPLZyp9lzUQkcPyMvLlKOQeNN2cAAAE3lJREFUG/uMzUZmK50JP5q2hZcYbcfkyYv8XNf5TaVU
u8GaohGbNkE0qR4EYUoPL/xIke6upV8/GFh70H3Sovdteao6wzfo+7Z96z/dOHgf0hiZ0cJm43R8
HNupQRlizBa9hTWmKfWXbUQYDKMxzNFAHDlbnHJOzOxjnIFM2F1kXRmcRH8NnhiSJgaLLeoyqJWe
81iLcTB/c+Bb+0oswEgYEJRJd2rbQBvSY++NYpl8hWbEajQ6EYAtERxsASCQxLkEVTuD7a2Ybnx+
wzvdg0tMwcxMJz6WwoBxe9es1QpDrS/CYEnfyzBwDOIecyq75E/QS5oCIm0e02WYAnyi2dSG07km
NjZH0izL1q4jONhJd2wnIqFrkcqWvWa9K+YLCXX3IY0jqcIT9tUCattcmm09Jxv3NI4aNote1+hX
sImuIREsTOzJyBmITwallEH9l77DvIfb4ceXyyb7aaXhOI77EgxzieqyN0e2X6HI4VsmGjHMQX8e
dHpU6V5dJlg5cXqPk+zuhT71/f5as6BFfHU8NkVyeqVp4cu59mcaA5KYQ7X2D0524z+NYOPGfsp2
xv6EyxvFXJsGEbgm+pKPcEadNyXM2TjBfZpjppADby7SXh8xhLEN8Il1N9rCITjdHxR90xvS7yP4
TY15M6m22qrV9CwqkGXsnXpgCZjcOM56r+d9jGw1kQgS3LGx7oknGBT2C+4r0mW0VEN6wuA4Tfmu
bTl6JlNINrNEnGBvK2KpOsA6JaZ4k864Y5I47X8tEgrHmQDFRoqFhqoUxlqeiRFsPgby8sCae5kN
aauT9FKY+IkS5I/05hkU+0b/5iyeHNMBkJmXMbQnAE9WqRnP+YdC8gADuEr5dYnfY+24YuTPeruF
LnpNn7pBPlTeJcewfETit7kugxUm2pklhopkmLLFRrjaT+RwDpLBn2VL9Kao9km2oRCQI7npZGq9
QguXrZB00KGNkuG6qRrPjjdYCwenY875Wgwl7LWhy2prIVF4udtaiw61N9OrKOa2nD8Xm1c9IAGl
QUua04Pq4Qjn+HmBIeO4I73NmikQyl7VgSfHkAE23Z6bTmb294WZDllA5ODThFivNpHxDV2WCXMx
NAlY64iAuEZS57NdAKRbatlanCjSjgCoGZrY3xD6yYB0YK7mXJApk7ExbOVZZ7lQ5odKFCYTdcti
HyRmW+rg0wZJGs/onvjk8UcYmrxveIpnU7HCcoh+9p9cZuTtQUgMjtJ4jgh/sKfPXRg4TyvZ263T
wDIM6HY6gXyeV/ct/S4GhtLFkR6YOU3WnHpkirahLbreESoVISLmui82KJ0J6ivPPooOdZq4zdoM
Dzsnh0qgPAbBHX3MSKbqmNNWmEXS02TuDrp3UON2UEXTS4NwRK9ttEr37rENBm5ekOKPBm3kXYJs
7AwEfcXRQY1/52KKPrV2M9/xGszITwa9i5gGexDWnO81OP3o9pFQvZ3ORPa7CY/ptoXh03zyMXj5
VAl7j/kD1pzH549dJqKoYwL49s3xW9SJcysGK4UMO6m5CIweESQff2AikTjSAiGdIIxJCMVUjBMD
kCJHQxeAk4p5T2Ta7LgLjBCgmjf/tyEIWnMLch8k5fPEOrKlb93QDZ/pRjlUuHJ6OE5oG/vev5uA
ks37EDdhFz4OlAdJEUG3BMvMprDj3/akC0OxLGbQoHf4ukFbCbhpddW2BMxrKsYgi6jE2ppxMXlp
yMgYFJSaTxixJZTY8+2ng/2IQWoqMTivr1njWzz1Vp2zgBUTuLbIihWbPJjz+LyH2IGwJ8CHsfMj
ePHtJCrIaizsR2Lq3lj35DKgNsZuJPQxbJmk9pw6Jc8PuhPAzR31F3G+/kaCATgLByph6WmZuENO
MetjJoKtmYRzZE4ROosVUjAgJtaM3/voI+5OEg6P9V9aRZ6WTOe9+HpRdbtXvahdtEa3rYOb2Iwo
ixnfuTC/TWaHtpzI5VozxyjzNrr3CQ84sR/GIELTZWuGMMIcIfeZ5ceGplFDUC2TTNkj53PnkQ0q
uzIlEKaXPCOk2nLAaFOa4hnvJUH2mcPjb1p7mLTklS7r1R6KORQ2SctXJpRMEpj7wlEjSxDMnM/z
RPB3JNErNTreTuroEJHyqWf5APHeosnv2220R5CZqHpXa0fM+qohzyo+WP+26zsemDB/5h1c9L14
8d5SbuLgbIq0Zj6P1O4oD1qEQUq980TaR9+0nzFJrJccwGHwFWJ/O0CQzAoBlC56Z6wUhuSr6Aih
pdsWMbx1miIETzT4LXML5XveN84Nnb+2G+cJLKJ/D02Ub0WFE+OPduAScaPvufOxju8IXbpMnfw0
Jsgp1mZfKvYhEXpxGa1gN9TCc0pS7/ehi5gUtFVYUmgotoYYbA5qPAtPYvTl+TnkiKRvuoGPPSht
vFxSSjEJV++hdM1Bg8iYptcg7EIQFZHuN49jHU8ve4f6d49exjktJ3sYkqY0++mnpWOVIns7P+6V
IU0rWLV/njYmxITUds0bJXd20JuABA1kJpPrJNj8D2JP/D0Ts6yZbik1x+KzW29iQUZ76Mu9Vm6+
YI01DsuywA65gLbtQr9YJmcvRGRA0adx+4HGdtAONj7zn1pCp8Ku4m3lwGzRXkzTyvOpKs0/qY3G
HsCKHFRhK8XZvXWEaJotASRdTAMDAISxi38EX4s2YfkbC1XF0DZn58MAC/uzAxkkvzRERxVtxrwP
s848dQdJokwkGcxCQO3+X7OwKIg5iKnYZGTXZLcMYpOvXuxZwkvOG9UPSzkzdWznPSp8CY5gN8qe
cuZ4ao49binfOi3ZecFG6FIS7AXvziOCsYITm/nYi+NJDCINEpp8FICzAfPqHaM+y80RPd65OM8B
yu9lpB6GjURIv0u+H8Plggi6WyyYnvh6QDmJT7qVkLPKI+Y/mFg5vadiTLYd+h0BJ0EBEw737QQj
VgOmQ/BoFIiTBA1ChDmq+P7YoVcAyJ+zdR2Zwn7IQUkZGxbkZECOwB3GVqTTevBUJiQ0HRxzr/MQ
gOKNBnFoQvFk/rJVBEJwFbS8fbOI2kML3phsWI7fRnsYZBphx4og37Iqs8M6F5MuyP5P3+pgRM7x
Nc4Rfssh2aU1VUxR1pZgQ3rVazcbX2EmJlGWZrTmUDEoqbZtnzli003z9/g4w/WGtwK9eKeEDV6O
J0QM33l5Xd6lm2m2lr7rT2SLhKcBhMEonP4UvqlT2mjAHI+DIM5+ByFkDy0ThTt6E9uYIBwRtR4w
wXjkcMecntFERfB8d8wc0b7gg2uWVrB9YR/5tYhH0Fwrtr8S26rweQzjhPhtAjEA5oPKcjqp8UUp
3SHRSInMNP8zB508nRKZ/PjpEWynUog1+22Y+1DsXyLEB4l4iMqQs721SM3yjaZvCROR6YHcDtD5
8ueOiF+wyPIZf4l8LWdQk4ZfxEqt3nVo9deCqYDER2zUCKCDY7VgDwFifUPb/M7+vMVM4lKSMEIY
wS/Po2K3d0RgssH2FIzDUHXRNFDbhk2G7ABbkxyMddBjVYBTzqQ/vv0gMjeDFVbCRZb98+D4PFPj
YrRoZK/GSL68xhSTiV7da79XErMeHeJtG0AV+fpksdCJyL2eejHNAwDQWgc9WovJDZFge0Xa3vZE
imnfid3xI+31OMxsPdr/tvvW6Znr0AibuB7bU6w12Ej3g4P92liOORo9PIhTHnpBC8Ixk7LijAKD
dhYTWw/jEt4pQTMW/kbsr167h/xWrF002Hl3L2/W6YsXEx4h2MFuqKcwxOVR4uEcQzMgvGyau5kG
AONkGJ0q2oI1Bdt4GOQZ5ndJBsHqp6Au07Jes+A5x2G1piuZbZTTFwEZkJ9dzmXWOOgextLGIK7d
TqlcJHTMKSXjya2HHaHyderR5GHbAQBBEFBi2m7jRIinGzDllGAJ1Hhw+mNNf6XFjKUzfMsjO6wx
mJ5MOZIUvmFxL+7GuwnYTZCxO77Eyykp39sbGvroe9v2trBZWsk0p33T+BqtXWozNQZywBb5NiH+
1Xabv659gN9xc5ZoMchWpb1cImLWbQ+4GzXE2KJnQhVyipo1Ew3HXG3aUM1pMSZoUO1nNwVtbysn
jUYL1tuhZoET5SmIVE6PqBMIF+HaYDodbnJyEOusI1/z3NYzFmFE1cajJ4THk+NTBNkKhENujmQY
lHcat80fcnc83WOmFmvXJhZDWjHSXw+tqGZ6c/nv0sapIkepKFQlUby4zYIvxtLm6YVuTlM5MWXz
N6Hzh7bVx1wqfOmqpxu2cpXhvTdiR0StflMSFPdcnb24YBbbOiWxfjbtmDruNRNxOdZ2najSb6b+
8bJxLcExUXho9ODF7lT6+KZewYA6A8pfSV39IXfSkcgwZ+HRTllnMRvizDFnrIWc0xjqfd5p7JyD
NojhLf3OaPwjrPUM1rcCxyCJ01DpFmtrGRxIt3uI+VCP2X0BRwvL9ko+5pt65lSFkWOyIySWr13n
txSdIWkQTJCQ7vaZcb3IFbcH5DRZY25Qof/rzLnswxn7M3+RXs+TuYyx8jnZQw25Rgzgh1oe+9q4
oTLetWTp3QxuHmT1QUZDpYOtrtDahSmu2ek+Ra/y5MRANmhoFaxKhgZ3CwXKIRY79lJegkL6dn2X
CGSxHWF+4nCbPMhICkderzrnBiVKU6dXYpqexsLFM/nK7dLBk8YKKhOHEjvwp2MOso/QtpPCDenc
+NDKoBO911+kV1fY3+E+plwEDEI4aAknfSL8TnvR3yojxEMuw/Kb5cVjYMVuQW0Q2BKyDGsT54Ch
2KAzplf5MAjsyhnnI6DbhA7Cn4bmolNYv70zmrlcK9KWJjlry5whwbb/0PCUfypab+EjP3H4WBen
4EUhae8FXdpw2tIrhuXPHMMN7b8keCRDl59dj/t433GnlAPts8dMrTap81mtoBy7+eLb8yX88hwt
lCADLoicCt8uBJDAQyxi+W3vbky49E7vHMe4bdPfLi0YNMgJK0d8a44ETRI7x4H5+ZIADWTe37fr
TlBQUn5i6y3z6UynByc7tTgd+zNI29PBoA8q531XhfS4KoiKHoGuitHfEsoqw4Bg6KJlsO0jiLh4
ZaWUD0X7r4I+vglbRJ+94h/4RLShfL4RnRrv7tKibyJXyEHx/IkfJ7/hmlnwJiyAN70yM6EkvRXr
FM876zIw0c3MybJjBvPzeorFLjL4RkU+L2HTPWO/m5WWfJ2FNJCWL8hUVs4U/RjagGj0T2S0+bKT
H/kr2IKW0ARgG2R6q9ilShpN06vmkfPWibaA5yCK48w5goXClNw8Ia/us8+nGBZmXmrQAy49h+3V
qLWLhsIJtH043VhTCjfdtws22NMmv5medv5sIjaQCqb0MbJYMJTn4dYc/Df42o92+Mgkc/sSBTZI
N3bn/CzDIZT751MCRR3z6u3tJAYLz96OW/7UKd/ofUSZk2Psl549dRcnD7KZTezoTAWftH5AvqSX
czCYhVQkPK0jNzp4JuOmM95epcsZIVhxob8BXaHRCXlDr8VW8cBKDx3LJxjXX8g7nLFVv83J43zo
ea++R86GjBlDjiMeb6i+2HT150hB5Vz4oG7XUBBJYsA/9AYWaWWpvK2LsyBWE9JfCf7E6HXTKkjl
FEr5iHu/nze8hAHHiBI7SnSSOV22K/xEgeMcWrbEraPD3aC9OMiD7ZVkDOZfibTCN3jIp0EkcqvZ
VTEd7l7+QDPfWLX7STvv0E1jJdbZ8eFRI1hEsW7MUOdx+xEUsY560G/XSX9mOQ1iodrHv85ldbIh
AnTacWkWgfo2AwqC/WI5jr83PH117oZ4iFn6trgS67NS0ssFEzPTnBFnLLfPoY/2zs7zt1CiExoE
DeY7lAxct/2gxxzY7RQyfe+54tBN0/0pcljUCZi583UZBg3BLsNcZ1cCw56DwsqZnY29VAQgERQx
1FP72z0hgr0SJ0McNC3y5m4Brl8LPMlRfe3Fm/QOwoJDOgew1vsIYkjLEYs53XTrJSJkPgt7S1r/
FodoGezB5YvAJEBVQ/Vk4vrt9TewAAsKEKD5CQEW/mbzm6nWZUWHMr0k0hGUhUGl1qBXzrEbTXQc
HbRUTKZznAhOAneX8xa2NEdiuScozjHBuUgzFRMg1aRrcy4dzxkCOFqRsVIlmA5MwTfFQl5OBzcx
uY8B7iJY2R6xh8QQcPqt6B0p+COdtCA0OIJkNi0ozQ5La7nHOPSZWpY++v6JggWlYdmO2fyglH5K
3Wdt41w2bGazNiiyCZshCacDaLru7u0Vjlg2semef2fSFpjZPrcyiHY3wjQ5Z6OlpWN7D4a0bXfw
pDR3r353x/Qi2OdLI742gQV7YnGPmRtv0yi43rCSWT4MhZk5j372uDOUenrZ5lCJ7mcaWTOjtGPe
E59t78Q6zZnrauiKDU/BgglVziDZ+kOZ8daPa7BvVM3jSRJDxyk/xEJq4gAfIQ2TX4Ckz+cpbz0d
wB0UOXZSeAN8j1mk5mNcg+E+OE3zlmIPAiP2OHpZlr1JWSLf6T22Y79ZOC0Mh/LuhYPgY4OEy0pQ
uSKT7TnFTWk0K7rXCMweIfcqV05X6otv1LofGesj9rZahk5Px+l4OZo+redHvkZKWoE44Vw4lIpl
aJ/B8irNTEoLewaFcR01jN5eRPNSYUPB4HwzJ5T4A7scbHTQyMTmzbZKiUTkzyvtV/j/AWJisUgm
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
iVBORw0KGgoAAAANSUhEUgAAAMAAAADACAYAAABS3GwHAAAspUlEQVR4Xu19eZgV1Zn371TVXbobEFSQaFwQRQOJS1yCGgW3PDPP52QmC35KY+Iy0kaTJ4l+zh/Zmk6iMZlM4vdM4gSIKzQae/IlmTGTXcAtLrihEDfcEBdUUIHuvvdW1fme3zl1LtVtL3W7+96+y/n5oNJL3apTv/ec97zn974vYGFhYWHRmBCN+djjDwkplrTr8V/SASkg5PjflYVFmdHeLp3bF0i3/8fwa/xemT/eoh/sClAhcMbvWgDn7C4R8CNXtMpJOeADmQwQFvDW51eIt/l1SSOwK0LFYA2gAuDsboi/dJH8WMrBZZA4PZSYzo93HGwTwF8gcO0FN4v7+bX471iUD9YAyoz2edLrWCv8739STpw6GVcJ4LK0ByfnA0GoP9wRQDYFFAJAStywrQdXXtEltpnfLfMtNjSsAZQJcZeHs37awQ3ZFGbvyPFbCCDgmsGPdr8hJJwJWYh8Ac/mfLS1rRKr6RIt6QA6ICJzsRhLWAMoA+Luy/JF8qspB98XDlK5Anwh4A31kVLCT3vwIBEGEl+/aIW4xrpE5UPDGYAKP86DO2ca5IbZ0eS7Bir6wq8t6EI4mpDk6nbpndoh/GsWyD2mZfGTbBqLduUgJT9Y6M8ZDlIiFAKiJQORK+A3PSEWX7pSbNXXRoARhkzNqrRha/Te50OtKnM2QvBrS9YiGM2z1yIaygCSbiz5c4ok8xF2dNBIho/R83eM8SxfKE/yPCzLpDB7Zw704enulDzWXA1aMvAKPl7MARe23SJWl7YaSNHOs4Y1cGjcZiM+FJKOUb2g5JdSq1iwQLpdXSK4bpGc1uRiYShxMiT2kFCz4AtC4DHhYF0hjQ1ty0R3/DmNQZhVgwdX/L46yOLqoQyFProU1y/ClY6DqxwHXhKXZziEEkHGg8tVQQLfLmRxddsyUVBnBtFnL1kCyTfJ+zGz+UCEX7pYNqfymCNDHCsljgIwQwAOBN51BO7uCbCKK40Zq+HurR7QEAZgoilLF8lzMi6uTXvYJyRdozdodqO9PiBDvAwH6wD82QXube7BU2d3ifxwL3v5Inmm66Aj6+GEXXkVzaEbk8jlGQ5xl6g3j4cBfP3CFeIPw/3e7QtkursJhwfASQDOQIhjhYMDstEuJIgGgCRwHCDv441cgK+0rRS3NUoEqu4NoEj+VnnphAx+yvCjH8CH2P3sIrIFCbgpByLl6tBkT0FR7DkJPATgHifEE1JiS9iEd5wQrp/H/q6DuQ7wadfF6RzMXp9+tCL+mI8tXaJMSm+iAx9rpYNfiAAPdOfxamYS8k4PJguB/QKBo4XAXAEcB+CQphTU8sEwayGk7IL7CPXQu+9RQnouvIwH7MzhsrZOcV0jGMGYv6RqgvFnl7XKk9Me1vohwjCEGHJmpqshFEk4P3o0Bv7hQJFAeR8FCOyksbgCkxi/J7l68urnE290RwquBjSuphQEZ+3IoHcIAR8SE9IeUrxf3owivHZkfJJd0FEaYlXitR0H0nPg5H3MW9wp7q73PUHdGoCJeGwFmrJZrPcczMgHanZ+nw5nSJBwQkdLGKcXDhyuDpKbB+1CaHKVet1RQkI9izJS3g9vgPcjw773OxThBwKvm3bh+iFe6O3FEdOAntFGxqoZY+KjViOM7iaVxpKWNGbkffgjIqmeMel2ePx/hjP9EDLgcZaGN6LrjhLRZ2p3KLon3lv/+y31Y3hdjhXHjGPHyBHHstTr1ArqcgUwy/bShfIj6RQepeRAyvL45XUKunKhy41xAUe3rRJP1KsrVLeWTQiBH3kO3MhVqUtjLxMEx4xjxzEs02dUBerOAGIb30+1ZHBGT2EEfr+FcoU4dhzDZa3yU3SFBspjqHXU1axoNr7bpyDj7sKTnoeDCoyNjFE8vuEgEaY8CN/Hi0ELPjxlO3L1tiGuqxWAGh/OVHInvtacxYycryIidfWMFYVQsu2QY8kx5dhyjCt6D2VG3awAxvW57hx5dHMaD/hSRWzKciDVYFAbYk8g7M7jY5feJh6tpw1xXRgAdTHUwGyfAsfpwUMZF0dGJ7J1NVuNF3g2kPXg5gI8HjbhuCnbEVJJq/VPtY2aN4A+Kszz5MrmFFp35hA4wpJ/LEFR3oQM3O4COi9eIRb1z3GuVdScARTLicRUmNSs7H8AfpZN4aKevJIfD5l0YjFi+E1peL0FXL/5ZVzCVM8+qtQaTOavWgMwRKdrM3UrxBq+s6LseDeuP0/OEw5+kHFx/K68DXmWG3SHWtLKHXpQhviXi1aItfHPNAYxH8CbUdJRNRtG1RiAGbjhEjduXyCbdmQwCw5OhMRnHAenU85sff7KwewJKKcOQ1XN4pcIcd/EHJ45u0v0DHYnfRONqmP/MO4GQOIzoUNQqxhD57ly7+4U9nWAmY7EwaHEIRA4NJSYJQT2b04pDQwly1TAlF2FadEXSpUqtCqVE1B3QclNNjsCz0DiWUfguVDg+RDY1FzAq623irfiV5BSiiVLIMZ7Iz2uBhAPp930OXmElDgtFJgrJWYD+KAAplCfTtmvmnak0vLD17GHcVFhWvQzhJgq1XMAz9X5n2QWk44o15bAdgCvCIGNjsT9QuDO828R63ml8Q6pjpsBFAVr58qPp9NolyFOy6bgcBkwJFfyXiZv6BleJXAMp2m3GEfEcikoF+cKQUkF5drGOFTSUAGhcHBnPo+OtlvFPeNpBONiACbndGmrbMt4+A/XgVDZV1JnapHkrBY7kkRyi+oD5zEhIZlopP4R8JilFoSQOR9faOsUS8crD7niBhDP0sqmcFchQBiEKn/Whi4bCEzvdB04KRdObwGnjFf2WcUNwFRA3vc5PNiUwjE9PgKnwtlUFtWBEAiaPKU6ffjVQ3A876rSm+KKCsU4+/MB938eH814OCZXQGjJ37jguycHyAVygtyotOS6ogYwdbZecWSIs9KeTqtt3NdvobgAhIoLIc7i3w1HKoWKGsB1G3UerQSOC1QUufIumEWVQUCQC+QE78xwpFKo4B6AlUaE5BL3bgZPp1zMLFi9voVOunEKATbtkcNhunyj5kolBqdiK4CKCwPobsJ0KbGfOsyyK4CFgCAXyAlyQ3kIFaG+RsUMoOts/Vn5APunPWRDVsMvQ/U0i5qDIBfICXKDd2+4UglUzACKJbkFZqpKa0KX57OwIBfICXKDo1HkSgVQMQOYT32sxmFK1lDBZc6iukEukBPkBv8V40rZUTEDWKME/aDYZ2bsgS0sFPnJCXKDw2G4UglUzAA61kYViQUOjVVqs7BQVfsUJwQO5XAYrlQCFTEAijkZ1mJv3FBipo0AWfRBFAkiN8gRckVzpvyoiAGoTioMgQKHpV3syeKyVulpYUAukBPkBjnCrxvOlBsVMYD5qgmdFMLBSZmUin3aCJBFv0UAgeKGw242UmjOlB8V+ZA1qhuhYBLdOUx26dOZxMIi6lZDbpAj5IrmTPlRdj8rVqr81Gwad+YLtlyhxSCQCNMpOL15nMYm4ZXIFCurAZiKbRsAd/8M1qU8fDhP/Y/V/1sMjCBNXZCPJzfncOwcICh3BbqyGUC8YtuyVnlDSwYX2Lo9FsPB1B3alcONizvFheWuQFcGA5Bi9Ty4p64V/pf+TmaOnoafpV2c323r9FskBI2gOQU3H+CmR7fikn//vcitnie9U9VZ0tiqRMfUAOI+2/Jz5BFeBsszHo5nrc7x6KNlUbugEbAWac7Hg34OF198W3nKqIyJAZg8X6a0tZ8lmw/cE5cD+JrnoKm3AN8mvFuMBEycz6bg+SFYbe7ql7bhRx13iO4430Zy3ThGaQBStM+DyyKpvOj1n5OfEgLfyXqY051XhZHGrFu6RWMi6l3sNKdV+csNUuKbF90ifsXR0I28R+cWjdgA4u4OuzGmXHw37eGTlDmwzSaEKhA24utbWBio+mhSRYhU9bm8j/8qBPgGu1fyZ0YTLh0RQbXlCf/fFsimyVl8zRG4MuUioza6w3Qjt7AYMaLKc9wgFwLkQol/facXV1/RJXoMJ0u9dskGYKztPxbKk7IpXJf1cMTOnC5haDe6FpWA4dqEjHKL1vcWcOkXVol7R7ISlGQAxVNdXdLwJ9zc5vQmV+fzWFhUDqw/Sv2Qx81yzscXWWKxVCNITNpYScNzJ2axaldOFf+lqtP24bIYN3A1cADRkoGzoxcLF3eKW0sxgkQGEBVnxtJzsZfr4hnXwR4FHknYFqQWVQBGiphTHIR4Nwgwq+1WvB0Vpx428TaRGlT3hhXScfDPzRlMYUFbS36LagG5SE6Sm+QouZq0n3EiA9g4TVd0A3AKS1rbej4WVQddYY48PYX3FuPskEhkALNnF0saZu1m16KKQZ+HHC1ydjgkMgCDRBsGC4txRKkcTWQAbFWqnkngdba70d2KLCyqB+QkuUmO8q6KnB0GiQwgVrL6MVvUqn4hGE9MxIjqQ6zW1GO8u6Rl1hM97pu7y5qvY96mqGBNUYvyghOaE53kFHqg/tQi+BhRvvk63r/h7HBIZAALunSCcsrFI70+truu6uZo3aAahpnt/QLQ865qWoLphwMf+JD+/1oCuUhOkpvkKO/dcHY4JDIAASGpwb7gZvGOkLhfFTK13V1qDvHZPr8LyO0CJk4Fjvks8KmrgH/6NvCPHcDUmYCfqyl3SB2EkZvkKLlKziZ5QYk7M84HnA5N+rtcB38ftbu0qAEYv97PA34vkJkAHHQccNg84ICjAS+jH8L40alsja0CEtLVU/ld/FeMq8MisQEUfSoXd+bY01cL4CyqFKrJsgOEvp7pGSCZvB8w8wTg0I8DUz64+8aNy8Of589uexlw0zVUwVuoZntUpd3Jp0rq/xOJDeDsaB/gCawv+NiSclWXF64Iidwoi8qgONvntBuTnQQccgIwax7wwY/0ne1VhbLIUIwRvP0SsGsb9CqQyIkYd4QpR0khtqQ8rOfdGK4mQQnkFZLdvC+4WfQKYB19LrsRrg4Y356Eze0E8t3A5H2Bua3AZ68BPnEFcNCxmvwkunF1lLFEJ0eG669uAIJCsV5/1YMcVP4/sI7cJEdLqRyReAUgLt0K0aWH5H7HwT/qinYW4wLO3BF56dfTv2+aDMw4Dph1CrDfhwE3pe+s6OJEs/1AMNd67W+A49XUi6VIU3GyH0cToSQDeNOI4gQeVucBEk7JZ88Wo4IhMWfpfK/28/c+CDjkJOCQE4GJ03ZfXhF/CNIXEblC3e9AuUAe/f8aCYWSg6qmqMDDfJ4iRxOiJANgmTpe15HYktcfStuzze7KDTPbS6CQ0y5KyxRg5ol6Q8vZ3hxmxTe0SU91Q3ZnEcDWTVBGwChRjRgAlckOuUhO8jUYjiZFSdohnRgj5NJW+QEBPOs6aAmi7hdJP9AiOdRhFWvJF/QJLV2TqQcDh54MzJwLtOw1wGw/gjfB1D66EX+9BXjk10DTJCCsgQL26gBMy6B3SeDQtk7xmuFo0lEuaQVQTQs6ILMOUjmJlJ36ywCe6bObQqhJH/jAhL006enmcLY3JE/i2ydB5EPjtacAl/5/rbg/ZhMqkMoKqB2P4WiS5yZKMoCNkSo072N6KoV0IVBLgsUYwMz23MzmegEvBewzSxP/4OOB5im7P4Qzthr3eARnd6fFkmAiQu+9AWzfEvn/iekz/mCP4ZSLdL6gmmy/bDiaFCUZgI4CSSE9nMhuHn6oOr2UdA2LGKLZnoTO9+hDq0nTgMNP1b49dTkGcd/erBBJffyhYAzg9WeA3h1AdmLtrACcAoSAz8oQBYkTAflQLFKZCCWRV3XtWMtOL7LY6cUuAKXDEJe+vZrtM8C+H9Kz/YzjtQ/eh/jxSA4dX872DrD9FeCeG/VqMK9N63pKbUFr3t+rT+oFpehW1Ag4FLHOMteumS9DrE1+84n5WyyItUie2ezhj7bTS2koShMi354zOkOWBx2j4/Z0dwaa7ePg7xjjeXotcN/NWrrAPx/9J+Dkf9azd6krAze8XVcC77xaey6QQtRZptvHJ76wUvyplLIoiVYA1aQAwOp26W3ahB+qzxQV6mNZ44jP9oVeLTGgJIGkP/BYIDshekAzsw8StzeRGp70ctZ/arUOV/J6VHby5LdUmNVi22bg3df1wVkt+f/FCUPo8HwK+OHqdnkMtUBJo0GJDGBNO9yzO4S/tFUumZjFETt6EThWDDcoirN9oMlJUk2art2bWSfrUOZAs/1A/qSZ0en3v/IEcNdy7fo0TwZ63gMm7Al84nLgsPlRp7kSxC3q2i7w+lM64tS0R22EP/uDxdl6CwjIzWeewzfausQSTtbowLC1Qod1gYrlEBfJEzMO7valKkkXU5FYGBRn+zzUbJ9uBvadE832H9V/j5bs3b76EG/AzPr870O3AY/+Wp8FMEJE8h88Fzj5ImDC3iN7B2YF+MO/AZvuq6kDsIHAiGToCYhciJPbVor7krhCQxqAaURw0IuYFIZ4xHUwg03ubFGs3YjP9pxFSSq6IyQnIzl7HTjwbD8UlBsSbXTpnty1DHjlSaBlso4W8dT3+HOBI8/SV+FKY06CEyM6xKGh3n6FVoA6jKTXUAi0P1ghjk32ghAvOA4++uJBeI8/w8Ytg43L0C7QGjgsg768Vf68OYMZbHVkXR+NoZJM9j8SSDVFk70hcxJNTiRcMyrNDX8A/tqpZc0kP2UK0w8DTlms3Sjjr5dM/ljyy5vPAzverCn586DgxJzzVWulGd05/LyjQ3yWZdOHyl4cdAUw9dZ/1iq/MimLH+/sta2O4kkmFKIRU4ZKMokpNpPA+PvM0b37euDZu7Wen+cDNIIj/wH42EK9WR3RrB+D+f1H/h/w1xW16/8P6AtJ+BOy8N7rxVcv6RTXDtU7YEADML7T8nPl8ak07vVDiFAqvdSwe4Z6xEBJJpzl6eLwv/GUwuKJbAkjFQ9dvrhOk3/HVk1KGsOkfbSvf+Ax0aoyglDnAO6CMuj//g7wynq9P6kVCcRwYEDN4X7AgSzkcdLFt4oHB9sPvM8FYvjobAA/WSAnOC5WsAdA1OurhFda+yjKjn0gv1OTZc8DtOSYmpw9PrD7GYuy45g8ISnMTMxDsQdWAY/foWPxDHF2b9eHYyQ/jcEQv5RIz8BTpH4ebqSZ/qjkzzXs+/cHJ+owhBAuXHL4JwvkMV1Az0Ch0fcZQNcCOF1dIjizVX6vOYNZOxrJ9RkgyYThRiaZkPSc7UtJMhkKcf+dMmRudN94Roc3ebDFaM/8LwBzPjF2s76BkT/z83ZtBzIt9TP7G6j9QAH+xCxmBRLf6+oUX+pitliXku/s/rn4X4quz0J5jOfhIV+C9XbrPuQZTzJhVCRRksko1sO4C8MZ/8FbtU/PjTNn/f0+Asxv04nrfVaXMYIJr96/Enj4l/Xl//cD8wUYGnV8H8ddvEo83N8VGjAKJAUuT3sQhbw67R3Fq65i9E8yyQMte+4OX37wiNElmQzmehgdz863gbt/Djx/v9b+8OuFbuC4/63/8OBrtBvdwaDkzxJ49W/R6W+NyJ9HAMEj4XQKohCo3tWtA7hL0RIbJbv831Y5qQl4znMx1Q/r0AAiBWa5k0zeNxXFNq6b/grcc4Oe7RnlYXiTs/28xVrvT5QqaksKc12GPm//P9rIRrOaVTu4IfYcJZh7swc45Mud4r34XqC4AhSTXULsK1xMDfjCqv3pSoWI6uT06iQT+vXcZA6YZDKGhWLNTE73iiHHJ38PpJu0y8Moz4dOA046X298zc+Wi5RF+fNTNSl/LhnksOKywNRsACqm3osnzbzPBXI8RNKiOkNEfm74WC6E5OeG0yBxAnkJiG90X38aWLsUeOtF/blGe3/Gl7VUQs36TE0sc7mxovx5o/7MWpM/jwaK2/1Q/IJZFpZfJPdELzY5DibXU76vya39zPeAvQ7So2CW/1GHFQdA3OV55FfAutu1yiCVAbrfBQ44Smv495gehTdHEEIdKWpe/lwCTN5wGOIdZDHz4uvFtrgLVNQOMtmdO2T9A7iTGV/Mxy7hs6oenJE3r98d8utfSWFMwBGP/H1KjP/72zrZ3ByW8UT3hEXAP3wrRv4KxdnMivTOFqgUyFqVP5cCcphcJqfJbXI8Xjh3MC3QtWGIT9dTPzC+fL7w+24BXngIOHwecFA8+yqmxx/p5qd4UCWAZ+4C7r1JuzrM5+WGd+8Zetannof3YyJClYKRPzP6w+pxqvpD/UaADDj7E9cONM7v84li3eBvnJjF+fWmAeJsa6otMP+WJQOTZmQNBbN5ZcIKic+EFSV/lrqAFQ+0TjhPb37LFd4cDmYD/KcfA8/eo5Nx6tkAjCZoRy9uausUFwwkh3ifAbRDOmiHkkAHIZ5wHezn+7oA0XADXCuIV2BgZIbuyfSoAkOfnNwEq0I8XLnlSWDtsr4JKyxg9fELdVVmYix0PCNCJH+mC/aLy+tD/jwkJELPUzWDtrgOPqKk0R1AB/pKo4cUwy1dKE9tSuPOvA+fHkQ9uUQKsaoMNARTlSHpqmBmcpWw8gvgsV/rDCu6Wr3v6Qww5umqZPV+pUwqDWN4rP3zm3a9Ga8n/U8/8AA3SHvwevI4rW2VWD2YGG5YOfTSVvmtSVl01LsmqNRVwZwkMz1xzVJgyxPa11cV3PolrIzbrB9DPcuf38d+qTRAlEO3t3WKb5csh44Wa9E+Dy4TYpYtkne0pPG/GiIhZqhVYR6wz6G7h3vjn4C/rtSk5/kCT3RZ3YEJK9Nm7p5hy3WoVQqMq/bbq4CXH6sv+XMfQ5cqIcbdlcdvF68UZ2nyM5o5cMukQVcAwqRE7v08pjQDjzl1uB8YCv1XBbo2LGMy+0zgyd8BL6yLNpKBLk/OFMWxSlgZU0T+PyNS9P8ZAaKrVsvpjwMi8vvDEFu6gaPeOhjb+XNDpUQOaQBEMSq0UJ6aTePOQr3uB4a0hEicFtX0oYtDtybdon191vehZp97B6IaXJ4+s2JU/PalR4D/uVrfdx0K4JTfn/Lg9Q7j98cxbGTn7C4RcBnhRqI3j2uaM/BCyqQbCTIqFyK168CokZfV5Kekgl1YSP54+cJqxGsb61f8Rk6Sm+QouUrOkrvDvYdhVwA1o7Ew1gJlLO67GTyednFYvs5Co4kRaYoY3px3iS5yVY2zfh9E2V6//haUJqmG+n8lg64GIfIBnt4jhyOpf2Of4CStUoddAQhzobO7RD4McbnTyH1honIlvTt1Qnxc+lCNUKFOAZV/8HatdX8sAeQkuUmOxjk7HBIZAKFcoXbptK0Sv+vJY10mpbrFD7vE1CNYQ58yZur61exfxfm05t448/OUutxq00qDHCQXyUlykxxN4voYJDYAYv4a/fMOsNLTnfmq+NWXD0pX5AGbH0vYg2scUZQ/b4i0R+N4L+UAOUgukpNxjiZFSQZQbEDm4MG8rwa0zOr16gQ3u9wIM5mdSeUqzl+lU4Fqlh1A1f+vt+oP0errkovkJP9eapO8kgzANCBLQTXJy0d7gSp99eUFqzbw4Iv6H4KVFqoNRfnza8C7r9Wl/JktUrn5zZOTHP9Sm+SVZABLOjTZe0MUIFGo4omv7FD5KwJ4+RH9UdXoWpiwLMOfqqZoSW+7+lHsUSdRUJxkj7CIo0lR0pCoXErdE2mK46CFs141vvhKgM9ON4jiMkohVFLLKFYBklVJk0dxjf4oNr/eWJ+J7+SeqnHkoIWcVAYQcTQpSjKAOVGTvFBgv7Q+So9aMTcgogQbVlfYEuXXjtQNMokxaobmrm4sjCAK11Ll+sZz2v8f6f1VMZi/HpKL5CTv03A0KUoygKlbowlf4hjuvKVosBPhflAuYAhsfnTkbpCRSb/2N10Ml+VaOHOPVqpgjIilD3e+GVW0GwvDqjKQg+QiOclbK3I0IRJ1iDG4blpxCOdGmUSN6gEpKDcorTfCJK4pm5gURqL88H8CD7A6XAjscwhw2hd1X4HRZI6pVQXAlg1aqMcSLLI+T21MyuNcjnuMo4lQwgogBWuG3vh5mZXAsQUKTBt3C6ARGQAjLKyzr76UUCVlyP23vwD3r9JyavYAeOslnbDCKtFGdDeSmdtUunj9b9F16nD2J8hBcpGcJDfJUeWbJERiA7hda4GYGnZEysV+BVYNVecPjQ0SjTPsy5EblIRoSp3pApsf1ymUJD/BStTMGeZq8vsf6ErRvL7qsVEKgaPqz5Q/v/mC3qyX9Pu1BYdcJCfJTd664WoSJCbw1NmRuxPgNJaZgGxMGUR/cMZ305rMSQpbqZ9xdFlyJqfTEJTPHxHcXINq03uu103xDKGTri7mWjyo41kFzyxGsorUDKQufUJu8p6LXE2AxAawBsUN7yksNUeFXILr1z1INu4D3n4J2K6OYgafbU20hzqi3/+rjs0PVJvHEJg9Adb/FiqLi7X8zanucDCLBZtfM8+5GjLSygqhkt8JVWMvxtVhkYjEppLWjZ+XkwsBnvccTKnLwrkjBGd0EvTjFwBHfnLgzashNd2bO74LsDShKksyzMaUKwRdGRbPZTvURJvj6IToN98CXn0KSGfr2gVSglxVADfE9pSLgy+4WbyTtE9wohUgygVAIcBHsx6mBAHDrsmMpxGgNkMUxz2un3agUosmJ3f1T3UCfRLyEzSQ7ETdyDrJ5rgof35Ly5/rUf/TH+QiOUlukqP8vuHscEhkAManEsCxKv6/2x2yiCI/RhxH4sV9ekNirhJsSPH02tIbUqjmGdlkm2Oz0rzxrF456k3+PBjIyUihrBJTk+4DEhkAW89HH3xUvBCUxW64rnaD2M1dGUU0YibcueGPo+vGknRzbHxank2Ys4BGQGzSOYrPG+PskEhkAEWFncR0Hv40sARoSPAlqByBSBxnyM9kdHaDYf3/0YQjk2yOVdg0hFoBGqH4rQE5qaQeEtP5taSq0EQGEPsQi0GgToWzuu0Qy46o+kIu8PaLwJ+v1WQck7yBKEGfPQZY3+fX39QRKH4WN9g8Y6D8mRWgG8H/749SjkuIRAawMRLBCYDtoUv9jMZAlCW2622o012SncT8n+/rgzJukkcz+/dH/80xK17TyLjXeO7e+pQ/JwCPgFULc8PZ4ZBICzTbiOCAu1wHf8+4qI0BvR90Pai5WfefWibNNqTcF6gqDAklEqXAbI5pYH/8IXD4aXqD/cTvdPmWeq78PMDUL11drOEufi/G2SFRwjkAsPRc7OW6eMZ1sIfSAtVRxegxRVQSnQVo1cxfBvLHoTaAAPK79GcpaUWiN1sfkBJhii5giHeDALPabsXb+ihk4HKIcSRygXT3GDhtt4q3QonLsik4jh70+tQXjhZCk5DlB8tNfkK5VlJvsrkCNBT5gYBcJCfJTXKUXE1C/sR7AIKlJlgmcXGnuPW9XlziuQgzHlxW4rX7goHdoUrvllRWWeNMSZLcIwfJRXKS3BysDPpgSLQCGBgjaOsUS3sKmB9KrGcZas45djWwqBQirglyjxwkF8nJUslf0goQNwLWXfzCKnHvtm7M7c7ju56DXHMKrrqxRqsbalE5SBVtDsg1co7cIwfJxaS1QPtjxFuluLUtXSg/knLx3bSHT/ohwI4yEHCtXshiLKDOXqXu+OI5il//VQjwjbZVQp27j2TmNxixAWjsbqLBv13/OfkpIfCdrIc53XkVhgttpMhiNGCEx3HgNKeBXh8bpMQ3L7pF/IrXHK75RRKM0gA0TCMNNiJoP0s2H7gnLgfwNc9BU28BvhDJzhssLOLgJjebgueH6AFw9Uvb8KOOO0R3nG+jHbExMQCD+FK0/Bx5hJfB8oyH49laSegmexYWiUBfn62Ocj4e9HO4+OLbxHr+4mjcnYEwpgagIcXqeXBPXSv8L/2dzBw9DT9Luzi/u2CNwCIZzEY3H+CmR7fikn//vcitnie9U4fo9TVSlMEANGippknBslZ5Q0sGF+zKWyOwGBokf0sa7q4cblzcKS40zVlKKXleCspmAAR9NVbq2gC4+2ewLuXhw3lf5RZbd8hiIDDS4xR8PLk5h2PnAAFlzUM1uRstSjoIKxXmxju6RD4I8WV1SG9ldBaDQXODCe5fJmf4Y+UkP1FWAyBinWVW5wp4oJE7y1gMDtPphRxRTe5K7PQyUpTdAAjdWUZSO3pbI3eWsRgcptMLOUKumG5E5UZFDGDNfPr9QsoQ9+YKSiNm9wAWfUBOKG6EuJdc0ZwpP8q6CTYwNVpWtMpJ3cALKRd72rpCFrv5oev6FAJsawZmnNcp3kta12e0qMgKoLXZUvDBHIFN1HModYeFBSGVAVDEv4kcIVeS6vlHi4oYANE+T7s9QuJZ11HZZBVZ4iyqH+SC4oTEs3GuVAIVM4D58/XjhAKb+heOsmhsmFpT5AZHwnClEqiYAaxZU3ycp21xLYs4YhPi0/x6jCtlR8UMYI7pLiOxSTU0aNAewxbvB7lATpAb/G6RKxVAxQxgwe3a50+72Jz30dvIPYYt+kD3+vXRS27wO4YrlUDFDMDUqG/uwetCYIuNBFkoRBEgcoLc4Jcq2c+gYgbAPf6CBdKlNEJKPM1dv6QyyKKhQQ4oLkg8TW6QI7rGQmVQQQMALo3aLAngIddRJwEVe1CLKoVUBsCShg/xDg1HKoWKGoApWS0c3JH31UpX0c+3qD6QA4oLDu7g3SUtaz5WqIgUIg6Tz7nvc3iwKYVjenwEjtUGNSRCIGjy4PYU8PCrh+B4DkK55c/9UfEZmAkyfEgBfJU34/HMW1eXs2gg8J3z3fORyQVygtyo9BBU3ADMRmdxp7i7p4BLWNG3KQ0v6oXrm+Jaug+HRT0gquujilqR+HyxfOd89+QAuWACJJV+3opbnIHJ7l96rvx4Oo12GeI0Fjjl4PgBwAJbkRWw2hzVUaoLiGDWkK1KXZ1g5TahNrSs26nKM7MaCIvXMuwd5YKgt4BQOLgzn0dH263inrGu9FAKxs0AiPiD3/Q5eYSUOC0UmCslZgP4oACmZDzd9EGlDMndxqGb1usBLuWBLcYWfC1RdXZVtY0kZ0lAMov9CXK+enXbAbwiBDY6EvcLgTvPv6U8ZU5KxbgaAMFN8ZIlnOH7xn47z5V7d6ewrwPMdCQODiUOgcChocQsIbB/c0obRE9Bh1NtBbrKghXbOMM3pSBI+G4ms0hsdgSegcSzjsBzocDzIbCpuYBXW28Vb8XvUEoplizR+8HK3nlfjLsBGKjo0Bo41IEMVQLj9gWyaUcGs+DgREh8xnFwOl9Ar29LrlQKnPWzHlxOQGGIv0Dglwhx38Qcnjm7S7CK24Dgir+B3YbmIxxv4htUjQH0Byf1Je0QjAxM3QqhxKQDDNz158l5wsEPMi6Ot3WHyg9TtycX4EEZ4l8uWiHWxj/VTGRUv785DZJlTZZ0cF9QudPdUlC1BjAYjGFwtTAGwSKp+x+An2VTuKgnr0KqiXqfWZQMn9Gb3gKu3/wyLulYK3xDeL6Laib6YKg5A+iPeAW65efJlc0ptLIWqSPs5ngsEUpdq7O7gM6LV4hF5a7YVinUvAEQpgLd9ilwnB48lHFxpN0TjB2Mz58L8HjYhOOmbEdY7optlULFD8LKAbOhalsmCoUCLghDFBh7tr3LxgSSY8kx5dhyjHnVatnEjhZ1YQCEqkA3T3qX3iYe7fXxg+Y03NC2axo1OIYcS44px3akrYiqFXXhAhkYv3T7FGTcXXjS83BQwVcVJ+vG0CsK9t/1IHwfLwYt+PCU7ciZit8VvY8yoq6IYUJtbctEdwhckXIhbNLNyMGx4xhyLDmmvFK1hjNHirpaAQyMxGJZq/xTUxpn9NjmHCWDG9+mFNyePP68uFOcOZ56nXKirlaA/pASl/uh7iRuN8QlQW18OXYcw5J+s8ZQlwZQbOi9SjyR93EtO45IibGS2lLoqP5Uy7uO3c+Y3BPHimPGseMY1uvsr126OoXZEG8FmrJZrPcczMgHI9ALadGXFmxJOMKBw9mRFkC59nipUuMqTN4PZbFKPh72vd9SAwC8btqF64d4obcXR0wDeupt4xtHXa4A8c3aF7vEzjDE50nfiLhDqw+jbuQkNq+T8lSPWq8lDY/te2SIQhBieyDBQr/g9+grS6k08GVXNvIz+FlMJeRns6JCEGIH74n3xnvkvfJ7vPfoZRcTjYaa71RP3shd5Jhx7OJjWY+o2xXAQDdTFv7SVnnphAx+Sn26H6hO9sVnj/TsqkZ9yoFIuapSMaXWxHNSVyy4xwnxhJTYEjbhHSeE6+exv+tgrgN82nVxOi8YnUCTeGM+tsymyqS0zinwsVY6+IUI8EB3Hq9mJiHv9GCyENgvEDhaCMwVwHEADmlK6dWB1dcKoUpYUe4g8ymKA8X6PC485l/szOGytk5xnRm7eiS+wZi/pGpE0QgWyXMyLq5Ne9iHyRrGYVYJHJq8dCFehoN1AP7sAvc29+Cps6N+VUNh+SJ5puugI+vhhF155SKFY5WjEF1LtGQgevN4GMDXL1wh/jDcWN++QKa7m3B4AJwE4AyEOFY4OCAbSQUpZ9YzvE46yvt4IxfgK20rxW2NQH7z7A0B5px2dYngukVyWpOLhaHEyZDYg648gBeEwGPCwbpCGhtMzNvA6NiZq2Dkvfwe5dpxVSpLfV2/CFc6Dq5yHHi5AnwhRqdMpQgt4ykXi5P4twtZXE05Qh8V5hLdXs7Ix6m5HyivYuli2ZzKY44McayUOArADFWaRuBdR+DungCrLl0ptpqxagRiNMQKECdykn6zfRM3lKcwbHSljyp1oTzJ87Ask8LsnTm1l+AiU/JY0+VpycAr+HgxB1zYdotYzWdJHpWRoj0y0uESjUodo3pByS+l1qHyCebBNbO5eh7VxE9XJR5txGN1u/RO7RD+NQvkHtOy+Ek2jUW7cmqDnDhtM+7y5Ar4TU+IxZyZ9bXpvw9vkAPBRMZUVhYR9eFSvZy3QixZyyjZyK5dq2g4A6gE4jP08kXyqykH3xcOUklcIs76aQ8eo1GBxNcvWiGuKW3WtygFdRsGHU+oAsCQgoZw8Urx41yIk8MQGydmVf0jrgYMS6pSSPwTHWTx1FVOyCryP5vzcQbJL9ul0w7pJHHdLEqHXQHKDBNN+f4n5cSpk3GVAC5jrJ7h2CCKyjPkmk3pMKWUuGFbD668oktsa5RIzHjCGkAFEHeJli6SH0s5uAwSp4cS0/nxjoNtAqq6wrUX3Czuty5P5WANoELon0PLnsk54AOZDBAW8NbnV4i3eSt0eVDFVRQsLEYFxu+5IvS/CL9mKmdbVA52BRgnFMu78EDNzvgWFhYWFhYVxv8HmL2SvruGj+EAAAAASUVORK5CYII=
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
names = ['TgyUi', 'TgyBasePage', 'TelegyouGhostPage', 'TelegyouDeletedPage', 'TelegyouBadgePage', 'TelegyouLookPage', 'TelegyouPreviewFragment', 'TelegyouArchiveFragment', 'TelegyouSettingsFragment']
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
