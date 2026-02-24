CREATE OR REPLACE PACKAGE C_H0802Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ棚卸一時差異レポート作成
  概要   : 指定された棚卸実施単位について、棚卸原票、在庫詳細をチェックし、
           棚卸一時差異レポート情報を作成する。
  名前   : C_H0802Q
  履歴   :
    2010-05-17  CR)ISHIGURO  新規作成  V1.001
    2010-07-23  CR)ISHIGURO  修正      V1.002
     － 無効原票については、[外付棚卸原票]処理結果コード等々をクリアしない。
    2010-08-27  CR)ISHIGURO  修正      V1.003  A-OT10-121
     － [C_H203D].buy_std_costには、[ITEM_CCN].user_num3の値を設定する。
*******************************************************************************/

  -- 棚卸一時差異レポート作成
  PROCEDURE pr_check_pi_tags(
    p_process_id    IN  VARCHAR2,
    p_user_id       IN  VARCHAR2,
    p_program_id    IN  VARCHAR2,
    p_ccn           IN  VARCHAR2,
    p_pi_group      IN  VARCHAR2,
    p_cost_toler    IN  NUMBER,
    p_pct_toler     IN  NUMBER,
    p_ret_code      OUT NUMBER,
    p_ret_dtl_code  OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了
  c_ret_code_warning    CONSTANT NUMBER := 3;         -- 警告終了

END C_H0802Q;
/

CREATE OR REPLACE PACKAGE BODY C_H0802Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H0802Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_glovia_null_number  CONSTANT NUMBER := 0;           -- Glovia.comの空数値
  c_yes                 CONSTANT VARCHAR2(1) := 'Y';    -- Yes
  c_pi_status_in_pi     CONSTANT VARCHAR2(1) := 'I';    -- 棚卸原票発行済
  c_pi_status_entering  CONSTANT VARCHAR2(1) := 'E';    -- 棚卸原票入力中
  c_pi_status_checked   CONSTANT VARCHAR2(1) := 'C';    -- 棚卸原票確認済
  c_pi_status_out_of_pi CONSTANT VARCHAR2(1) := 'X';    -- 棚卸原票更新済
--c_ret_code_ok         CONSTANT NUMBER := 0;           -- チェックOK
  c_ret_code_ng         CONSTANT NUMBER := 3;           -- チェックNG
  c_cost_method_std     CONSTANT VARCHAR2(3) := 'STD';  -- 原価法：標準原価
  c_cost_method_avg     CONSTANT VARCHAR2(3) := 'AVG';  -- 原価法：平均原価
  c_cost_method_act     CONSTANT VARCHAR2(3) := 'ACT';  -- 原価法：実際原価
  c_cost_method_con     CONSTANT VARCHAR2(3) := 'CON';  -- 原価法：構成原価
  c_pi_item_type_stk    CONSTANT VARCHAR2(3) := 'STK';  -- 在庫管理品
  c_loc_type_fsk        CONSTANT VARCHAR2(3) := 'FSK';  -- LOC種別：フロアストック
  c_loc_type_wc         CONSTANT VARCHAR2(3) := 'WC';   -- LOC種別：WC LOC
  c_msg_cd_program_error      CONSTANT VARCHAR2(5) := 'E0001';  -- プログラムエラー
  c_msg_cd_h101d_not_found    CONSTANT VARCHAR2(5) := 'E0161';  -- [棚卸実施単位マスタ]不在エラー
  c_msg_cd_out_of_pi_error    CONSTANT VARCHAR2(5) := 'W0383';  -- 棚卸原票更新済エラー
  c_res_cd_no_count           CONSTANT VARCHAR2(5) := 'W0384';  -- 棚卸数未入力
  c_res_cd_blank_tag          CONSTANT VARCHAR2(5) := 'W0385';  -- 白票未記入
  c_res_cd_toler_over         CONSTANT VARCHAR2(5) := 'W0386';  -- 循環棚卸公差超え
  c_res_cd_less_than_com_qty  CONSTANT VARCHAR2(5) := 'W0388';  -- 引当数未満
  c_res_cd_less_than_resv_qty CONSTANT VARCHAR2(5) := 'W0389';  -- 予約数未満
  c_res_cd_less_than_com_resv CONSTANT VARCHAR2(5) := 'W0390';  -- 引当数と予約数の合計未満
  c_res_cd_negative_qty       CONSTANT VARCHAR2(5) := 'W0391';  -- 在庫数負値
  c_res_cd_no_cost_itm        CONSTANT VARCHAR2(5) := 'E0088';  -- [品目原価]なし
  c_res_cd_invalid_lot        CONSTANT VARCHAR2(5) := 'W0392';  -- ロット番号が不正
  c_res_cd_duplicate_serial   CONSTANT VARCHAR2(5) := 'W0393';  -- シリアル番号が重複
  c_res_cd_no_bin             CONSTANT VARCHAR2(5) := 'W0203';  -- 棚なし
  c_res_cd_no_budget_group    CONSTANT VARCHAR2(5) := 'W0053';  -- 予算単位なし
  c_res_cd_skip_me            CONSTANT VARCHAR2(5) := '*****';  -- 対象外マーク

  -- ユーザ定義例外
  ex_h101d_not_found    EXCEPTION;                -- [棚卸実施単位マスタ]不在例外
  ex_out_of_pi          EXCEPTION;                -- 棚卸外例外

  -- グローバル変数
  g_process_id          VARCHAR2(8);              -- プロセスID
  g_ccn                 VARCHAR2(6);              -- 会社コード
  g_pi_group            c_h101d.pi_group%TYPE;    -- 棚卸実施単位
  g_posting_date        DATE;                     -- 処理日
  g_user_id             VARCHAR2(20);             -- ユーザID
  g_program_id          VARCHAR2(30);             -- プログラムID
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

  -- 環境変数設定
  PROCEDURE pr_set_env_var(
    p_process_id  IN  VARCHAR2,
    p_user_id     IN  VARCHAR2,
    p_program_id  IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_pi_group    IN  VARCHAR2);

  -- 棚卸原票更新済チェック
  PROCEDURE pr_check_out_of_pi;

  -- 棚卸チェック状態クリア
  PROCEDURE pr_clear_pi_checked;

  -- 棚卸原票チェック
  PROCEDURE pr_check_pi_tag(p_ret_code OUT NUMBER);

  -- 棚卸原票確認済設定
  PROCEDURE pr_set_pi_checked;

  -- 在庫詳細チェック
  PROCEDURE pr_check_item_det(
    p_cost_toler  IN  NUMBER,
    p_pct_toler   IN  NUMBER);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸一時差異レポート作成
  概要   : 指定された棚卸実施単位について、棚卸原票、在庫詳細をチェックし、
           棚卸一時差異レポート情報を作成する。
           ※棚卸原票にエラー（入力エラー）があった場合には、警告終了する。
             一時差異エラー（在庫エラー）があった場合でも、正常終了する。
  名前   : pr_check_pi_tags
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id   : IN  プロセスID
    p_user_id      : IN  ユーザID
    p_program_id   : IN  プログラムID
    p_ccn          : IN  会社コード
    p_pi_group     : IN  棚卸実施単位
    p_cost_toler   : IN  原価公差
    p_pct_toler    : IN  比率公差
    p_ret_code     : OUT 処理結果コード
    p_ret_dtl_code : OUT 処理結果詳細コード
*******************************************************************************/
PROCEDURE pr_check_pi_tags(
  p_process_id    IN  VARCHAR2,
  p_user_id       IN  VARCHAR2,
  p_program_id    IN  VARCHAR2,
  p_ccn           IN  VARCHAR2,
  p_pi_group      IN  VARCHAR2,
  p_cost_toler    IN  NUMBER,
  p_pct_toler     IN  NUMBER,
  p_ret_code      OUT NUMBER,
  p_ret_dtl_code  OUT VARCHAR2)
IS

  v_ret_code            NUMBER;                     -- 作業用処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_check_pi_tags';

  -- 入力パラメタを環境変数化
  pr_set_env_var(
    p_process_id => p_process_id,
    p_user_id    => p_user_id,
    p_program_id => p_program_id,
    p_ccn        => p_ccn,
    p_pi_group   => p_pi_group);

  -- 棚卸原票更新済チェック
  pr_check_out_of_pi;

  -- 棚卸チェック状態クリア
  pr_clear_pi_checked;

  -- 棚卸原票チェック
  pr_check_pi_tag(v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN
  -- 棚卸原票チェックOKの場合

    -- 棚卸原票確認済設定
    pr_set_pi_checked;

    -- 処理結果コード：正常終了を設定
    p_ret_code := c_ret_code_ok;

  ELSE
  -- 棚卸原票チェックNGの場合

    -- 処理結果コード：警告終了を設定
    p_ret_code := c_ret_code_warning;

  END IF;

  -- 在庫詳細チェック
  pr_check_item_det(p_cost_toler, p_pct_toler);

  COMMIT;

  -- 処理結果詳細コード：エラーなしを設定
  p_ret_dtl_code := c_glovia_null_string;

  RETURN;

EXCEPTION

  WHEN ex_h101d_not_found THEN
  -- [棚卸実施単位マスタ]不在例外の場合

--  -- [棚卸実施単位マスタ]不在例外をデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, '[棚卸実施単位マスタ]不在例外');

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：[棚卸実施単位マスタ]不在エラーを設定
    p_ret_dtl_code := c_msg_cd_h101d_not_found;

  WHEN ex_out_of_pi THEN
  -- 棚卸原票更新済例外の場合

--  -- 棚卸原票更新済例外をデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票更新済例外');

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：棚卸原票更新済エラーを設定
    p_ret_dtl_code := c_msg_cd_out_of_pi_error;

  WHEN OTHERS THEN

    ROLLBACK;

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：プログラムエラーを設定
    p_ret_dtl_code := c_msg_cd_program_error;

END pr_check_pi_tags;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 環境変数設定
  概要   : 入力パラメタを環境変数として設定する。
  名前   : pr_set_env_var
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  プロセスID
    p_user_id    : IN  ユーザID
    p_program_id : IN  プログラムID
    p_ccn        : IN  会社コード
    p_pi_group   : IN  棚卸実施単位
*******************************************************************************/
PROCEDURE pr_set_env_var(
  p_process_id  IN  VARCHAR2,
  p_user_id     IN  VARCHAR2,
  p_program_id  IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_pi_group    IN  VARCHAR2)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_env_var';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '環境変数設定を呼出し');

  -- 入力パラメタを環境変数として設定
  g_process_id := p_process_id;
  g_user_id    := p_user_id;
  g_program_id := p_program_id;
  g_ccn        := p_ccn;
  g_pi_group   := p_pi_group;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_env_var;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票更新済チェック
  概要   : 棚卸状態が「棚卸原票更新済」かチェックする。
  名前   : pr_check_out_of_pi
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_check_out_of_pi IS

  v_status              c_h101d.status%TYPE;      -- 作業用棚卸状態
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_check_out_of_pi';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票更新済チェックを呼出し');

  BEGIN

    -- [棚卸実施単位マスタ]棚卸状態を取得
    SELECT h.status
      INTO v_status
      FROM c_h101d h
     WHERE h.ccn      = g_ccn
       AND h.pi_group = g_pi_group;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN

      -- ★[棚卸実施単位マスタ]不在例外
      RAISE ex_h101d_not_found;

  END;

  IF v_status IN (c_pi_status_out_of_pi, c_glovia_null_string) THEN
  -- 棚卸原票更新済の場合

    -- ★棚卸原票更新済例外
    RAISE ex_out_of_pi;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_out_of_pi;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸チェック状態クリア
  概要   : [棚卸原票]棚卸原票承認フラグをクリアし、[外付棚卸原票]処理結果コード、
           確認（更新前）在庫数、確認（更新前）引当数、確認（更新前）予約数を
           クリアし、[棚卸管理]棚卸承認フラグをクリアし、
           [棚卸実施単位マスタ]棚卸状態に「棚卸原票入力中」を設定する。
  名前   : pr_clear_pi_checked
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_clear_pi_checked IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_clear_pi_checked';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸チェック状態クリアを呼出し');

  -- [棚卸原票]棚卸承認フラグをクリア
  UPDATE pi_tag t
     SET t.accounted = c_glovia_null_string
   WHERE t.ccn = g_ccn
     AND (t.mas_loc, t.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group)
     -- 2010-07-23 cr)ishiguro add-start v1.002
     AND t.pi_void_tag != c_yes;
     -- 2010-07-23 cr)ishiguro add-end

  -- [外付棚卸原票]処理結果コード、確認（更新前）在庫数他をクリア
  UPDATE c_h203d g
     SET g.check_date     = NULL,
         g.check_time     = c_glovia_null_string,
         g.check_oh_qty   = c_glovia_null_number,
         g.check_com_qty  = c_glovia_null_number,
         g.check_resv_qty = c_glovia_null_number,
         g.res_code       = c_glovia_null_string,
         g.lock_date      = TRUNC(SYSDATE),
         g.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         g.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g.update_program = g_program_id,
         g.update_id      = g_user_id
   WHERE g.ccn = g_ccn
     AND (g.mas_loc, g.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group)
     -- 2010-07-23 cr)ishiguro add-start v1.002
     AND EXISTS (
           SELECT *
             FROM pi_tag t
            WHERE t.ccn      = g.ccn
              AND t.mas_loc  = g.mas_loc
              AND t.pi_cycle = g.pi_cycle
              AND t.pi_tag   = g.pi_tag
              AND t.pi_void_tag != c_yes);
     -- 2010-07-23 cr)ishiguro add-end

  -- [棚卸管理]棚卸原票承認フラグをクリア
  UPDATE pi_cntrl c
     SET c.pi_tag_acct = c_glovia_null_string
   WHERE c.ccn = g_ccn
     AND (c.mas_loc, c.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [棚卸実施単位マスタ]棚卸状態に棚卸原票入力中を設定
  UPDATE c_h101d h
     SET h.status         = c_pi_status_entering,
         h.lock_date      = TRUNC(SYSDATE),
         h.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         h.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         h.update_program = g_program_id,
         h.update_id      = g_user_id
   WHERE h.ccn      = g_ccn
     AND h.pi_group = g_pi_group
     AND h.status   = c_pi_status_checked;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_clear_pi_checked;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票チェック
  概要   : [棚卸原票]エントリが無効か、棚卸数入力済かチェックする。棚卸数入力済
           の場合、[ABC分類]の棚卸公差および[商品分類]の棚卸公差をチェックする。
  名前   : pr_check_pi_tag
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ret_code : OUT 処理結果コード（0: チェックOK, 2: チェックNG）
*******************************************************************************/
PROCEDURE pr_check_pi_tag(p_ret_code OUT NUMBER) IS

  v_pi_tag_acct         pi_cntrl.pi_tag_acct%TYPE;  -- 作業用棚卸原票承認フラグ
  v_result_code         VARCHAR2(5);                -- 作業用チェック結果コード
  v_cost                item_ccn.std_cost%TYPE;     -- 作業用原価
  v_variance            pi_tag.pi_final_count%TYPE; -- 棚卸差異数
  v_cost_var            NUMBER;                     -- 棚卸原価差異
  v_pct_var             NUMBER;                     -- 棚卸比率差異
  v_accounted           pi_tag.accounted%TYPE;      -- 作業用棚卸承認フラグ
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_check_pi_tag';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票チェックを呼出し');

  -- 処理結果コードにチェックOKを初期設定
  p_ret_code := c_ret_code_ok;

  DECLARE

    -- [LOC棚卸実施単位紐付マスタ]検索カーソル
    CURSOR cu_h102d IS
      SELECT h.mas_loc,
             h.pi_cycle
        FROM c_h102d h
       WHERE h.ccn      = g_ccn
         AND h.pi_group = g_pi_group;

    -- [棚卸原票]検索カーソル
    CURSOR cu_pi_tag(x_mas_loc VARCHAR2, x_pi_cycle VARCHAR2) IS
      SELECT t.pi_tag,
             -- 2010-07-23 cr)ishiguro del-start v1.002
