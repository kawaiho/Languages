CREATE OR REPLACE PACKAGE C_H0202Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ棚卸原票作成
  概要   : 指定された棚卸実施単位について、棚卸原票を作成する。
  名前   : C_H0202Q
  履歴   :
    2010-05-17  CR)ISHIGURO  新規作成  V1.001
    2010-07-13  CR)ISHIGURO  修正      V1.002
     － 棚卸原票作成時に、マイナス在庫も対象とする。
    2010-08-27  CR)ISHIGURO  修正      V1.003  A-OT10-121
     － [C_H203D].buy_std_costには、[ITEM_CCN].user_num3の値を設定する。
    2010-10-29  CR)SHIBATA   修正      V1.004  A-SH10-69
     － [PI_TAG].pi_tagおよび[C_H203D].peve_pi_tagの順番を品番／予算単位／棚
        から、予算単位／棚／品番に変更
    2010-11-04  CR)ITO       修正      V1.005  
     － 予算単位なしエラー時のメッセージを変更 
*******************************************************************************/

  -- 棚卸原票作成
  PROCEDURE pr_create_pi_tags(
    p_process_id        IN  VARCHAR2,
    p_user_id           IN  VARCHAR2,
    p_program_id        IN  VARCHAR2,
    p_ccn               IN  VARCHAR2,
    p_pi_group          IN  VARCHAR2,
    p_posting_date      IN  DATE,
    p_blank_tag_count   IN  NUMBER,
    p_ret_code          OUT NUMBER,
    p_ret_dtl_code      OUT VARCHAR2);

  -- 処理結果コード
  c_ret_code_ok         CONSTANT NUMBER := 0;         -- 正常終了
  c_ret_code_error      CONSTANT NUMBER := 2;         -- 異常終了

END C_H0202Q;
/
CREATE OR REPLACE PACKAGE BODY C_H0202Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_H0202Q'; -- プログラムID
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列
  c_glovia_null_number  CONSTANT NUMBER := 0;           -- Glovia.comの空数値
  c_yes                 CONSTANT VARCHAR2(1) := 'Y';    -- Yes
  c_pi_status_in_pi     CONSTANT VARCHAR2(1) := 'I';    -- 棚卸原票発行済
  c_pi_status_out_of_pi CONSTANT VARCHAR2(1) := 'X';    -- 棚卸原票更新済
  c_pi_item_type_stk    CONSTANT VARCHAR2(3) := 'STK';  -- 在庫管理品
  c_pi_freeze_required  CONSTANT VARCHAR2(1) := 'R';    -- 棚卸入力前凍結（required before freeze）
  c_loc_div_ven_loc     CONSTANT VARCHAR2(2) := '03';   -- LOC区分：仕入先LOC
  c_location_tag_inc    NUMBER(8) := 10000;             -- ロケーション毎タグ増分値
  c_msg_cd_program_error    CONSTANT VARCHAR2(5) := 'E0001';  -- プログラムエラー
  c_msg_cd_h101d_not_found  CONSTANT VARCHAR2(5) := 'E0161';  -- [棚卸実施単位マスタ]不在エラー
  c_msg_cd_in_pi_error      CONSTANT VARCHAR2(5) := 'W0382';  -- 棚卸原票発行済エラー
  -- 2010-11-04 cr)ito mod-start v1.005
  --c_msg_cd_no_budget_group  CONSTANT VARCHAR2(5) := 'W0053';  -- 予算単位なしエラー
  c_msg_cd_no_budget_group  CONSTANT VARCHAR2(5) := 'W0469';  -- 予算単位なしエラー
  -- 2010-11-04 cr)ito mod-end v1.005

  -- ユーザ定義例外
  ex_h101d_not_found    EXCEPTION;                -- [棚卸実施単位マスタ]不在例外
  ex_in_pi              EXCEPTION;                -- 棚卸原票発行済例外
  ex_no_budget_group    EXCEPTION;                -- 予算単位なし例外

  -- グローバル変数
  g_process_id          VARCHAR2(8);              -- プロセスID
  g_ccn                 VARCHAR2(6);              -- 会社コード
  g_pi_group            c_h101d.pi_group%TYPE;    -- 棚卸実施単位
  g_posting_date        DATE;                     -- 処理日
  g_user_id             VARCHAR2(20);             -- ユーザID
  g_program_id          VARCHAR2(30);             -- プログラムID
  g_pi_cntrl_add_count  NUMBER;                   -- [棚卸管理]追加件数
  g_pi_cycle_add_count  NUMBER;                   -- [循環棚卸]追加件数
  g_loc_cyc_add_count   NUMBER;                   -- [棚卸LOCインデクス]追加件数
  g_pi_tag_add_count    NUMBER;                   -- [棚卸原票]追加件数
  g_h203d_add_count     NUMBER;                   -- [外付棚卸原票]追加件数
  g_item_loc_upd_count  NUMBER;                   -- [品目LOC]更新件数
  g_loc_upd_count       NUMBER;                   -- [ロケーション]更新件数
  g_pi_cntrl_del_count  NUMBER;                   -- [棚卸管理]削除件数
  g_pi_cycle_del_count  NUMBER;                   -- [循環棚卸]削除件数
  g_loc_cyc_del_count   NUMBER;                   -- [棚卸LOCインデクス]削除件数
  g_pi_tag_del_count    NUMBER;                   -- [棚卸原票]削除件数
  g_h203d_del_count     NUMBER;                   -- [外付棚卸原票]削除件数
  g_active_proc         VARCHAR2(30);             -- 実行中プロシジャ名

  -- 環境変数設定
  PROCEDURE pr_set_env_var(
    p_process_id    IN  VARCHAR2,
    p_user_id       IN  VARCHAR2,
    p_program_id    IN  VARCHAR2,
    p_ccn           IN  VARCHAR2,
    p_pi_group      IN  VARCHAR2,
    p_posting_date  IN  DATE);

  -- 棚卸原票更新済チェック
  PROCEDURE pr_check_out_of_pi;

  -- 循環棚卸削除
  PROCEDURE pr_delete_pi_cycle;

  -- 循環棚卸作成
  PROCEDURE pr_create_pi_cntrl;

  -- 作業ファンクション：循環棚卸ID取得
  FUNCTION fn_get_pi_cycle(p_mas_loc IN VARCHAR2) RETURN VARCHAR2;

  -- 循環棚卸キュー作成
  PROCEDURE pr_create_pi_cycle;

  -- 棚卸LOCインデクス作成
  PROCEDURE pr_create_loc_cyc;

  -- 棚卸原票作成
  PROCEDURE pr_create_pi_tag(p_blank_tag_count IN NUMBER);

  -- peve棚卸原票番号設定
  PROCEDURE pr_set_peve_pi_tag_num(p_blank_tag_count IN NUMBER);

  -- 棚卸在庫凍結（現在庫数退避）
  PROCEDURE pr_save_oh_qty;

  -- 後処理
  PROCEDURE pr_post_process;

  -- 作業プロシジャ：棚卸原票追加
  PROCEDURE pr_ins_pi_tag(
    p_mas_loc       IN  VARCHAR2,
    p_pi_cycle      IN  VARCHAR2,
    p_tag_num       IN  NUMBER,
    p_item          IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_revision      IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_location      IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_bin           IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_lot_ser_ccn   IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_lot           IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_serial        IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_insp_stat     IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_mrb_disp      IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_pi_item_type  IN  VARCHAR2 DEFAULT c_glovia_null_string);

  -- 作業プロシジャ：外付棚卸原票追加
  PROCEDURE pr_ins_h203d(
    p_mas_loc         IN  VARCHAR2,
    p_pi_cycle        IN  VARCHAR2,
    p_tag_num         IN  NUMBER,
    p_budget_group    IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_stock_um        IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_std_cost        IN  NUMBER   DEFAULT c_glovia_null_number,
    p_buy_um          IN  VARCHAR2 DEFAULT c_glovia_null_string,
    p_buy_um_scalar   IN  NUMBER   DEFAULT c_glovia_null_number,
    p_buy_std_cost    IN  NUMBER   DEFAULT c_glovia_null_number,
    p_blank_tag_flg   IN  VARCHAR2 DEFAULT c_glovia_null_string);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票作成
  概要   : 指定された棚卸実施単位について、棚卸原票を作成する。
  名前   : pr_create_pi_tags
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id      : IN  プロセスID
    p_user_id         : IN  ユーザID
    p_program_id      : IN  プログラムID
    p_ccn             : IN  会社コード
    p_pi_group        : IN  棚卸実施単位
    p_posting_date    : IN  処理日
    p_blank_tag_count : IN  白票数
    p_ret_code        : OUT 処理結果コード
    p_ret_dtl_code    : OUT 処理結果詳細コード
