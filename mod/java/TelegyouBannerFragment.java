package org.telegram.ui;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.view.Gravity;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import org.telegram.messenger.AndroidUtilities;
import org.telegram.messenger.FileLog;
import org.telegram.messenger.ImageLoader;
import org.telegram.messenger.TelegyouBannerNet;
import org.telegram.messenger.TelegyouLang;
import org.telegram.messenger.TelegyouProfileBanner;
import org.telegram.messenger.Utilities;

/** Telegyou: баннер профиля. */
public class TelegyouBannerFragment extends TelegyouPage {

    private static final int PICK = 7741;
    private boolean busy;

    @Override
    protected String pageTitle() {
        return "Баннер профиля";
    }

    @Override
    protected void build(final Context c, LinearLayout list) {
        FrameLayout stage = new FrameLayout(c);
        stage.setBackground(TelegyouUi.accentGrad(26));
        stage.setClipToOutline(true);
        Bitmap b = TelegyouProfileBanner.get();
        if (b != null) {
            ImageView iv = new ImageView(c);
            iv.setScaleType(ImageView.ScaleType.CENTER_CROP);
            iv.setImageBitmap(b);
            iv.setColorFilter(0x56000000, android.graphics.PorterDuff.Mode.SRC_ATOP);
            stage.addView(iv, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        }
        TextView label = TelegyouUi.text(c, b == null ? "Здесь будет твой баннер" : "Так баннер выглядит в профиле", 16, Color.WHITE, true);
        label.setGravity(Gravity.CENTER);
        label.setShadowLayer(TelegyouUi.dp(4), 0, TelegyouUi.dp(1), 0x99000000);
        stage.addView(label, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER));
        LinearLayout.LayoutParams sp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, TelegyouUi.dp(210));
        sp.leftMargin = TelegyouUi.dp(16);
        sp.rightMargin = TelegyouUi.dp(16);
        list.addView(stage, sp);

        TelegyouKit.add(list, TelegyouKit.button(c, busy ? "Подожди…" : b == null ? "Выбрать фото" : "Выбрать другое фото", false, new TelegyouUi.OnClick() {
            @Override
            public void run() {
                TelegyouKit.confirm(TelegyouBannerFragment.this, "Баннер профиля",
                        "Фото загрузится на сервер Telegyou и будет видно всем, кто пользуется этим модом. Бот сервера получит твоё имя, юзернейм и ID.",
                        "Выбрать фото", new Runnable() {
                    @Override
                    public void run() {
                        try {
                            Intent i = new Intent(Intent.ACTION_GET_CONTENT);
                            i.setType("image/*");
                            i.addCategory(Intent.CATEGORY_OPENABLE);
                            startActivityForResult(i, PICK);
                        } catch (Throwable t) {
                            FileLog.e(t);
                        }
                    }
                });
            }
        }), 16);
        if (b != null) {
            TelegyouKit.add(list, TelegyouKit.button(c, "Убрать баннер", true, new TelegyouUi.OnClick() {
                @Override
                public void run() {
                    if (TelegyouBannerNet.published(currentAccount)) {
                        sync(false, true);
                    } else {
                        TelegyouProfileBanner.remove();
                        rebuild();
                    }
                }
            }), 10);
        }
        TelegyouKit.add(list, TelegyouUi.note(c, b == null
                ? "Твой баннер будет виден всем, кто пользуется Telegyou. В обычном Telegram его не видно."
                : TelegyouBannerNet.published(currentAccount)
                        ? "Твой баннер виден всем, кто пользуется Telegyou. В обычном Telegram его не видно."
                        : "Загружаю баннер на сервер Telegyou…"), 14);
    }

    private void sync(final boolean publish, final boolean removeLocal) {
        if (busy) {
            return;
        }
        busy = true;
        rebuild();
        Utilities.Callback<String> done = error -> {
            busy = false;
            if (error == null && removeLocal) {
                TelegyouProfileBanner.remove();
            }
            if (getParentActivity() != null) {
                Toast.makeText(getParentActivity(), TelegyouLang.t(error != null ? error : publish ? "Готово, баннер виден всем" : "Баннер убран с сервера"), Toast.LENGTH_LONG).show();
                rebuild();
            }
        };
        if (publish) {
            TelegyouBannerNet.publish(currentAccount, done);
        } else {
            TelegyouBannerNet.unpublish(currentAccount, done);
        }
    }

    @Override
    public void onActivityResultFragment(int requestCode, int resultCode, Intent data) {
        if (requestCode != PICK || resultCode != Activity.RESULT_OK || data == null || data.getData() == null) {
            return;
        }
        final android.net.Uri uri = data.getData();
        Utilities.globalQueue.postRunnable(() -> {
            boolean ok = false;
            try {
                ok = TelegyouProfileBanner.save(ImageLoader.loadBitmap(null, uri, 1440, 1440, true));
            } catch (Throwable t) {
                FileLog.e(t);
            }
            final boolean done = ok;
            AndroidUtilities.runOnUIThread(() -> {
                if (!done && getParentActivity() != null) {
                    Toast.makeText(getParentActivity(), TelegyouLang.t("Не получилось открыть это фото"), Toast.LENGTH_SHORT).show();
                    rebuild();
                    return;
                }
                if (done) {
                    // telegyou: баннер всегда публичный — публикуем сразу после выбора фото
                    sync(true, false);
                } else {
                    rebuild();
                }
            });
        });
    }
}