--           t.pi_void_tag,
             -- 2010-07-23 cr)ishiguro del-end
             t.pi_orig_cnt_rcrd,
             t.item,
             t.revision,
             t.pi_final_count,
             t.pi_adj_frz_qty,
             t.accepted,
             t.accounted,
             NVL(a.cycle_count_toler_pct, 0) AS abc_toler_pct,
             NVL(a.cycle_count_toler_amt, 0) AS abc_toler_amt,
             NVL(o.cycle_count_toler_pct, 0) AS commod_toler_pct,
             NVL(o.cycle_count_toler_amt, 0) AS commod_toler_amt,
             NVL(i.cost_method, ' ') AS cost_method,
             CASE i.cost_method
               WHEN c_cost_method_std THEN
                 NVL(c.item_cost21, -1)
               WHEN c_cost_method_avg THEN
                 NVL(m.avg_cost, 0)
               WHEN c_cost_method_act THEN
                 NVL(l.act_cost21, 0)
               WHEN c_cost_method_con THEN
                 NVL(l.act_cost21, 0)
               ELSE
                 0
             END AS cost,
             NVL(i.std_cost, 0) AS std_cost,
             -- 2010-08-27 cr)ishiguro add-start v1.003
             NVL(i.user_num3, 0) AS buy_std_cost,
             -- 2010-08-27 cr)ishiguro add-end
             NVL(j.configured, ' ') AS configured,
             NVL(k.bins, ' ') AS loc_bins,
             NVL(b.bin, ' ') AS bin,
             NVL(x.budget_group, ' ') AS budget_group
        FROM pi_tag t
       INNER JOIN c_h203d h
                       ON h.ccn      = t.ccn
                      AND h.mas_loc  = t.mas_loc
                      AND h.pi_cycle = t.pi_cycle
                      AND h.pi_tag   = t.pi_tag
        LEFT OUTER JOIN item_ccn i
                     ON i.ccn      = t.ccn
                    AND i.item     = t.item
                    AND i.revision = t.revision
        LEFT OUTER JOIN abc a
                     ON a.ccn = i.ccn
                    AND a.abc = i.abc
        LEFT OUTER JOIN item j
                     ON j.item     = t.item
                    AND j.revision = t.revision
        LEFT OUTER JOIN commod o
                     ON o.commodity = j.commodity
        LEFT OUTER JOIN cost_itm c
                     ON c.ccn      = t.ccn
                    AND c.bcr_type = 'STD'
                    AND c.item     = t.item
                    AND c.revision = t.revision
                    AND c.bcr_alt  = c_glovia_null_string
        LEFT OUTER JOIN item_ml m
                     ON m.ccn      = t.ccn
                    AND m.mas_loc  = t.mas_loc
                    AND m.item     = t.item
                    AND m.revision = t.revision
        LEFT OUTER JOIN lot_item l
                     ON l.lot_ser_ccn = t.lot_ser_ccn
                    AND l.lot         = t.lot
                    AND l.item        = t.item
                    AND l.revision    = t.revision
        LEFT OUTER JOIN loc k
                     ON k.ccn      = t.ccn
                    AND k.mas_loc  = t.mas_loc
                    AND k.location = t.location
        LEFT OUTER JOIN bin b
                     ON b.ccn      = t.ccn
                    AND b.mas_loc  = t.mas_loc
                    AND b.location = t.location
                    AND b.bin      = t.bin
        LEFT OUTER JOIN c_x113d x
                     ON x.ccn          = h.ccn
                    AND x.budget_group = h.budget_group
       WHERE t.ccn      = g_ccn
         AND t.mas_loc  = x_mas_loc
         AND t.pi_cycle = x_pi_cycle
         -- 2010-07-23 cr)ishiguro add-start v1.002
         AND t.pi_void_tag != c_yes;
         -- 2010-07-23 cr)ishiguro add-end

  BEGIN

    -- [LOC棚卸実施単位紐付マスタ]を検索
    FOR rec_h102d IN cu_h102d LOOP

      -- 棚卸原票承認フラグにYes（承認）を初期設定
      v_pi_tag_acct := c_yes;

      -- [棚卸原票]を検索
      FOR rec IN cu_pi_tag(rec_h102d.mas_loc, rec_h102d.pi_cycle) LOOP

        -- 棚卸承認なし、チェック結果なしを初期設定
        v_accounted   := c_glovia_null_string;
        v_result_code := c_glovia_null_string;

        CASE

          -- 2010-07-23 cr)ishiguro del-start v1.002
