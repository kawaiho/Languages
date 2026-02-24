CREATE OR REPLACE PACKAGE C_F0402Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチ原価繰越
  概要   : 原価をFTR（翌期）からSTD（標準）に繰り越す。
  名前   : C_F0402Q
  履歴   :
    2010-04-19  CR)ISHIGURO  新規作成  V1.001
    2010-08-27  CR)ISHIGURO  修正      V1.002  A-OT10-121
     1) [標準原価履歴]を追加/更新するとき、[品目原価].user_num3の値を
        [標準原価履歴].user_num3に設定する。
     2) また、当期と翌期で標準原価に差異があるエントリを抽出する条件を、
        [品目原価].user_num3の値の比較に変更する。
     3) CTCROVU.mainの代わりに、C_F0403Q.mainを呼び出す。
*******************************************************************************/

  -- 主処理
  PROCEDURE pr_f0402q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  ccn.ccn%TYPE);

END C_F0402Q;
/

CREATE OR REPLACE PACKAGE BODY C_F0402Q AS

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8) := 'C_F0402Q';
  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5) := 'X003I';  -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)
  c_log_ext               CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok           CONSTANT VARCHAR2(1) := '0';  -- 正常終了
  c_ret_code_error        CONSTANT VARCHAR2(1) := '2';  -- 異常終了
  c_glovia_null_string    CONSTANT VARCHAR2(1) := ' ';  -- 空値（Glovia.com仕様）
  c_tg_costing            CONSTANT VARCHAR2(2) := '06'; -- 処理グループ：原価
  c_bcr_type_ftr          CONSTANT VARCHAR2(3) := 'FTR';-- BCR種別：未来
  c_bcr_type_std          CONSTANT VARCHAR2(3) := 'STD';-- BCR種別：標準
  c_opr_bat               CONSTANT VARCHAR2(3) := 'BAT';-- オペレータID：バッチ処理

  -- グローバル変数
  g_log_file_name       VARCHAR2(256);                -- ログファイル名
  g_peve_date           DATE;                         -- peve業務日付
  g_buffer              VARCHAR2(1024);               -- 作業領域
  g_active_proc         CHAR(30);                     -- 実行中プロシジャ名

  -- 主処理
  PROCEDURE pr_main(
    p_jobcode   IN  VARCHAR2,
    p_ccn       IN  ccn.ccn%TYPE,
    p_ret_code  OUT VARCHAR2);

