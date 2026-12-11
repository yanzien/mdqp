-- v4.37.0：剪贴板级「单人每日阅读上限」
-- clipboards.daily_read_limit：该剪贴板允许同一读者每天读几次，0 = 不限。
-- clip_daily_reads：按 剪贴板 + 读者 + UTC 日 计数；北京时间每天 08:00 归零。
-- reader_id：登录用户为 u-<user_id>，游客为 guestFingerprint 生成的指纹。
ALTER TABLE clipboards ADD COLUMN daily_read_limit INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS clip_daily_reads (
  clip_id   TEXT NOT NULL,
  reader_id TEXT NOT NULL,
  day       TEXT NOT NULL,
  cnt       INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (clip_id, reader_id, day)
);