--        WHEN rec.pi_void_tag = c_yes THEN
--        -- 無効棚卸原票の場合（チェックOK）
--
--          NULL;
          -- 2010-07-23 cr)ishiguro del-end

          WHEN rec.item = c_glovia_null_string THEN
          -- 白票の場合

            v_result_code := c_res_cd_blank_tag;

          WHEN rec.loc_bins = c_yes AND rec.bin = c_glovia_null_string THEN
          -- 棚管理LOCで棚が空の場合

            v_result_code := c_res_cd_no_bin;

          WHEN rec.budget_group = c_glovia_null_string THEN
          -- 予算単位が空の場合

            v_result_code := c_res_cd_no_budget_group;

          WHEN rec.configured != c_yes
            AND rec.cost_method = c_cost_method_std
            AND rec.cost = -1
          THEN
          -- コンフィギュア品番でなく、原価法が標準原価であり、
          -- [品目原価]が存在しなかった場合

            v_result_code := c_res_cd_no_cost_itm;

          WHEN rec.pi_orig_cnt_rcrd = c_glovia_null_string THEN
          -- 棚卸数未入力の場合

            v_result_code := c_res_cd_no_count;

          WHEN rec.accepted = c_yes THEN
          -- 棚卸数受入承認の場合（チェックOK）

            v_accounted := c_yes;

          ELSE
          -- 棚卸数受入承認なしの場合

            -- 標準原価品で[品目原価]が存在しなかった場合、擬似値(-1)が設定
            -- されているので、これを補正
            v_cost := rec.cost;
            IF v_cost < 0 THEN
              v_cost := 0;
            END IF;

            -- 棚卸差異数を取得し、棚卸原価差異および棚卸比率差異を計算
            v_variance := ABS(rec.pi_final_count - rec.pi_adj_frz_qty);
            v_cost_var := v_variance * v_cost;
            IF rec.pi_adj_frz_qty > 0 THEN
              v_pct_var := (v_variance / rec.pi_adj_frz_qty) * 100;
            ELSE
              v_pct_var := 0;
            END IF;

            IF (rec.abc_toler_pct > 0 AND v_pct_var > rec.abc_toler_pct)
              OR (rec.abc_toler_amt > 0 AND v_cost_var > rec.abc_toler_amt)
              OR (rec.commod_toler_pct > 0 AND v_pct_var > rec.commod_toler_pct)
              OR (rec.commod_toler_amt > 0
                AND v_cost_var > rec.commod_toler_amt)
            THEN
            -- ABC分類循環棚卸公差超えまたは商品分類循環棚卸公差超えの場合

              v_result_code := c_res_cd_toler_over;

            ELSE
            -- 棚卸公差が未設定か、棚卸公差内の場合

              v_accounted := c_yes;

            END IF;

        END CASE;

        -- [棚卸管理]棚卸原票承認フラグを設定
        UPDATE pi_tag t
           SET t.accounted = v_accounted
         WHERE t.ccn      = g_ccn
           AND t.mas_loc  = rec_h102d.mas_loc
           AND t.pi_cycle = rec_h102d.pi_cycle
           AND t.pi_tag   = rec.pi_tag;

        -- [外付棚卸管理]処理結果コード他を設定
        UPDATE c_h203d h
           SET h.std_cost       = rec.std_cost,
               -- 2010-08-27 cr)ishiguro mod-start v1.003
