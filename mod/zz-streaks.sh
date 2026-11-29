#!/bin/bash
set -e
python3 - <<'PY'
import re, os

BASE = "TMessagesProj/src/main/java/org/telegram/messenger/"

# 1) TgyStreaks.java: подсчёт стрика и статистики чата по локальной базе сообщений
p = BASE + "TgyStreaks.java"
if os.path.exists(p):
    print("zz-streaks: TgyStreaks.java уже есть")
else:
    java = r'''package org.telegram.messenger;

import org.telegram.SQLite.SQLiteCursor;
import org.telegram.SQLite.SQLiteDatabase;

import java.util.Calendar;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/** Telegyou: стрик переписки и статистика чата (без слежки, всё считается по локальной базе). */
public class TgyStreaks {

    public static final int STATE_NONE = 0;
    public static final int STATE_FLYING = 1;
    public static final int STATE_WARN = 2;
    public static final int STATE_BROKEN = 3;

    private static final int LOOKBACK_DAYS = 60;
    private static final int GRAPH_DAYS = 14;
    private static final long CACHE_MS = 60000L;

    public static class Data {
        public long dialogId;
        public int streak;
        public int bestStreak;
        public long totalMessages;
        public int[] daily = new int[GRAPH_DAYS];
        public int state = STATE_NONE;
    }

    public interface Callback {
        void onResult(Data data);
    }

    private static final Map<Long, Data> cache = new ConcurrentHashMap<>();
    private static final Map<Long, Long> cacheTime = new ConcurrentHashMap<>();

    public static Data cached(long dialogId) {
        return cache.get(dialogId);
    }

    public static void invalidate(long dialogId) {
        cacheTime.remove(dialogId);
    }

    public static void load(int account, long dialogId, Callback cb) {
        try {
            Long last = cacheTime.get(dialogId);
            if (last != null && System.currentTimeMillis() - last < CACHE_MS) {
                Data d = cache.get(dialogId);
                if (d != null) {
                    if (cb != null) {
                        AndroidUtilities.runOnUIThread(() -> cb.onResult(d));
                    }
                    return;
                }
            }
            MessagesStorage storage = MessagesStorage.getInstance(account);
            storage.getStorageQueue().postRunnable(() -> {
                Data data = new Data();
                data.dialogId = dialogId;
                try {
                    SQLiteDatabase database = storage.getDatabase();

                    SQLiteCursor cc = database.queryFinalized(String.format(Locale.US, "SELECT COUNT(mid) FROM messages_v2 WHERE uid = %d", dialogId));
                    if (cc.next()) {
                        data.totalMessages = cc.intValue(0);
                    }
                    cc.dispose();

                    Calendar cal = Calendar.getInstance();
                    cal.set(Calendar.HOUR_OF_DAY, 0);
                    cal.set(Calendar.MINUTE, 0);
                    cal.set(Calendar.SECOND, 0);
                    cal.set(Calendar.MILLISECOND, 0);
                    long todayStart = cal.getTimeInMillis() / 1000L;
                    long fromTs = todayStart - (long) LOOKBACK_DAYS * 86400L;

                    boolean[] active = new boolean[LOOKBACK_DAYS + 2];
                    int[] counts = new int[LOOKBACK_DAYS + 2];

                    SQLiteCursor c2 = database.queryFinalized(String.format(Locale.US,
                            "SELECT date FROM messages_v2 WHERE uid = %d AND date >= %d ORDER BY date ASC", dialogId, fromTs));
                    while (c2.next()) {
                        long ts = c2.intValue(0) & 0xFFFFFFFFL;
                        int daysAgo = (int) ((todayStart - ts) / 86400L);
                        if (daysAgo >= 0 && daysAgo <= LOOKBACK_DAYS + 1) {
                            active[daysAgo] = true;
                            counts[daysAgo]++;
                        }
                    }
                    c2.dispose();

                    int streak = 0;
                    if (active[0] || active[1]) {
                        int start = active[0] ? 0 : 1;
                        for (int i = start; i <= LOOKBACK_DAYS; i++) {
                            if (active[i]) {
                                streak++;
                            } else {
                                break;
                            }
                        }
                    }
                    data.streak = streak;

                    int best = 0, cur = 0;
                    for (int i = LOOKBACK_DAYS; i >= 0; i--) {
                        if (active[i]) {
                            cur++;
                            if (cur > best) {
                                best = cur;
                            }
                        } else {
                            cur = 0;
                        }
                    }
                    data.bestStreak = Math.max(best, streak);

                    for (int i = 0; i < GRAPH_DAYS; i++) {
                        data.daily[i] = counts[i];
                    }

                    if (active[0] && streak > 0) {
                        data.state = STATE_FLYING;
                    } else if (!active[0] && active[1] && streak == 0 && data.bestStreak > 0 || (!active[0] && active[1])) {
                        data.state = STATE_WARN;
                    } else if (!active[0] && !active[1] && active[2]) {
                        data.state = STATE_BROKEN;
                    } else if (streak > 0) {
                        data.state = STATE_FLYING;
                    } else {
                        data.state = STATE_NONE;
                    }
                } catch (Throwable t) {
                    FileLog.e(t);
                }
                cache.put(dialogId, data);
                cacheTime.put(dialogId, System.currentTimeMillis());
                if (cb != null) {
                    AndroidUtilities.runOnUIThread(() -> cb.onResult(data));
                }
            });
        } catch (Throwable t) {
            FileLog.e(t);
        }
    }
}
'''
    open(p, "w", encoding="utf-8").write(java)
    print("zz-streaks: TgyStreaks.java записан")
PY
