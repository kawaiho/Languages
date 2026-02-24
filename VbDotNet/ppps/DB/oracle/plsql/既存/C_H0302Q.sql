CREATE OR REPLACE PACKAGE C_H0302Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ棚卸原票取消し
  概要   : 指定された棚卸実施単位について、棚卸原票を取り消す。
  名前   : C_H0302Q
  履歴   :
    2010-05-18  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 棚卸原票取消し
  PROCEDURE pr_delete_pi_tags(
    p_process_id    IN  VARCHAR2,
    p_user_id       IN  VARCHAR2,
    p_program_id    IN  VARCHAR2,
    p_ccn           IN  VARCHAR2,
    p_pi_group      IN  VARCHAR2,
    p_ret_code      OUT NUMBER,
    p_ret_dtl_code  OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_H0302Q;
/

CREATE OR REPLACE PACKAGE BODY C_H0302Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H0302Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_glovia_null_number  CONSTANT NUMBER := 0;           -- Glovia.comの空数値
  c_pi_status_out_of_pi CONSTANT VARCHAR2(1) := 'X';    -- 棚卸原票更新済
  c_msg_cd_program_error    CONSTANT VARCHAR2(5) := 'E0001';  -- プログラムエラー
  c_msg_cd_h101d_not_found  CONSTANT VARCHAR2(5) := 'E0161';  -- [棚卸実施単位マスタ]不在エラー

  -- ユーザ定義例外
  ex_h101d_not_found    EXCEPTION;                -- [棚卸実施単位マスタ]不在例外
  ex_out_of_pi          EXCEPTION;                -- 棚卸原票更新済例外

  -- グローバル変数
  g_process_id          VARCHAR2(8);              -- プロセスID
  g_ccn                 VARCHAR2(6);              -- 会社コード
  g_pi_group            c_h101d.pi_group%TYPE;    -- 棚卸実施単位
  g_user_id             VARCHAR2(20);             -- ユーザID
  g_program_id          VARCHAR2(30);             -- プログラムID
  g_loc_upd_count       NUMBER;                   -- [ロケーション]更新件数
  g_item_loc_upd_count  NUMBER;                   -- [品目LOC]更新件数
  g_pi_cntrl_del_count  NUMBER;                   -- [棚卸管理]削除件数
  g_pi_cycle_del_count  NUMBER;                   -- [循環棚卸]削除件数
  g_loc_cyc_del_count   NUMBER;                   -- [棚卸LOCインデクス]削除件数
  g_pi_tag_del_count    NUMBER;                   -- [棚卸原票]削除件数
  g_h203d_del_count     NUMBER;                   -- [外付棚卸原票]削除件数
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

  -- ロケーション更新
  PROCEDURE pr_update_loc;

  -- 品目LOC更新
  PROCEDURE pr_update_item_loc;

  -- 循環棚卸削除
  PROCEDURE pr_delete_pi_cycle;

  -- 後処理
  PROCEDURE pr_post_process;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票取消し
  概要   : 指定された棚卸実施単位について、棚卸原票を取り消す。
  名前   : pr_delete_pi_tags
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id   : IN  プロセスID
    p_user_id      : IN  ユーザID
    p_program_id   : IN  プログラムID
    p_ccn          : IN  会社コード
    p_pi_group     : IN  棚卸実施単位
    p_ret_code     : OUT 処理結果コード
    p_ret_dtl_code : OUT 処理結果詳細コード
*******************************************************************************/
PROCEDURE pr_delete_pi_tags(
  p_process_id    IN  VARCHAR2,
  p_user_id       IN  VARCHAR2,
  p_program_id    IN  VARCHAR2,
  p_ccn           IN  VARCHAR2,
  p_pi_group      IN  VARCHAR2,
  p_ret_code      OUT NUMBER,
  p_ret_dtl_code  OUT VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_delete_pi_tags';

  -- 件数を初期設定
  g_loc_upd_count      := 0;
  g_item_loc_upd_count := 0;
  g_pi_cntrl_del_count := 0;
  g_pi_cycle_del_count := 0;
  g_loc_cyc_del_count  := 0;
  g_pi_tag_del_count   := 0;
  g_h203d_del_count    := 0;

  -- 入力パラメタを環境変数化
  pr_set_env_var(
    p_process_id => p_process_id,
    p_user_id    => p_user_id,
    p_program_id => p_program_id,
    p_ccn        => p_ccn,
    p_pi_group   => p_pi_group);

  -- 棚卸原票更新済チェック
  pr_check_out_of_pi;

  -- ロケーション更新
  pr_update_loc;

  -- 品目LOC更新
  pr_update_item_loc;

  -- 循環棚卸削除
  pr_delete_pi_cycle;

  -- 後処理
  pr_post_process;

  COMMIT;

---- 各処理件数をデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[ロケーション]更新件数 = ' || TO_CHAR(g_loc_upd_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[品目LOC]更新件数 = ' || TO_CHAR(g_item_loc_upd_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸管理]削除件数 = ' || TO_CHAR(g_pi_cntrl_del_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[循環棚卸]削除件数 = ' || TO_CHAR(g_pi_cycle_del_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸LOCインデクス]削除件数 = ' || TO_CHAR(g_loc_cyc_del_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸原票]削除件数 = ' || TO_CHAR(g_pi_tag_del_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[外付棚卸原票]削除件数 = ' || TO_CHAR(g_h203d_del_count));

  -- 処理結果コード：正常終了を設定
  p_ret_code := c_ret_code_ok;
  -- 処理結果詳細コード：エラーなしを設定
  p_ret_dtl_code := c_glovia_null_string;

  RETURN;

EXCEPTION

  WHEN ex_h101d_not_found THEN
  -- [棚卸実施単位マスタ]不在例外の場合

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：[棚卸実施単位マスタ]不在エラーを設定
    p_ret_dtl_code := c_msg_cd_h101d_not_found;

  WHEN ex_out_of_pi THEN
  -- 棚卸原票更新済例外の場合

    -- 処理結果コード：正常終了を設定
    p_ret_code := c_ret_code_ok;
    -- 処理結果詳細コード：エラーなしを設定
    p_ret_dtl_code := c_glovia_null_string;

  WHEN OTHERS THEN

    ROLLBACK;

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：プログラムエラーを設定
    p_ret_dtl_code := c_msg_cd_program_error;

END pr_delete_pi_tags;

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
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票発行済チェックを呼出し');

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

    -- ☆棚卸原票更新済例外（正常終了）
    RAISE ex_out_of_pi;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_out_of_pi;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : ロケーション更新
  概要   : [ロケーション]循環棚卸処理中件数を更新する。
  名前   : pr_update_loc
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_loc IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_loc';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, 'ロケーション更新を呼出し');

  -- [ロケーション]循環棚卸処理中件数を更新
  UPDATE loc l
     SET l.num_cycles_in_process =
           CASE
             WHEN l.num_cycles_in_process >= 1 THEN
               l.num_cycles_in_process - 1
             ELSE
               0
           END
   WHERE l.ccn = g_ccn
     AND (l.mas_loc, l.location) IN (
           SELECT h.mas_loc,
                  h.location
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [ロケーション]更新件数を更新
  g_loc_upd_count := g_loc_upd_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_loc;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 品目LOC更新
  概要   : [品目LOC]更新
  名前   : pr_update_item_loc
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_update_item_loc IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_update_item_loc';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '品目LOC更新を呼出し');

  -- [品目LOC]循環棚卸IDをクリア
  UPDATE item_loc i
     SET i.pi_cycle = c_glovia_null_string
   WHERE i.ccn = g_ccn
     AND (i.mas_loc, i.location, i.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.location,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [品目LOC]更新件数を更新
  g_item_loc_upd_count := g_item_loc_upd_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_update_item_loc;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 循環棚卸削除
  概要   : [LOC棚卸実施単位紐付マスタ]循環棚卸IDが空でない場合、当該循環棚卸IDに
           紐付く[棚卸管理]、[循環棚卸]、[棚卸LOCインデクス]、[棚卸原票]を削除
           する。その後、[LOC棚卸実施単位紐付マスタ]循環棚卸IDをクリアする。
  名前   : pr_delete_pi_cycle
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_delete_pi_cycle IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_delete_pi_cycle';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '循環棚卸削除を呼出し');

  -- [棚卸原票]を削除
  DELETE
    FROM pi_tag t
   WHERE t.ccn = g_ccn
     AND (t.mas_loc, t.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [棚卸原票]削除件数を更新
  g_pi_tag_del_count := g_pi_tag_del_count + SQL%ROWCOUNT;

  -- [外付棚卸原票]を削除
  DELETE
    FROM c_h203d g
   WHERE g.ccn = g_ccn
     AND (g.mas_loc, g.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [外付棚卸原票]削除件数を更新
  g_h203d_del_count := g_h203d_del_count + SQL%ROWCOUNT;

  -- [棚卸LOCインデクス]を削除
  DELETE
    FROM loc_cyc c
   WHERE c.ccn = g_ccn
     AND (c.mas_loc, c.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [棚卸LOCインデクス]削除件数を更新
  g_loc_cyc_del_count := g_loc_cyc_del_count + SQL%ROWCOUNT;

  -- [循環棚卸]を削除
  DELETE
    FROM pi_cycle c
   WHERE c.ccn = g_ccn
     AND (c.mas_loc, c.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [循環棚卸]削除件数を更新
  g_pi_cycle_del_count := g_pi_cycle_del_count + SQL%ROWCOUNT;

  -- [棚卸管理]を削除
  DELETE
    FROM pi_cntrl c
   WHERE c.ccn = g_ccn
     AND (c.mas_loc, c.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [棚卸管理]削除件数を更新
  g_pi_cntrl_del_count := g_pi_cntrl_del_count + SQL%ROWCOUNT;

  -- [LOC棚卸実施単位紐付マスタ]循環棚卸IDをクリア
  UPDATE c_h102d h
     SET h.pi_cycle       = c_glovia_null_string,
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

END pr_delete_pi_cycle;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後処理
  概要   : 後処理として、[棚卸実施単位マスタ]棚卸状態に「棚卸原票更新済」を設定
           する。
  名前   : pr_post_process
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_post_process IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_post_process';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '後処理を呼出し');

  -- [棚卸実施単位マスタ]棚卸状態に「棚卸原票更新済」を設定
  -- また、[棚卸実施単位マスタ]棚卸更新日をクリア
  UPDATE c_h101d h
     SET h.status         = c_pi_status_out_of_pi,
         h.pi_start_date  = NULL,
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

END pr_post_process;

END C_H0302Q;
/