--             h.buy_std_cost   = rec.std_cost * h.buy_um_scalar,
               h.buy_std_cost   = rec.buy_std_cost,
               -- 2010-08-27 cr)ishiguro mod-end
               h.check_date     = TRUNC(SYSDATE),
               h.check_time     = TO_CHAR(SYSDATE, 'HH24MISS'),
               h.res_code       = v_result_code,
               h.lock_date      = TRUNC(SYSDATE),
               h.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
               h.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               h.update_program = g_program_id,
               h.update_id      = g_user_id
         WHERE h.ccn      = g_ccn
           AND h.mas_loc  = rec_h102d.mas_loc
           AND h.pi_cycle = rec_h102d.pi_cycle
           AND h.pi_tag   = rec.pi_tag;

        IF v_result_code != c_glovia_null_string THEN
        -- チェック結果コードが空（チェックOK）でない場合

          -- 処理結果コードにチェックNGを初期設定
          p_ret_code := c_ret_code_ng;

          -- 棚卸承認フラグをクリア
          v_pi_tag_acct := c_glovia_null_string;

        END IF;

      END LOOP;

      -- [棚卸管理]棚卸原票承認フラグを設定
      UPDATE pi_cntrl c
         SET c.pi_tag_acct = v_pi_tag_acct
       WHERE c.ccn      = g_ccn
         AND c.mas_loc  = rec_h102d.mas_loc
         AND c.pi_cycle = rec_h102d.pi_cycle;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_pi_tag;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票確認済設定
  概要   : [棚卸実施単位マスタ]棚卸状態に「棚卸原票確認済」を設定する。
  名前   : pr_set_pi_checked
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_set_pi_checked IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_pi_checked';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票確認済設定を呼出し');

  -- [棚卸実施単位マスタ]棚卸状態に「棚卸原票確認済」を設定
  UPDATE c_h101d h
     SET h.status         = c_pi_status_checked,
         h.lock_date      = TRUNC(SYSDATE),
         h.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         h.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         h.update_program = g_program_id,
         h.update_id      = g_user_id
   WHERE h.ccn      = g_ccn
     AND h.pi_group = g_pi_group;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_pi_checked;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 在庫詳細チェック
  概要   : [棚卸原票]の、無効でなく、最終棚卸数と調整在庫数に差異があるエントリ
           について、[在庫詳細]現在庫数、引当数、予約数との間に矛盾がないか
           チェックする。
  名前   : pr_check_item_det
