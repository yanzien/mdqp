-- v4.36.0：单人每日阅读上限计数
-- 仅在「站点管控 → 单人每日阅读上限」开启后写入。
-- reader_id：登录用户为 u-<user_id>，游客为 guestFingerprint 生成的指纹。
-- day：UTC 日期（与项目其余时间口径一致），北京时间每天 08:00 归零。
CREATE TABLE IF NOT EXISTS user_daily_reads (
  reader_id TEXT NOT NULL,
  day       TEXT NOT NULL,
  cnt       INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (reader_id, day)
);