*******************************************************************************/
PROCEDURE pr_create_pi_tags(
  p_process_id        IN  VARCHAR2,
  p_user_id           IN  VARCHAR2,
  p_program_id        IN  VARCHAR2,
  p_ccn               IN  VARCHAR2,
  p_pi_group          IN  VARCHAR2,
  p_posting_date      IN  DATE,
  p_blank_tag_count   IN  NUMBER,
  p_ret_code          OUT NUMBER,
  p_ret_dtl_code      OUT VARCHAR2)
IS

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_create_pi_tags';

  -- 各処理件数を初期設定
  g_pi_cntrl_add_count := 0;
  g_pi_cycle_add_count := 0;
  g_loc_cyc_add_count  := 0;
  g_pi_tag_add_count   := 0;
  g_h203d_add_count    := 0;
  g_item_loc_upd_count := 0;
  g_loc_upd_count      := 0;
  g_pi_cntrl_del_count := 0;
  g_pi_cycle_del_count := 0;
  g_loc_cyc_del_count  := 0;
  g_pi_tag_del_count   := 0;
  g_h203d_del_count    := 0;

  -- 入力パラメタを環境変数化
  pr_set_env_var(
    p_process_id   => p_process_id,
    p_user_id      => p_user_id,
    p_program_id   => p_program_id,
    p_ccn          => p_ccn,
    p_pi_group     => p_pi_group,
    p_posting_date => p_posting_date);

  -- 棚卸原票更新済をチェック
  pr_check_out_of_pi;

  -- 循環棚卸を削除
  pr_delete_pi_cycle;

  -- 循環棚卸を作成
  pr_create_pi_cntrl;

  -- 循環棚卸キューを作成
  pr_create_pi_cycle;

  -- 棚卸LOCインデクスを作成
  pr_create_loc_cyc;

  -- 棚卸原票を作成
  pr_create_pi_tag(p_blank_tag_count);

  -- peve棚卸原票番号を設定
  pr_set_peve_pi_tag_num(p_blank_tag_count);

  -- 棚卸在庫凍結（現在庫数退避）を実行
  pr_save_oh_qty;

  -- 後処理を実行
  pr_post_process;

  COMMIT;

---- 各処理件数をデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸管理]追加件数 = ' || TO_CHAR(g_pi_cntrl_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[循環棚卸]追加件数 = ' || TO_CHAR(g_pi_cycle_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸LOCインデクス]追加件数 = ' || TO_CHAR(g_loc_cyc_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[棚卸原票]追加件数 = ' || TO_CHAR(g_pi_tag_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[外付棚卸原票]追加件数 = ' || TO_CHAR(g_h203d_add_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[品目LOC]更新件数 = ' || TO_CHAR(g_item_loc_upd_count));
--C_DBGMSG(c_program_name || '.' || g_active_proc,
--  '[ロケーション]更新件数 = ' || TO_CHAR(g_loc_upd_count));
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

  WHEN ex_in_pi THEN
  -- 棚卸原票発行済例外の場合

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：棚卸原票発行済エラーを設定
    p_ret_dtl_code := c_msg_cd_in_pi_error;

  WHEN ex_no_budget_group THEN
  -- 予算単位なし例外の場合

    ROLLBACK;

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：予算単位なしエラーを設定
    p_ret_dtl_code := c_msg_cd_no_budget_group;

  WHEN OTHERS THEN

    ROLLBACK;

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 処理結果コード：異常終了を設定
    p_ret_code := c_ret_code_error;
    -- 処理結果詳細コード：プログラムエラーを設定
    p_ret_dtl_code := c_msg_cd_program_error;

