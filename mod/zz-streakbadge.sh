#!/bin/bash
set -e
python3 - <<'PY'
import re

p = "TMessagesProj/src/main/java/org/telegram/ui/Components/ChatAvatarContainer.java"
s = open(p, encoding="utf-8").read()

if "telegyouStreakBadge" in s:
    print("zz-streakbadge: уже подключено")
else:
    # 1) импорты
    need = []
    if "import android.widget.TextView;" not in s:
        need.append("import android.widget.TextView;")
    if "import android.graphics.drawable.GradientDrawable;" not in s:
        need.append("import android.graphics.drawable.GradientDrawable;")
    if need:
        anchor_imp = "import android.view.Gravity;"
        if anchor_imp not in s:
            print("WARNING zz-streakbadge: якорь импорта не найден")
        else:
            s = s.replace(anchor_imp, anchor_imp + "\n" + "\n".join(need), 1)

    # 2) поле
    anchor_field = "    public ChatAvatarContainer(Context context, BaseFragment baseFragment, boolean needTime, Theme.ResourcesProvider resourcesProvider) {"
    if s.count(anchor_field) != 1:
        print("WARNING zz-streakbadge: якорь конструктора найден раз:", s.count(anchor_field))
    else:
        s = s.replace(anchor_field,
                      "    private TextView telegyouStreakBadge;\n"
                      "    private int telegyouStreakState = -1;\n\n"
                      + anchor_field, 1)

    # 3) создание вьюхи бейджа (без LayoutParams - у контейнера свой ручной onLayout)
    anchor_view = "        titleTextView = new SimpleTextConnectedView(context, titleTextLargerCopyView);"
    if s.count(anchor_view) != 1:
        print("WARNING zz-streakbadge: якорь titleTextView найден раз:", s.count(anchor_view))
    else:
        badge_code = r'''        telegyouStreakBadge = new TextView(context);
        telegyouStreakBadge.setTextColor(0xFFFFFFFF);
        telegyouStreakBadge.setTextSize(10);
        telegyouStreakBadge.setTypeface(AndroidUtilities.bold());
        telegyouStreakBadge.setGravity(Gravity.CENTER);
        telegyouStreakBadge.setPadding(dp(5), dp(1), dp(5), dp(1));
        GradientDrawable telegyouBadgeBg = new GradientDrawable();
        telegyouBadgeBg.setColor(0xFF9B5CFF);
        telegyouBadgeBg.setCornerRadius(dp(9));
        telegyouBadgeBg.setStroke(dp(1), 0xFF1B1430);
        telegyouStreakBadge.setBackground(telegyouBadgeBg);
        telegyouStreakBadge.setVisibility(GONE);
        telegyouStreakBadge.setOnClickListener(v -> {
            try {
                if (parentFragment != null) {
                    long telegyouDialogId = parentFragment.getDialogId();
                    parentFragment.presentFragment(new org.telegram.ui.TelegyouStreakPage(telegyouDialogId, parentFragment.getCurrentAccount()));
                }
            } catch (Throwable t) {
                FileLog.e(t);
            }
        });
        addView(telegyouStreakBadge);

'''
        s = s.replace(anchor_view, badge_code + anchor_view, 1)

    # 4) ручной measure (у ChatAvatarContainer свой onMeasure, обычный addView без measure не отрисуется)
    anchor_measure = "        avatarImageView.measure(MeasureSpec.makeMeasureSpec(dp(avatarSizeInDp) - 2, MeasureSpec.EXACTLY), MeasureSpec.makeMeasureSpec(dp(avatarSizeInDp) - 2, MeasureSpec.EXACTLY));"
    if s.count(anchor_measure) != 1:
        print("WARNING zz-streakbadge: якорь onMeasure найден раз:", s.count(anchor_measure))
    else:
        s = s.replace(anchor_measure,
                      anchor_measure + "\n"
                      "        if (telegyouStreakBadge != null) {\n"
                      "            telegyouStreakBadge.measure(MeasureSpec.makeMeasureSpec(dp(60), MeasureSpec.AT_MOST), MeasureSpec.makeMeasureSpec(dp(14), MeasureSpec.EXACTLY));\n"
                      "        }", 1)

    # 5) ручной layout - бейдж в правом нижнем углу аватарки
    anchor_layout = "        avatarImageView.layout(1 + leftPadding, 1 + viewTop, 1 + leftPadding + avatarImageView.getMeasuredWidth(), 1 + viewTop + avatarImageView.getMeasuredHeight());"
    if s.count(anchor_layout) != 1:
        print("WARNING zz-streakbadge: якорь onLayout найден раз:", s.count(anchor_layout))
    else:
        s = s.replace(anchor_layout,
                      anchor_layout + "\n"
                      "        if (telegyouStreakBadge != null) {\n"
                      "            int telegyouBx = 1 + leftPadding + avatarImageView.getMeasuredWidth() - telegyouStreakBadge.getMeasuredWidth() + dp(6);\n"
                      "            int telegyouBy = 1 + viewTop + avatarImageView.getMeasuredHeight() - telegyouStreakBadge.getMeasuredHeight() + dp(4);\n"
                      "            telegyouStreakBadge.layout(telegyouBx, telegyouBy, telegyouBx + telegyouStreakBadge.getMeasuredWidth(), telegyouBy + telegyouStreakBadge.getMeasuredHeight());\n"
                      "        }", 1)

    # 6) обновление бейджа при каждом обновлении заголовка чата
    anchor_refresh = '''        } else {
            titleTextView.setRightDrawable(null);
            rightDrawableContentDescription = null;
        }
        checkActionBar(animated);
    }'''
    if s.count(anchor_refresh) != 1:
        print("WARNING zz-streakbadge: якорь конца setTitle найден раз:", s.count(anchor_refresh))
    else:
        s = s.replace(anchor_refresh,
                      '''        } else {
            titleTextView.setRightDrawable(null);
            rightDrawableContentDescription = null;
        }
        telegyouRefreshStreak();
        checkActionBar(animated);
    }

    private void telegyouRefreshStreak() {
        try {
            if (telegyouStreakBadge == null || parentFragment == null) {
                return;
            }
            long dialogId = parentFragment.getDialogId();
            if (dialogId == 0) {
                telegyouStreakBadge.setVisibility(GONE);
                return;
            }
            int account = parentFragment.getCurrentAccount();
            org.telegram.messenger.TgyStreaks.Data cached = org.telegram.messenger.TgyStreaks.cached(dialogId);
            if (cached != null) {
                telegyouApplyStreak(cached);
            }
            org.telegram.messenger.TgyStreaks.load(account, dialogId, data -> {
                if (parentFragment != null && parentFragment.getDialogId() == data.dialogId) {
                    telegyouApplyStreak(data);
                }
            });
        } catch (Throwable t) {
            FileLog.e(t);
        }
    }

    private void telegyouApplyStreak(org.telegram.messenger.TgyStreaks.Data data) {
        if (telegyouStreakBadge == null) {
            return;
        }
        boolean telegyouShow = data.state != org.telegram.messenger.TgyStreaks.STATE_NONE && (data.streak > 0 || data.state == org.telegram.messenger.TgyStreaks.STATE_BROKEN);
        if (!telegyouShow) {
            telegyouStreakBadge.setVisibility(GONE);
            telegyouStreakState = org.telegram.messenger.TgyStreaks.STATE_NONE;
            return;
        }
        telegyouStreakBadge.setVisibility(VISIBLE);
        telegyouStreakState = data.state;
        if (data.state == org.telegram.messenger.TgyStreaks.STATE_BROKEN) {
            telegyouStreakBadge.setText("💥 0");
            telegyouStreakBadge.setRotation(0f);
            telegyouStreakBadge.setAlpha(0.85f);
        } else if (data.state == org.telegram.messenger.TgyStreaks.STATE_WARN) {
            telegyouStreakBadge.setText("✈️ " + data.streak);
            telegyouStreakBadge.setRotation(-28f);
            telegyouStreakBadge.setAlpha(1f);
        } else {
            telegyouStreakBadge.setText("✈️ " + data.streak);
            telegyouStreakBadge.setRotation(0f);
            telegyouStreakBadge.setAlpha(1f);
        }
        requestLayout();
    }''', 1)

    open(p, "w", encoding="utf-8").write(s)
    print("zz-streakbadge: ChatAvatarContainer подключён")
PY
