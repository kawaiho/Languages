CREATE OR REPLACE PACKAGE C_H1304Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 在庫退避処理
  概要   : 前月の月末在庫を算出し、[月末在庫]に退避する。
  名前   : C_H1304Q
  履歴   :
    2010-05-25  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 在庫退避処理
  PROCEDURE pr_save_iv(
    p_ccn         IN  VARCHAR2,
    p_this_month  IN  VARCHAR2);

END C_H1304Q;
/

CREATE OR REPLACE PACKAGE BODY C_H1304Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H1304Q'; -- プログラムID
  c_source_adj          CONSTANT NUMBER := 1;     -- 在庫調整
  c_source_issi         CONSTANT NUMBER := 5;     -- 独立需要出庫
  c_source_issp         CONSTANT NUMBER := 6;     -- 従属需要出庫
  c_source_prec         CONSTANT NUMBER := 9;     -- 購買受入
  c_source_xfer         CONSTANT NUMBER := 12;    -- LOC間移動
  c_source_xferml       CONSTANT NUMBER := 13;    -- マスタLOC間移動
  c_source_qual_xtol    CONSTANT NUMBER := 15;    -- LOC間移動先
  c_source_qual_xfrl    CONSTANT NUMBER := 19;    -- LOC間移動元
  c_source_qual_xto     CONSTANT NUMBER := 21;    -- マスタLOC間移動先
  c_source_qual_xfr     CONSTANT NUMBER := 22;    -- マスタLOC間移動元

  -- グローバル変数
  g_ccn                 VARCHAR2(6);              -- 会社コード
  g_this_month          VARCHAR2(6);              -- 当月('YYYYMM')
  g_last_month          VARCHAR2(6);              -- 前月('YYYYMM')
  g_h201d_add_count     NUMBER;                   -- [月末在庫]追加件数
  g_h201d_del_count     NUMBER;                   -- [月末在庫]削除件数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

  -- 入力パラメタ他を環境変数化
  PROCEDURE pr_set_env_var(
    p_ccn         IN  VARCHAR2,
    p_this_month  IN  VARCHAR2);

  -- 月末在庫削除
  PROCEDURE pr_del_h201d;

  -- 月末在庫を退避
  PROCEDURE pr_add_h201d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 在庫退避処理
  概要   : 前月の月末在庫を算出し、[月末在庫]に退避する。
  名前   : pr_save_iv
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_this_month : IN  当月
*******************************************************************************/
PROCEDURE pr_save_iv(
  p_ccn         IN  VARCHAR2,
  p_this_month  IN  VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_save_iv';

  -- 処理件数を初期設定
  g_h201d_add_count := 0;
  g_h201d_del_count := 0;

  -- 入力パラメタ他を環境変数化
  pr_set_env_var(
    p_ccn        => p_ccn,
    p_this_month => p_this_month);

  -- 月末在庫を削除
  pr_del_h201d;

  -- 月末在庫を退避
  pr_add_h201d;

  COMMIT;

---- 各処理件数をデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[月末在庫]追加件数 = ' || TO_CHAR(g_h201d_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[月末在庫]削除件数 = ' || TO_CHAR(g_h201d_del_count));

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

END pr_save_iv;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 環境変数設定
  概要   : 入力パラメタ他を環境変数として設定する。
  名前   : pr_set_env_var
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
    p_this_month : IN  当月