END pr_create_pi_tags;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 環境変数設定
  概要   : 入力パラメタを環境変数として設定する。
  名前   : pr_set_env_var
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id   : IN  プロセスID
    p_user_id      : IN  ユーザID
    p_program_id   : IN  プログラムID
    p_ccn          : IN  会社コード
    p_pi_group     : IN  棚卸実施単位
    p_posting_date : IN  処理日
*******************************************************************************/
PROCEDURE pr_set_env_var(
  p_process_id    IN  VARCHAR2,
  p_user_id       IN  VARCHAR2,
  p_program_id    IN  VARCHAR2,
  p_ccn           IN  VARCHAR2,
  p_pi_group      IN  VARCHAR2,
  p_posting_date  IN  DATE)
IS

  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_env_var';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '環境変数設定を呼出し');

  -- 入力パラメタを環境変数として設定
  g_process_id   := p_process_id;
  g_user_id      := p_user_id;
  g_program_id   := p_program_id;
  g_ccn          := p_ccn;
  g_pi_group     := p_pi_group;
  g_posting_date := p_posting_date;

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

  IF v_status NOT IN (c_pi_status_out_of_pi, c_glovia_null_string) THEN
  -- 棚卸原票更新済でない場合

    -- ★棚卸原票発行済例外
    RAISE ex_in_pi;

  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_check_out_of_pi;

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
            WHERE h.ccn       = g_ccn
              AND h.pi_group  = g_pi_group
              AND h.pi_cycle != c_glovia_null_string);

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
            WHERE h.ccn       = g_ccn
              AND h.pi_group  = g_pi_group
              AND h.pi_cycle != c_glovia_null_string);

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
            WHERE h.ccn       = g_ccn
              AND h.pi_group  = g_pi_group
              AND h.pi_cycle != c_glovia_null_string);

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
            WHERE h.ccn       = g_ccn
              AND h.pi_group  = g_pi_group
              AND h.pi_cycle != c_glovia_null_string);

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
            WHERE h.ccn       = g_ccn
              AND h.pi_group  = g_pi_group
              AND h.pi_cycle != c_glovia_null_string);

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
     AND h.pi_group = g_pi_group
     AND h.pi_cycle != c_glovia_null_string;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_delete_pi_cycle;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 循環棚卸作成
  概要   : [棚卸実施単位マスタ]、[LOC棚卸実施単位紐付マスタ]を検索し、対応する
           ロケーションの[棚卸管理]を作成する。
  名前   : pr_create_pi_cntrl
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_create_pi_cntrl IS

  v_pi_cycle            pi_cntrl.pi_cycle%TYPE;     -- 作業用循環棚卸ID
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_create_pi_cntrl';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '循環棚卸作成を呼出し');

  DECLARE

    -- [LOC棚卸実施単位紐付マスタ]検索カーソル
    CURSOR cu_h102d IS
      SELECT h.mas_loc,
             h.location
        FROM c_h102d h
       WHERE h.ccn      = g_ccn
         AND h.pi_group = g_pi_group
       ORDER BY h.mas_loc ASC,
                h.location ASC;

  BEGIN

    -- [LOC棚卸実施単位紐付マスタ]を検索
    FOR rec IN cu_h102d LOOP

      -- 循環棚卸IDを採番
      v_pi_cycle := fn_get_pi_cycle(rec.mas_loc);

      -- [棚卸管理]を追加
      INSERT
        INTO pi_cntrl (
             ccn,
             mas_loc,
             pi_cycle,
             pi_tag_acct,
             pi_freeze,
             pi_perp_upd,
             pi_beg_tag_num,
             pi_tag_inc,
             pi_end_tag_num,
             pi_date,
             pi_cycle_desc,
             abc,
             commodity,
             location)
      VALUES (
             g_ccn,
             rec.mas_loc,
             v_pi_cycle,
             c_glovia_null_string,
             c_glovia_null_string,
             c_glovia_null_string,
             c_glovia_null_number,
             c_glovia_null_number,
             c_glovia_null_number,
             NULL,
             g_pi_group || '-' || rec.mas_loc || '-' || rec.location,
             c_glovia_null_string,
             c_glovia_null_string,
             rec.location);

      -- [棚卸管理]追加件数を更新
      g_pi_cntrl_add_count := g_pi_cntrl_add_count + 1;

      -- [LOC棚卸実施単位紐付マスタ]循環棚卸IDを設定
      UPDATE c_h102d h
         SET h.pi_cycle       = v_pi_cycle,
             h.lock_date      = TRUNC(SYSDATE),
             h.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
             h.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
             h.update_program = g_program_id,
             h.update_id      = g_user_id
       WHERE h.ccn      = g_ccn
         AND h.pi_group = g_pi_group
         AND h.mas_loc  = rec.mas_loc
         AND h.location = rec.location;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_create_pi_cntrl;

/*******************************************************************************
  タイプ : 作業ファンクション
  機能   : 循環棚卸ID取得
  概要   : [マスタLOC]の循環棚卸番号を更新し、循環棚卸IDを編集し、返す。
  名前   : fn_get_pi_cycle
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mas_loc : IN  マスタLOC
--------------------------------------------------------------------------------
  リターン値
    VARCHAR2 : 循環棚卸ID
*******************************************************************************/
FUNCTION fn_get_pi_cycle(p_mas_loc IN VARCHAR2) RETURN VARCHAR2 IS

  PRAGMA AUTONOMOUS_TRANSACTION;                  -- ローカルトランザクション

  v_pi_cycle            pi_cntrl.pi_cycle%TYPE;   -- 作業用循環棚卸ID
  v_save_active_proc    VARCHAR2(30);             -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'fn_get_pi_cycle';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '循環棚卸ID取得を呼出し');

  -- [マスタLOC]循環棚卸番号を更新し、取得
  UPDATE mas_loc m
     SET m.loc_cycle_count_odometer =
           CASE
             WHEN m.loc_cycle_count_odometer >= 99999 THEN
               1
             ELSE
               m.loc_cycle_count_odometer + 1
           END
   WHERE m.ccn     = g_ccn
     AND m.mas_loc = p_mas_loc
  RETURNING LPAD(TO_CHAR(m.loc_cycle_count_odometer), 5, ' ') INTO v_pi_cycle;

  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN v_pi_cycle;

EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
END fn_get_pi_cycle;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 循環棚卸キュー作成
  概要   : [LOC棚卸実施単位紐付マスタ]を検索し、対応する循環棚卸IDの[循環棚卸]を
           作成する。
  名前   : pr_create_pi_cycle
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_create_pi_cycle IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_create_pi_cycle';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '循環棚卸キュー作成を呼出し');

  -- [循環棚卸]を追加
  INSERT
    INTO pi_cycle (
         ccn,
         mas_loc,
         pi_cycle,
         item,
         revision)
  SELECT DISTINCT
         h.ccn,
         h.mas_loc,
         h.pi_cycle,
         i.item,
         i.revision
    FROM c_h102d h
   INNER JOIN item_loc i
           ON i.ccn      = h.ccn
          AND i.mas_loc  = h.mas_loc
          AND i.location = h.location
   INNER JOIN item_ccn j
           ON j.ccn      = i.ccn
          AND j.item     = i.item
          AND j.revision = i.revision
          AND j.make     = c_glovia_null_string
   WHERE h.ccn      = g_ccn
     AND h.pi_group = g_pi_group;

  -- [循環棚卸]追加件数を更新
  g_pi_cycle_add_count := g_pi_cycle_add_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_create_pi_cycle;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸LOCインデクス作成
  概要   : [LOC棚卸実施単位紐付マスタ]を検索し、対応するロケーションの
           [循環LOCインデクス]を作成する。
  名前   : pr_create_loc_cyc
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_create_loc_cyc IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_create_loc_cyc';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸LOCインデクス作成を呼出し');

  -- [棚卸LOCインデクス]を追加
  INSERT
    INTO loc_cyc (
         ccn,
         mas_loc,
         pi_cycle,
         location)
  SELECT h.ccn,
         h.mas_loc,
         h.pi_cycle,
         h.location
    FROM c_h102d h
   WHERE h.ccn      = g_ccn
     AND h.pi_group = g_pi_group;

  -- [棚卸LOCインデクス]追加件数を更新
  g_loc_cyc_add_count := g_loc_cyc_add_count + SQL%ROWCOUNT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_create_loc_cyc;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸原票作成
  概要   : [LOC棚卸実施単位紐付マスタ]を検索し、対応する循環棚卸IDの[棚卸原票]を
           作成する。同時に、[品目LOC]および[ロケーション]に循環棚卸中を設定する。
           さらに[棚卸管理]に棚卸原票番号情報を設定する。
  名前   : pr_create_pi_tag
--------------------------------------------------------------------------------
  パラメタ一覧
    p_blank_tag_count : IN  白票数
*******************************************************************************/
PROCEDURE pr_create_pi_tag(p_blank_tag_count IN NUMBER) IS

  v_char                VARCHAR2(1);                -- 作業用１文字
  v_beg_tag_num         NUMBER(8);                  -- ロケーション毎の棚卸原票開始番号
  v_tag_num             NUMBER(8);                  -- 作業用棚卸原票番号
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_create_pi_tag';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸原票作成を呼出し');

  DECLARE

    -- [LOC棚卸実施単位紐付マスタ]検索カーソル
    CURSOR cu_h102d IS
      SELECT h.mas_loc,
             h.location,
             h.pi_cycle
        FROM c_h102d h
       WHERE h.ccn      = g_ccn
         AND h.pi_group = g_pi_group
       ORDER BY h.mas_loc ASC,
                h.location ASC;

    -- [在庫詳細]検索カーソル
    CURSOR cu_item_det(
      x_mas_loc   VARCHAR2,
      x_location  VARCHAR2,
      x_pi_cycle  VARCHAR2)
    IS
      SELECT i.item,
             i.revision,
             i.bin,
             i.lot_ser_ccn,
             i.lot,
             i.serial,
             i.insp_stat,
             i.mrb_disp,
             j.std_cost,
             j.buy_um,
             j.stock_um,
             x.budget_group,
             NVL(u.um_scalar, 1) AS buy_um_scalar,
             -- 2010-08-27 cr)ishiguro mod-start v1.003
--           (j.std_cost * NVL(u.um_scalar, 1)) AS buy_std_cost
             j.user_num3 AS buy_std_cost
             -- 2010-08-27 cr)ishiguro mod-end
        FROM item_det i
       INNER JOIN item_ccn j
               ON j.ccn      = i.ccn
              AND j.item     = i.item
              AND j.revision = i.revision
              AND j.make     = c_glovia_null_string
       INNER JOIN c_x114d x
               ON x.ccn      = i.ccn
              AND x.mas_loc IN (i.mas_loc, c_glovia_null_string)
              AND x.location = i.location
              AND x.bin      = i.bin
              AND x.effbeg_date = (
                    SELECT MAX(y.effbeg_date)
                      FROM c_x114d y
                     WHERE y.ccn      = x.ccn
                       AND y.mas_loc  = x.mas_loc
                       AND y.location = x.location
                       AND y.bin      = x.bin
                       AND y.effbeg_date <= g_posting_date)
        LEFT OUTER JOIN um_gen_s u
                     ON u.um_in  = j.stock_um
                    AND u.um_out = j.buy_um
       WHERE i.ccn      = g_ccn
         AND i.mas_loc  = x_mas_loc
         AND i.location = x_location
         -- 2010-07-13 cr)ishiguro mod-start v1.002
