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

        TelegyouKit.add(list, TelegyouKit.button(c, b == null ? "Выбрать фото" : "Выбрать другое фото", false, new TelegyouUi.OnClick() {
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
        }), 16);
        final boolean published = TelegyouBannerNet.published(currentAccount);
        if (b != null) {
            TelegyouKit.add(list, TelegyouKit.button(c, busy ? "Подожди…" : published ? "Обновить для других" : "Показать другим", false, new TelegyouUi.OnClick() {
                @Override
                public void run() {
                    TelegyouKit.confirm(TelegyouBannerFragment.this, "Показать баннер другим?",
                            "Фото загрузится на сервер Telegyou. Его увидят все пользователи Telegyou, которые откроют твой профиль. Бот сервера получит твоё имя, юзернейм и ID.",
                            "Опубликовать", new Runnable() {
                        @Override
                        public void run() {
                            sync(true, false);
                        }
                    });
                }
            }), 10);
        }
        if (published) {
            TelegyouKit.add(list, TelegyouKit.button(c, "Скрыть от других", true, new TelegyouUi.OnClick() {
                @Override
                public void run() {
                    sync(false, false);
                }
            }), 10);
        }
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
        TelegyouKit.add(list, TelegyouUi.note(c, published
                ? "Твой баннер опубликован: его видят пользователи Telegyou. В обычном Telegram его не видно."
                : "Пока баннер виден только тебе. Нажми «Показать другим», чтобы его увидели пользователи Telegyou. В обычном Telegram его не видно."), 14);
        LinearLayout others = TelegyouUi.card(c);
        others.addView(new TelegyouUi.SwitchRow(c, TelegyouLang.t("Баннеры других людей"),
                TelegyouLang.t("При открытии профиля мод спрашивает у сервера его баннер"),
                TelegyouBannerNet.showOthers(), new TelegyouUi.OnBool() {
            @Override
            public void on(boolean v) {
                TelegyouBannerNet.setShowOthers(v);
            }
        }));
        TelegyouKit.add(list, others, 14);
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
                Toast.makeText(getParentActivity(), TelegyouLang.t(error != null ? error : publish ? "Готово, баннер опубликован" : "Баннер убран с сервера"), Toast.LENGTH_LONG).show();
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
                }
                rebuild();
            });
        });
    }
}