--------------------------------------------------------------------------------
  パラメタ一覧
    p_cost_toler : IN  原価公差
    p_pct_toler  : IN  比率公差
*******************************************************************************/
PROCEDURE pr_check_item_det(
  p_cost_toler  IN  NUMBER,
  p_pct_toler   IN  NUMBER)
IS

  v_result_code         VARCHAR2(5);                -- 作業用チェック結果コード
  v_variance            pi_tag.pi_final_count%TYPE; -- 棚卸差異数
  v_new_oh_qty          item_det.oh_qty%TYPE;       -- 新在庫数
  v_cost_var            NUMBER;                     -- 棚卸原価差異
  v_pct_var             NUMBER;                     -- 棚卸比率差異
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_check_item_det';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '在庫詳細チェックを呼出し');

  DECLARE

    -- [棚卸原票]検索カーソル
    CURSOR cu_pi_tag IS
      SELECT t.mas_loc,
             t.pi_cycle,
             t.pi_tag,
             t.item,
             t.revision,
             t.location,
             t.bin,
             t.lot,
             t.serial,
             t.pi_final_count,
             t.pi_adj_frz_qty,
             i.cost_method,
             NVL(i2.com_qty, 0) AS com_qty,
             NVL(i2.oh_qty, 0) AS oh_qty,
             NVL(i2.resv_qty, 0) AS resv_qty,
             l.type_ AS loc_type,
             l.bins AS loc_bins,
             NVL(s.rec_mas_loc, ' ') AS rec_mas_loc,
             NVL(s.lot, ' ') AS item_ser_lot,
             NVL(s.no_more, ' ') AS item_ser_no_more,
             CASE i.cost_method
               WHEN c_cost_method_std THEN
                 NVL(c.item_cost21, 0)
               WHEN c_cost_method_avg THEN
                 NVL(m.avg_cost, 0)
               WHEN c_cost_method_act THEN
                 NVL(o.act_cost21, 0)
               WHEN c_cost_method_con THEN
                 NVL(o.act_cost21, 0)
               ELSE
                 0
             END AS cost
        FROM pi_tag t
       INNER JOIN item_ccn i
               ON i.ccn      = t.ccn
              AND i.item     = t.item
              AND i.revision = t.revision
        LEFT OUTER JOIN item_det i2
                     ON i2.ccn         = t.ccn
                    AND i2.item        = t.item
                    AND i2.revision    = t.revision
                    AND i2.mas_loc     = t.mas_loc
                    AND i2.location    = t.location
                    AND i2.bin         = t.bin
                    AND i2.lot_ser_ccn = t.lot_ser_ccn
                    AND i2.lot         = t.lot
                    AND i2.serial      = t.serial
                    AND i2.insp_stat   = t.insp_stat
                    AND i2.mrb_disp    = t.mrb_disp
       INNER JOIN loc l
               ON l.ccn      = t.ccn
              AND l.mas_loc  = t.mas_loc
              AND l.location = t.location
        LEFT OUTER JOIN item_ser s
                     ON s.lot_ser_ccn = t.lot_ser_ccn
                    AND s.item        = t.item
                    AND s.revision    = t.revision
                    AND s.serial      = t.serial
       INNER JOIN item i3
               ON i3.item     = t.item
              AND i3.revision = t.revision
        LEFT OUTER JOIN item_ml m
                     ON m.ccn      = t.ccn
                    AND m.mas_loc  = t.mas_loc
                    AND m.item     = t.item
                    AND m.revision = t.revision
        LEFT OUTER JOIN cost_itm c
                     ON c.ccn      = t.ccn
                    AND c.bcr_type = 'STD'
                    AND c.item     = t.item
                    AND c.revision = t.revision
                    AND c.bcr_alt  = c_glovia_null_string
        LEFT OUTER JOIN lot_item o
                     ON o.lot_ser_ccn = t.lot_ser_ccn
                    AND o.lot         = t.lot
                    AND o.item        = t.item
                    AND o.revision    = t.revision
       WHERE t.ccn = g_ccn
         AND (t.mas_loc, t.pi_cycle) IN (
               SELECT h.mas_loc,
                      h.pi_cycle
                 FROM c_h102d h
                WHERE h.ccn      = g_ccn
                  AND h.pi_group = g_pi_group)
         AND t.pi_void_tag    != c_yes
         AND t.accounted       = c_yes
         AND t.pi_final_count != t.pi_adj_frz_qty
         AND t.pi_item_type    = c_pi_item_type_stk
         AND EXISTS (
               SELECT *
                 FROM c_h203d g
                WHERE g.ccn      = t.ccn
                  AND g.mas_loc  = t.mas_loc
                  AND g.pi_cycle = t.pi_cycle
                  AND g.pi_tag   = t.pi_tag
                  AND g.res_code = c_glovia_null_string);

  BEGIN

    -- [棚卸原票]を検索
    FOR rec IN cu_pi_tag LOOP

      -- チェック結果コードにチェックOK（空）を初期設定
      v_result_code := c_glovia_null_string;

      -- 棚卸差異数を取得
      v_variance := rec.pi_final_count - rec.pi_adj_frz_qty;

      -- 新在庫数（棚卸差異数適用後の在庫数）を取得
      v_new_oh_qty := rec.oh_qty + v_variance;

      IF rec.com_qty > 0 AND rec.com_qty > v_new_oh_qty THEN
      -- 新在庫数が引当数未満の場合

        v_result_code := c_res_cd_less_than_com_qty;

      ELSIF rec.resv_qty > 0 AND rec.resv_qty > v_new_oh_qty THEN
      -- 新在庫数が予約数未満の場合

        v_result_code := c_res_cd_less_than_resv_qty;

      ELSIF rec.com_qty + rec.resv_qty > 0
        AND rec.com_qty + rec.resv_qty > v_new_oh_qty
      THEN
      -- 新在庫数が引当数と予約数の合計未満の場合

        v_result_code := c_res_cd_less_than_com_resv;

      ELSIF v_new_oh_qty < 0 AND rec.cost_method = c_cost_method_avg THEN
      -- 新在庫数が負値であり、原価法が平均原価の場合

        v_result_code := c_res_cd_negative_qty;

      ELSIF v_new_oh_qty < 0
        AND rec.loc_type != c_loc_type_fsk
        AND ( rec.loc_type != c_loc_type_wc
          OR  rec.loc_bins = c_yes
          OR  ( rec.lot = c_glovia_null_string
            AND rec.serial = c_glovia_null_string ) )
      THEN
      -- 新在庫数が負値であり、LOCがフロアストックでなく、かつ、
      -- LOCがWCでないか、棚管理であるか、ロット番号およびシリアル番号が共に
      -- 空の場合

        v_result_code := c_res_cd_negative_qty;

      ELSIF rec.serial != c_glovia_null_string
        AND rec.rec_mas_loc != c_glovia_null_string
        AND rec.lot != rec.item_ser_lot
      THEN
      -- シリアル番号が空でなく、受入マスタLOCが空でなく、
      -- ロット番号が[品目シリアル]のロット番号と異なる場合

        v_result_code := c_res_cd_invalid_lot;

      ELSIF rec.serial != c_glovia_null_string
        AND rec.rec_mas_loc != c_glovia_null_string
        AND rec.item_ser_no_more != c_yes
        AND v_variance > 0
      THEN
      -- シリアル番号が空でなく、受入マスタLOCが空でなく、
      -- 最終シリアルであり、棚卸差異数が正値の場合

        v_result_code := c_res_cd_duplicate_serial;

      END IF;

      IF p_cost_toler != 0 OR p_pct_toler != 0 THEN
      -- 棚卸差異公差が指定されていた場合

        -- 棚卸原価差異を取得
        v_cost_var := v_variance * rec.cost;

        -- 棚卸比率差異を取得
        IF rec.pi_adj_frz_qty > 0 THEN
          v_pct_var := (v_variance / rec.pi_adj_frz_qty) * 100;
        ELSE
          v_pct_var := 100;
        END IF;

        IF v_cost_var BETWEEN -(p_cost_toler) AND p_cost_toler
          OR v_pct_var BETWEEN -(p_pct_toler) AND p_pct_toler
        THEN
        -- 原価が棚卸原価差異または棚卸比率差異が指定値以内の場合

          -- チェック結果コードに読飛しを設定
          v_result_code := c_res_cd_skip_me;

        END IF;

      END IF;

      IF v_result_code != c_res_cd_skip_me THEN
      -- チェック結果コードが読飛しでない場合

        -- [外付棚卸管理]処理結果コード、確認（更新前）在庫数他を設定
        UPDATE c_h203d g
           SET g.check_date     = TRUNC(SYSDATE),
               g.check_time     = TO_CHAR(SYSDATE, 'HH24MISS'),
               g.check_oh_qty   = rec.oh_qty,
               g.check_com_qty  = rec.com_qty,
               g.check_resv_qty = rec.resv_qty,
               g.res_code       = v_result_code,
               g.lock_date      = TRUNC(SYSDATE),
               g.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
               g.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
               g.update_program = g_program_id,
               g.update_id      = g_user_id
         WHERE g.ccn      = g_ccn
           AND g.mas_loc  = rec.mas_loc
           AND g.pi_cycle = rec.pi_cycle
           AND g.pi_tag   = rec.pi_tag;

      END IF;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_item_det;

END C_H0802Q;
/