--       AND i.oh_qty   > 0
         AND i.oh_qty  != 0
         -- 2010-07-13 cr)ishiguro mod-end
         AND EXISTS (
               SELECT *
                 FROM loc_cyc c
                WHERE c.ccn      = i.ccn
                  AND c.mas_loc  = i.mas_loc
                  AND c.pi_cycle = x_pi_cycle
                  AND c.location = i.location)
         AND EXISTS (
               SELECT *
                 FROM loc l
                WHERE l.ccn      = i.ccn
                  AND l.mas_loc  = i.mas_loc
                  AND l.location = i.location
                  AND l.pi_in_process != c_yes)
         AND EXISTS (
               SELECT *
                 FROM pi_cycle p
                WHERE p.ccn      = i.ccn
                  AND p.mas_loc  = i.mas_loc
                  AND p.pi_cycle = x_pi_cycle
                  AND p.item     = i.item
                  AND p.revision = i.revision)
         AND EXISTS (
               SELECT *
                 FROM item_loc k
                WHERE k.ccn      = i.ccn
                  AND k.item     = i.item
                  AND k.revision = i.revision
                  AND k.mas_loc  = i.mas_loc
                  AND k.location = i.location
                  AND k.pi_cycle IN (c_glovia_null_string, x_pi_cycle))
       -- 2010-10-29 cr)shibata del-start v1.004
--     ORDER BY i.item ASC,
--              i.revision ASC,
--              x.budget_group ASC,
--              i.bin ASC;
       -- 2010-10-29 cr)shibata del-end
       -- 2010-10-29 cr)shibata add-start v1.004
       ORDER BY x.budget_group ASC,
                i.bin ASC,
                i.item ASC,
                i.revision ASC;
       -- 2010-10-29 cr)shibata add-end

  BEGIN

    -- 作業変数を初期設定
    v_tag_num := 0;

    -- [LOC棚卸実施単位紐付マスタ]を検索
    FOR rec_h102d IN cu_h102d LOOP

      -- 予算単位の存在しない在庫のチェック
      BEGIN

        SELECT c_yes
          INTO v_char
          FROM item_det i
         WHERE i.ccn      = g_ccn
           AND i.mas_loc  = rec_h102d.mas_loc
           AND i.location = rec_h102d.location
           -- 2010-07-13 cr)ishiguro mod-start v1.002
--         AND i.oh_qty   > 0
           AND i.oh_qty  != 0
           -- 2010-07-13 cr)ishiguro mod-end
           AND NOT EXISTS (
                 SELECT *
                   FROM c_x114d x
                  WHERE x.ccn      = i.ccn
                    AND x.mas_loc IN (i.mas_loc, c_glovia_null_string)
                    AND x.location = i.location
                    AND x.bin      = i.bin
                    AND x.effbeg_date = (
                          SELECT MAX(y.effbeg_date)
                            FROM c_x114d y
                           WHERE y.ccn      = x.ccn
                             AND y.mas_loc  = x.mas_loc
                             AND y.location = x.location
                             AND y.bin      = x.bin
                             AND y.effbeg_date <= g_posting_date))
           AND ROWNUM = 1;

        -- ★予算単位なし例外
        RAISE ex_no_budget_group;

      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          NULL;
      END;

      -- ロケーション毎の初期設定
      v_tag_num :=
        c_location_tag_inc
          * FLOOR((v_tag_num + c_location_tag_inc - 1) / c_location_tag_inc);
      v_beg_tag_num := v_tag_num + 1;

      -- [在庫詳細]を検索し、棚卸原票を追加
      FOR rec IN
        cu_item_det(
          rec_h102d.mas_loc,
          rec_h102d.location,
          rec_h102d.pi_cycle)
      LOOP

        v_tag_num := v_tag_num + 1;

        -- [棚卸原票]を追加
        pr_ins_pi_tag(
          p_mas_loc      => rec_h102d.mas_loc,
          p_pi_cycle     => rec_h102d.pi_cycle,
          p_tag_num      => v_tag_num,
          p_item         => rec.item,
          p_revision     => rec.revision,
          p_location     => rec_h102d.location,
          p_bin          => rec.bin,
          p_lot_ser_ccn  => rec.lot_ser_ccn,
          p_lot          => rec.lot,
          p_serial       => rec.serial,
          p_insp_stat    => rec.insp_stat,
          p_mrb_disp     => rec.mrb_disp,
          p_pi_item_type => c_pi_item_type_stk);

        -- [棚卸原票]追加件数を更新
        g_pi_tag_add_count := g_pi_tag_add_count + 1;

        -- [外付棚卸原票]を追加
        pr_ins_h203d(
          p_mas_loc       => rec_h102d.mas_loc,
          p_pi_cycle      => rec_h102d.pi_cycle,
          p_tag_num       => v_tag_num,
          p_budget_group  => rec.budget_group,
          p_stock_um      => rec.stock_um,
          p_std_cost      => rec.std_cost,
          p_buy_um        => rec.buy_um,
          p_buy_um_scalar => rec.buy_um_scalar,
          p_buy_std_cost  => rec.buy_std_cost);

        -- [外付棚卸原票]追加件数を更新
        g_h203d_add_count := g_pi_tag_add_count + 1;

      END LOOP;

      -- 入力パラメタで指定された枚数分、白票を追加
      FOR i IN 1..p_blank_tag_count LOOP

        v_tag_num := v_tag_num + 1;

        -- 白票[棚卸原票]を追加
        pr_ins_pi_tag(
          p_mas_loc  => rec_h102d.mas_loc,
          p_pi_cycle => rec_h102d.pi_cycle,
          p_tag_num  => v_tag_num,
          p_location => rec_h102d.location);

        -- [棚卸原票]追加件数を更新（白票分）
        g_pi_tag_add_count := g_pi_tag_add_count + 1;

        -- 白票[外付棚卸原票]を追加
        pr_ins_h203d(
          p_mas_loc       => rec_h102d.mas_loc,
          p_pi_cycle      => rec_h102d.pi_cycle,
          p_tag_num       => v_tag_num,
          p_blank_tag_flg => c_yes);

        -- [外付棚卸原票]追加件数を更新
        g_h203d_add_count := g_pi_tag_add_count + 1;

      END LOOP;

      -- [品目LOC]循環棚卸IDを設定
      UPDATE item_loc i
         SET i.pi_cycle = rec_h102d.pi_cycle
       WHERE i.ccn      = g_ccn
         AND i.mas_loc  = rec_h102d.mas_loc
         AND i.location = rec_h102d.location
         AND EXISTS (
               SELECT *
                 FROM pi_cycle c
                WHERE c.ccn      = i.ccn
                  AND c.mas_loc  = i.mas_loc
                  AND c.pi_cycle = rec_h102d.pi_cycle
                  AND c.item     = i.item
                  AND c.revision = i.revision);

      -- [品目LOC]更新件数を更新
      g_item_loc_upd_count := g_item_loc_upd_count + SQL%ROWCOUNT;

      -- [ロケーション]循環棚卸処理中件数を更新
      UPDATE loc l
         SET l.num_cycles_in_process = l.num_cycles_in_process + 1
       WHERE l.ccn      = g_ccn
         AND l.mas_loc  = rec_h102d.mas_loc
         AND l.location = rec_h102d.location;

      -- [ロケーション]更新件数を更新
      g_loc_upd_count := g_loc_upd_count + SQL%ROWCOUNT;

      -- [棚卸管理]棚卸原票開始番号、棚卸原票増分値、棚卸原票修了番号を設定
      UPDATE pi_cntrl c
         SET c.pi_freeze      = c_pi_freeze_required,
             c.pi_beg_tag_num = v_beg_tag_num,
             c.pi_tag_inc     = 1,
             c.pi_end_tag_num = v_tag_num
       WHERE c.ccn      = g_ccn
         AND c.mas_loc  = rec_h102d.mas_loc
         AND c.pi_cycle = rec_h102d.pi_cycle;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_create_pi_tag;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve棚卸原票番号設定
  概要   : 棚卸原票に、peve棚卸原票番号（ユーザ数字１）を設定する。
  名前   : pr_set_peve_pi_tag_num