/*******************************************************************************
  タイプ : プロシジャ
  機能   : バッチログ出力
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_f0402q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_f0402q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  ccn.ccn%TYPE)
IS

  v_ret_code            VARCHAR2(1);              -- 処理結果コード
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_f0402q_main';

  -- 開始ログを出力
  g_log_file_name :=
    p_execute_datetime || '_' || c_program_name || '_' || p_jobcode
      || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
    g_buffer);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
    g_buffer);

  -- 主処理（原価繰越）
  pr_main(p_jobcode, p_ccn, v_ret_code);

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end,
      NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end,
      NULL);

  END IF;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    ROLLBACK;

    -- 例外異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_sqlerr,
      NULL);

END pr_f0402q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 引数のエラーチェックを行い、原価繰越処理を呼び出す。
           ※原価繰越処理は、その中でCOMMITを行っている。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode  : IN  ジョブコード
    p_ccn      : IN  会社コード
    p_ret_code : OUT 処理結果コード（正常時: 0、異常時: 2）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode   IN  VARCHAR2,
  p_ccn       IN  ccn.ccn%TYPE,
  p_ret_code  OUT VARCHAR2)
IS

  v_ftr_eligible_for_roll_over  ccn.ftr_eligible_for_roll_over%TYPE;
                                                      -- 原価繰越フラグ
  v_secure_beg_date     ccn_tg.secure_beg_date%TYPE;  -- 有効期間開始日
  v_secure_end_date     ccn_tg.secure_end_date%TYPE;  -- 有効期間終了日
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- [会社コード] から繰越情報を取得
  BEGIN

    SELECT c.ftr_eligible_for_roll_over
      INTO v_ftr_eligible_for_roll_over
      FROM ccn c
     WHERE c.ccn = p_ccn;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN

      g_buffer :=
        '【エラー情報】[E0002] 会社コードが[会社コード]に見つかりません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
        g_buffer);
      --!★異常終了を設定（この場合は実行中フラグをクリアできない）
      p_ret_code := c_ret_code_error;
      GOTO lb_exit;

  END;

  IF v_ftr_eligible_for_roll_over != 'Y' THEN
  -- 原価繰越ができない場合

    g_buffer :=
      '【エラー情報】[E0153] 原価繰越で翌期原価（FTR）が利用できません。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
      g_buffer);
    -- ★異常終了を設定
    p_ret_code := c_ret_code_error;
    GOTO lb_clear_running_flg;

  END IF;

  -- [会社コード処理グループ] から有効期間情報を取得
  BEGIN

    SELECT c.secure_beg_date,
           c.secure_end_date
      INTO v_secure_beg_date,
           v_secure_end_date
      FROM ccn_tg c
     WHERE c.ccn        = p_ccn
       AND c.ccn_tg_seq = c_tg_costing;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN

      g_buffer :=
        '【エラー情報】[E0118] ' ||
        '会社コードが[会社コード処理グループ]に見つかりません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
        g_buffer);
      -- ★異常終了を設定
      p_ret_code := c_ret_code_error;
      GOTO lb_clear_running_flg;

  END;

  IF g_peve_date NOT BETWEEN v_secure_beg_date AND v_secure_end_date THEN
  -- 処理日付が有効期間外の場合

    g_buffer := '【エラー情報】[E0071] 処理日が有効期間外です。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
      g_buffer);
    -- ★異常終了を設定
    p_ret_code := c_ret_code_error;
    GOTO lb_clear_running_flg;

  END IF;

  --!▼●■●ここまでに更新処理をするような修正をした場合には、
  --!        COMMITのタイミングについて考え直す必要がある。

  -- 標準原価に変更がある品目を[標準単価履歴]に登録
  MERGE
   INTO c_a203d a
  USING (
          SELECT i.item,
                 i.revision,
            -- 2010-08-27 cr)ishiguro mod-start v1.002
--               NVL((
--                 SELECT k.item_cost21
--                   FROM cost_itm k
--                  WHERE k.ccn      = i.ccn
--                    AND k.bcr_type = c_bcr_type_std
--                    AND k.item     = i.item
--                    AND k.revision = i.revision
--                    AND k.bcr_alt  = i.bcr_alt), 0) AS std_item_cost21
--          FROM cost_itm i
                 j.item_cost21 AS std_item_cost21,
                 j.user_num3 AS std_buy_item_cost
            FROM cost_itm j,
                 cost_itm i
            -- 2010-08-27 cr)ishiguro mod-end
           WHERE i.ccn      = p_ccn
             AND i.bcr_type = c_bcr_type_ftr
             AND i.bcr_alt  = c_glovia_null_string
             -- 2010-08-27 cr)ishiguro mod-start v1.002
--           AND EXISTS (
--                 SELECT *
--                   FROM cost_itm j
--                  WHERE j.ccn      = i.ccn
--                    AND j.bcr_type = c_bcr_type_std
--                    AND j.item     = i.item
--                    AND j.revision = i.revision
--                    AND j.bcr_alt  = i.bcr_alt
--                    AND j.item_cost21 != i.item_cost21)
             -- 2010-08-27 cr)ishiguro mod-end
             AND j.ccn        = i.ccn
             AND j.bcr_type   = c_bcr_type_std
             AND j.item       = i.item
             AND j.revision   = i.revision
             AND j.bcr_alt    = i.bcr_alt
             AND j.user_num3 != i.user_num3
        ) v
     ON (
              a.ccn         = p_ccn
          AND a.item        = v.item
          AND a.revision    = v.revision
          AND a.switch_date = g_peve_date
        )
   WHEN MATCHED THEN
          UPDATE
             SET a.old_price      = v.std_item_cost21,
                 -- 2010-08-27 cr)ishiguro add-start v1.002
                 a.user_num3      = v.std_buy_item_cost,
                 -- 2010-08-27 cr)ishiguro mod-end
                 a.lock_date      = TRUNC(SYSDATE),
                 a.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS'),
                 a.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
                 a.update_program = c_program_name,
                 a.update_id      = c_opr_bat
   WHEN NOT MATCHED THEN
          INSERT (
                 ccn,
                 item,
                 revision,
                 switch_date,
                 old_price,
                 user_num3,
                 lock_date,
                 lock_time,
                 insert_dtm,
                 insert_program,
                 insert_id,
                 update_dtm,
                 update_program,
                 update_id)
          VALUES (
                 p_ccn,
                 v.item,
                 v.revision,
                 g_peve_date,
                 v.std_item_cost21,
                 -- 2010-08-27 cr)ishiguro add-start v1.002
                 v.std_buy_item_cost,
                 -- 2010-08-27 cr)ishiguro mod-end
                 TRUNC(SYSDATE),
                 TO_CHAR(SYSDATE, 'HH24MISS'),
                 TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
                 c_program_name,
                 c_opr_bat,
                 TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS'),
                 c_program_name,
                 c_opr_bat);

  -- FTRからSTDに原価繰越（COMMITも行っている）
  -- 2010-08-27 cr)ishiguro mod-start v1.002
--CTCROVU.main(
  C_F0403Q.main(
  -- 2010-08-27 cr)ishiguro mod-end
    p_ccn        => p_ccn,
    p_from_bcr   => c_bcr_type_ftr,
    p_as_of_date => TO_CHAR(g_peve_date, 'MMDDYYYY'),
    p_bom_rtg    => c_glovia_null_string,
    p_opr        => c_opr_bat);

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

<<lb_clear_running_flg>>
  -- 原価繰越実行中フラグをクリア
  UPDATE ccn c
     SET c.user_alpha1 = ' ' || SUBSTR(c.user_alpha1, 2),
         c.user_alpha2 = TO_CHAR(g_peve_date, 'YYYYMMDD')
   WHERE c.ccn = p_ccn;

  COMMIT;

<<lb_exit>>
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

END C_F0402Q;
/