*******************************************************************************/
PROCEDURE pr_set_env_var(
  p_ccn         IN  VARCHAR2,
  p_this_month  IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_env_var';

  -- 入力パラメタを環境変数として設定
  g_ccn        := p_ccn;
  g_this_month := p_this_month;

  -- 前月を環境変数として設定
  g_last_month :=
    TO_CHAR(ADD_MONTHS(TO_DATE(g_this_month, 'YYYYMM'), -1), 'YYYYMM');

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_env_var;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 月末在庫削除
  概要   : 前月の[月末在庫]を削除する。
  名前   : pr_del_h201d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_del_h201d IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_del_h201d';

  -- 前月の[月末在庫]を削除
  DELETE
    FROM c_h201d h
   WHERE h.ccn      = g_ccn
     AND h.iv_month = g_last_month;

  -- [月末在庫]削除件数を更新
  g_h201d_del_count := g_h201d_del_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_del_h201d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 月末在庫退避
  概要   : 現在の[在庫詳細]と当月初日から現在までの[入出庫履歴]から、前月末の
           在庫数を算出し、[月末在庫]に退避する。
  名前   : pr_add_h201d
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_add_h201d IS

  v_posting_date            DATE;                 -- 処理日
  v_posting_time            VARCHAR2(6);          -- 処理時刻('HH24MISS')
  v_last_day_of_last_month  DATE;                 -- 前月末日
  v_first_day_of_this_month DATE;                 -- 当月初日
  v_last_day_of_this_month  DATE;                 -- 当月末日
  v_save_active_proc        VARCHAR2(30);         -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_h201d';

  -- 処理日、処理時刻、前月末日、当月初日、当月末日を取得
  v_posting_date := C_X9101Q.fn_get_peve_date(g_ccn);
  v_posting_time := TO_CHAR(SYSDATE, 'HH24MISS');
  v_last_day_of_last_month  := LAST_DAY(TO_DATE(g_last_month, 'YYYYMM'));
  v_first_day_of_this_month := TO_DATE(g_this_month, 'YYYYMM');
  v_last_day_of_this_month  := LAST_DAY(v_first_day_of_this_month);

  -- 前月の月末在庫を算出し、[月末在庫]に退避
  INSERT
    INTO c_h201d (
         ccn,
         iv_month,
         mas_loc,
         location,
         bin,
         item,
         revision,
         budget_group,
         end_oh_qty,
         period_roll_date,
         period_roll_time,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  SELECT t.ccn,
         g_last_month,
         t.mas_loc,
         t.location,
         t.bin,
         t.item,
         t.revision,
         x.budget_group,
         t.end_oh_qty,
         v_posting_date,
         v_posting_time,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         NVL(GLOVIA.term, ' '),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         c_program_name,
         NVL(GLOVIA.term, ' ')
    FROM (
           SELECT s.ccn,
                  s.mas_loc,
                  s.location,
                  s.bin,
                  s.item,
                  s.revision,
                  SUM(s.oh_qty) AS end_oh_qty
             FROM (
                    SELECT i.ccn,
                           i.item,
                           i.revision,
                           i.mas_loc,
                           i.location,
                           i.bin,
                           i.oh_qty
                      FROM item_det i
                     WHERE i.ccn = g_ccn
                     UNION ALL
                    SELECT h.ccn,
                           h.item,
                           h.revision,
                           h.mas_loc,
                           h.location,
                           h.bin,
                           h.qty *
                             CASE h.source
                               WHEN c_source_adj THEN     -- 在庫調整
                                 -1
                               WHEN c_source_issi THEN    -- 独立需要出庫
                                 1
                               WHEN c_source_issp THEN    -- 従属需要出庫
                                 1
                               WHEN c_source_prec THEN    -- 購買受入
                                 -1
                               WHEN c_source_xfer THEN    -- LOC間移動
                                 CASE h.source_qual
                                   WHEN c_source_qual_xtol THEN -- 移動先
                                     -1
                                   WHEN c_source_qual_xfrl THEN -- 移動元
                                     1
                                 END
                               WHEN c_source_xferml THEN  -- マスタLOC間移動
                                 CASE h.source_qual
                                   WHEN c_source_qual_xto THEN  -- 移動先
                                     -1
                                   WHEN c_source_qual_xfr THEN  -- 移動元
                                     1
                                 END
                               END AS oh_qty
                      FROM itrn_his h
                     WHERE h.ccn = g_ccn
                       AND h.source IN (
                             c_source_adj,        -- 在庫調整
                             c_source_issi,       -- 独立需要出庫
                             c_source_issp,       -- 従属需要出庫
                             c_source_prec,       -- 購買受入
                             c_source_xfer,       -- LOC間移動
                             c_source_xferml)     -- マスタLOC間移動
                       AND h.posting_date
                             BETWEEN v_first_day_of_this_month
                               AND v_last_day_of_this_month
                  ) s
            GROUP BY s.ccn,
                     s.item,
                     s.revision,
                     s.mas_loc,
                     s.location,
                     s.bin
         ) t
   INNER JOIN c_x114d x
           ON x.ccn      = t.ccn
          AND x.mas_loc  = t.mas_loc
          AND x.location = t.location
          AND x.bin      = t.bin
          AND x.effbeg_date = (
                SELECT MAX(y.effbeg_date)
                  FROM c_x114d y
                 WHERE y.ccn      = x.ccn
                   AND y.mas_loc  = x.mas_loc
                   AND y.location = x.location
                   AND y.bin      = x.bin
                   AND y.effbeg_date <= v_last_day_of_last_month)
   WHERE t.end_oh_qty != 0;

  -- [月末在庫]追加件数を更新
  g_h201d_add_count := g_h201d_add_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_add_h201d;

END C_H1304Q;
/