--------------------------------------------------------------------------------
  パラメタ一覧
    p_blank_tag_count : IN  白票数
*******************************************************************************/
PROCEDURE pr_set_peve_pi_tag_num(p_blank_tag_count IN NUMBER) IS

  v_beg_tag_num         NUMBER(8);                  -- ロケーション毎の棚卸原票開始番号
  v_peve_tag_num        NUMBER(8);                  -- 作業用peve棚卸原票番号
  v_blank_tag_count     NUMBER;                     -- 作業用白票数
  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_set_peve_pi_tag_num';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, 'peve棚卸原票番号設定を呼出し');

  DECLARE

    -- [LOC棚卸実施単位紐付マスタ]検索カーソル
    CURSOR cu_h102d IS
      SELECT DISTINCT
             h.location,
             CASE SUBSTR(l.user_alpha1, 1, 2)
               WHEN c_loc_div_ven_loc THEN
                 'ZZZ'
               ELSE
                 h.mas_loc
             END AS work_mas_loc
        FROM c_h102d h
       INNER JOIN loc l
               ON l.ccn      = h.ccn
              AND l.mas_loc  = h.mas_loc
              AND l.location = h.location
       WHERE h.ccn      = g_ccn
         AND h.pi_group = g_pi_group
       ORDER BY work_mas_loc ASC,
                h.location ASC;

    -- [棚卸原票]検索カーソル
    CURSOR cu_pi_tag(x_location VARCHAR2) IS
      SELECT t.mas_loc,
             t.pi_cycle,
             t.pi_tag,
             t.item,
             g.budget_group,
             g.blank_tag_flg
        FROM pi_tag t
       INNER JOIN c_h203d g
               ON g.ccn      = t.ccn
              AND g.mas_loc  = t.mas_loc
              AND g.pi_cycle = t.pi_cycle
              AND g.pi_tag   = t.pi_tag
       WHERE t.ccn = g_ccn
         AND (t.mas_loc, t.pi_cycle) IN (
               SELECT h.mas_loc,
                      h.pi_cycle
                 FROM c_h102d h
                WHERE h.ccn      = g_ccn
                  AND h.pi_group = g_pi_group
                  AND h.location = x_location)
       -- 2010-10-29 cr)shibata del-start v1.004
--     ORDER BY CASE t.item
--                WHEN c_glovia_null_string THEN
--                  'ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ'
--                ELSE
--                  t.item
--                END ASC,
--              t.revision ASC,
--              g.budget_group ASC,
--              t.bin ASC,
--              t.pi_tag ASC;
       -- 2010-10-29 cr)shibata del-end
       -- 2010-10-29 cr)shibata add-start v1.004
       ORDER BY CASE g.budget_group
                  WHEN c_glovia_null_string THEN
                    'ZZZZZZZZ'
                  ELSE
                    g.budget_group
                END ASC,
                t.bin ASC,
                t.item ASC,
                t.revision ASC,
                t.pi_tag ASC;
       -- 2010-10-29 cr)shibata add-end

  BEGIN

    -- 作業変数を初期設定
    v_peve_tag_num := 0;

    -- [LOC棚卸実施単位紐付マスタ]を検索
    FOR rec_h102d IN cu_h102d LOOP

      -- ロケーション毎の初期設定
      v_peve_tag_num :=
        c_location_tag_inc
          * FLOOR((v_peve_tag_num + c_location_tag_inc - 1)
            / c_location_tag_inc);
      v_beg_tag_num := v_peve_tag_num + 1;
      v_blank_tag_count := 0;

      -- [棚卸原票]を検索
      FOR rec IN cu_pi_tag(rec_h102d.location) LOOP

        v_peve_tag_num := v_peve_tag_num + 1;

        IF rec.blank_tag_flg = c_yes THEN
        -- 白票の場合

          -- ロケーションあたりの白票の枚数を更新
          v_blank_tag_count := v_blank_tag_count + 1;

        END IF;

        IF rec.blank_tag_flg = c_yes
          AND v_blank_tag_count > p_blank_tag_count
        THEN
        -- 白票で、ロケーションあたりの指定枚数を超えている場合
        --!※仕入先ロケーションの場合、タグ作成時にはマスタLOC毎に白票が作成
        --!  されてしまうので、ここで調整する。

          -- [棚卸原票]を削除
          DELETE
            FROM pi_tag t
           WHERE t.ccn      = g_ccn
             AND t.mas_loc  = rec.mas_loc
             AND t.pi_cycle = rec.pi_cycle
             AND t.pi_tag   = rec.pi_tag;

          -- [棚卸原票]追加件数を更新
          g_pi_tag_add_count := g_pi_tag_add_count - 1;

          -- [外付棚卸原票]を削除
          DELETE
            FROM c_h203d g
           WHERE g.ccn      = g_ccn
             AND g.mas_loc  = rec.mas_loc
             AND g.pi_cycle = rec.pi_cycle
             AND g.pi_tag   = rec.pi_tag;

          -- [外付棚卸原票]追加件数を更新
          g_h203d_add_count := g_h203d_add_count - 1;

          -- [棚卸管理]を更新
          UPDATE pi_cntrl t
             SET t.pi_beg_tag_num =
                   CASE
                     WHEN t.pi_end_tag_num = t.pi_beg_tag_num THEN
                       c_glovia_null_number
                     ELSE
                       t.pi_beg_tag_num
                   END,
                 t.pi_end_tag_num =
                   CASE
                     WHEN t.pi_end_tag_num = t.pi_beg_tag_num THEN
                       c_glovia_null_number
                     ELSE
                       t.pi_end_tag_num - 1
                   END
           WHERE t.ccn      = g_ccn
             AND t.mas_loc  = rec.mas_loc
             AND t.pi_cycle = rec.pi_cycle;

        ELSE
        -- 品番の記載された棚卸原票か、または、
        -- 白票でロケーションあたりの指定枚数以内の場合

          -- [外付棚卸原票]にpeve棚卸原票番号を設定
          UPDATE c_h203d g
             SET g.peve_pi_tag    = LPAD(TO_CHAR(v_peve_tag_num), 8, ' '),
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

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_set_peve_pi_tag_num;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 棚卸在庫凍結（現在庫数退避）
  概要   : 棚卸在庫凍結として、[棚卸原票]に対応する[在庫詳細]から現在庫数を
           取得し、凍結時在庫数および調整在庫数として設定する。
  名前   : pr_save_oh_qty
--------------------------------------------------------------------------------
  パラメタ一覧
    なし
*******************************************************************************/
PROCEDURE pr_save_oh_qty IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_save_oh_qty';

---- プロシジャ呼出しをデバグログ出力（PT後に削除する）
--C_DBGMSG(c_program_name || '.' || g_active_proc, '棚卸在庫凍結（現在庫数退避）を呼出し');

  -- [棚卸原票]を更新（[在庫詳細]現在庫数を退避）
  UPDATE pi_tag t
     SET (t.pi_frzn_oh_qty, t.pi_adj_frz_qty) = (
           SELECT i.oh_qty,
                  i.oh_qty
             FROM item_det i
            WHERE i.ccn         = t.ccn
              AND i.item        = t.item
              AND i.revision    = t.revision
              AND i.mas_loc     = t.mas_loc
              AND i.location    = t.location
              AND i.bin         = t.bin
              AND i.lot_ser_ccn = t.lot_ser_ccn
              AND i.lot         = t.lot
              AND i.serial      = t.serial
              AND i.insp_stat   = t.insp_stat
              AND i.mrb_disp    = t.mrb_disp)
   WHERE t.ccn = g_ccn
     AND (t.mas_loc, t.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group)
     AND t.item != c_glovia_null_string;

  -- [外付棚卸原票]を更新（[在庫詳細]現在庫数を退避）
  UPDATE c_h203d g
     SET (g.buy_frzn_oh_qty, g.buy_adj_frz_qty) = (
           SELECT t.pi_frzn_oh_qty * g.buy_um_scalar,
                  t.pi_adj_frz_qty * g.buy_um_scalar
             FROM pi_tag t
            WHERE t.ccn      = g.ccn
              AND t.mas_loc  = g.mas_loc
              AND t.pi_cycle = g.pi_cycle
              AND t.pi_tag   = g.pi_tag),
         g.lock_date      = TRUNC(SYSDATE),
         g.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
         g.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g.update_program = g_program_id,
         g.update_id      = g_user_id
   WHERE g.ccn = g_ccn
     AND (g.mas_loc, g.pi_cycle, g.pi_tag) IN (
           SELECT h.mas_loc,
                  h.pi_cycle,
                  t.pi_tag
             FROM c_h102d h
            INNER JOIN pi_tag t
                    ON t.ccn      = h.ccn
                   AND t.mas_loc  = h.mas_loc
                   AND t.pi_cycle = h.pi_cycle
                   AND t.item    != c_glovia_null_string
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- [棚卸管理]棚卸凍結日に処理日を設定
  UPDATE pi_cntrl c
     SET c.pi_date = g_posting_date
   WHERE c.ccn = g_ccn
     AND (c.mas_loc, c.pi_cycle) IN (
           SELECT h.mas_loc,
                  h.pi_cycle
             FROM c_h102d h
            WHERE h.ccn      = g_ccn
              AND h.pi_group = g_pi_group);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_save_oh_qty;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後処理
  概要   : 後処理として、[棚卸実施単位マスタ]棚卸状態に「棚卸原票発行済」を設定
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

  -- [棚卸実施単位マスタ]棚卸状態に「棚卸原票発行済」を設定
  -- また、[棚卸実施単位マスタ]棚卸更新日を設定
  UPDATE c_h101d h
     SET h.status         = c_pi_status_in_pi,
         h.pi_start_date  = g_posting_date,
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

/*******************************************************************************
  タイプ : 作業プロシジャ
  機能   : [棚卸原票]追加
  概要   : [棚卸原票]を追加する。
  名前   : pr_ins_pi_tag
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mas_loc      : IN  マスタLOC
    p_pi_cycle     : IN  循環棚卸ID
    p_tag_num      : IN  棚卸原票番号
    p_item         : IN  品目（デフォールト値：空白）
    p_revision     : IN  版数（デフォールト値：空白）
    p_location     : IN  ロケーション（デフォールト値：空白）
    p_bin          : IN  棚（デフォールト値：空白）
    p_lot_ser_ccn  : IN  ロット/シリアル会社コード（デフォールト値：空白）
    p_lot          : IN  ロット番号（デフォールト値：空白）
    p_serial       : IN  シリアル番号（デフォールト値：空白）
    p_insp_stat    : IN  検査状態（デフォールト値：空白）
    p_mrb_disp     : IN  MRB区分（デフォールト値：空白）
    p_pi_item_type : IN  棚卸品目種別（デフォールト値：空白）
*******************************************************************************/
PROCEDURE pr_ins_pi_tag(
  p_mas_loc       IN VARCHAR2,
  p_pi_cycle      IN VARCHAR2,
  p_tag_num       IN NUMBER,
  p_item          IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_revision      IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_location      IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_bin           IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_lot_ser_ccn   IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_lot           IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_serial        IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_insp_stat     IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_mrb_disp      IN VARCHAR2 DEFAULT c_glovia_null_string,
  p_pi_item_type  IN VARCHAR2 DEFAULT c_glovia_null_string)
IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_ins_pi_tag';

  -- [棚卸原票]を追加
  INSERT
    INTO pi_tag (
         ccn,
         mas_loc,
         pi_cycle,
         pi_tag,
         pi_void_tag,
         reason,
         pi_orig_cnt_rcrd,
         item,
         revision,
         location,
         bin,
         lot_ser_ccn,
         lot,
         serial,
         insp_stat,
         mrb_disp,
         pi_orig_cnt,
         pi_recount,
         pi_recount_num,
         pi_final_count,
         pi_frzn_oh_qty,
         pi_adj_frz_qty,
         pi_counted_by,
         cnt_date,
         agc,
         pi_item_type,
         pi_cost_method,
         pi_item_cost1,
         pi_item_cost2,
         pi_item_cost3,
         pi_item_cost4,
         pi_item_cost5,
         pi_item_cost6,
         pi_item_cost7,
         pi_item_cost8,
         pi_item_cost9,
         pi_item_cost10,
         pi_item_cost11,
         pi_item_cost12,
         pi_item_cost13,
         pi_item_cost14,
         pi_item_cost15,
         pi_item_cost16,
         pi_item_cost17,
         pi_item_cost18,
         pi_item_cost19,
         pi_item_cost20,
         pi_item_cost21,
         pi_item_cost22,
         pi_item_cost23,
         pi_item_cost24,
         updated,
         upd_error,
         accepted,
         accounted)
  VALUES (
         g_ccn,
         p_mas_loc,
         p_pi_cycle,
         LPAD(TO_CHAR(p_tag_num), 8, ' '),
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         p_item,
         p_revision,
         p_location,
         p_bin,
         p_lot_ser_ccn,
         p_lot,
         p_serial,
         p_insp_stat,
         p_mrb_disp,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         NULL,
         c_glovia_null_string,
         p_pi_item_type,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string,
         c_glovia_null_string);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_ins_pi_tag;

/*******************************************************************************
  タイプ : 作業プロシジャ
  機能   : [外付棚卸原票]追加
  概要   : [外付棚卸原票]を追加する。
  名前   : pr_ins_h203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mas_loc       : IN  マスタLOC
    p_pi_cycle      : IN  循環棚卸ID
    p_tag_num       : IN  棚卸原票番号
    p_budget_group  : IN  予算単位（デフォールト値：空白）
    p_stock_um      : IN  在庫単位（デフォールト値：空白）
    p_std_cost      : IN  標準原価（デフォールト値：ゼロ）
    p_buy_um        : IN  購買単位（デフォールト値：空白）
    p_buy_um_scalar : IN  購買単位換算係数（デフォールト値：ゼロ）
    p_buy_std_cost  : IN  購買単位標準原価（デフォールト値：ゼロ）
    p_blank_tag_flg : IN  白票フラグ（デフォールト値：空白）
*******************************************************************************/
PROCEDURE pr_ins_h203d(
  p_mas_loc         IN  VARCHAR2,
  p_pi_cycle        IN  VARCHAR2,
  p_tag_num         IN  NUMBER,
  p_budget_group    IN  VARCHAR2 DEFAULT c_glovia_null_string,
  p_stock_um        IN  VARCHAR2 DEFAULT c_glovia_null_string,
  p_std_cost        IN  NUMBER   DEFAULT c_glovia_null_number,
  p_buy_um          IN  VARCHAR2 DEFAULT c_glovia_null_string,
  p_buy_um_scalar   IN  NUMBER   DEFAULT c_glovia_null_number,
  p_buy_std_cost    IN  NUMBER   DEFAULT c_glovia_null_number,
  p_blank_tag_flg   IN  VARCHAR2 DEFAULT c_glovia_null_string)
IS

  v_save_active_proc    VARCHAR2(30);               -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_ins_h203d';

  -- [外付棚卸原票]を追加
  INSERT
    INTO c_h203d (
         ccn,
         mas_loc,
         pi_cycle,
         pi_tag,
         peve_pi_tag,
         budget_group,
         stock_um,
         std_cost,
         buy_um,
         buy_um_scalar,
         buy_std_cost,
         buy_frzn_oh_qty,
         buy_adj_frz_qty,
         buy_pi_count,
         blank_tag_flg,
         check_date,
         check_time,
         check_oh_qty,
         check_com_qty,
         check_resv_qty,
         res_code,
         lock_date,
         lock_time,
         insert_dtm,
         insert_program,
         insert_id,
         update_dtm,
         update_program,
         update_id)
  VALUES (
         g_ccn,
         p_mas_loc,
         p_pi_cycle,
         LPAD(TO_CHAR(p_tag_num), 8, ' '),
         c_glovia_null_string,
         p_budget_group,
         p_stock_um,
         p_std_cost,
         p_buy_um,
         p_buy_um_scalar,
         p_buy_std_cost,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         p_blank_tag_flg,
         NULL,
         c_glovia_null_string,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_number,
         c_glovia_null_string,
         TRUNC(SYSDATE),
         TO_CHAR(SYSDATE, 'HH24MISS'),
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g_program_id,
         g_user_id,
         TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
         g_program_id,
         g_user_id);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_ins_h203d;

END C_H0202Q;
/

