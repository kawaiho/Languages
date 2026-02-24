CREATE OR REPLACE PACKAGE GLOVIA.C_C5608Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 検収通知バッチ
  概要   : [注文依頼データ変換IF]の受入数量と[購買オーダ]の受入数量に
           差異がある場合、見積依頼担当者宛に検収通知メールを送信する。
  名前   : C_C5608Q
  履歴   :
    2015-04-03  FW)SHIMIZU  新規作成  V1.001
    2015-09-09  FW)MAKITA   修正      No.92：発注数が0のデータは通知対象外にする
    2016-05-26  FW)Shige    修正      Peve-068:メール通知タイミングの変更
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_C5608q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    -- 2016-05-26 MOD-S by Shige Peve-068
    --p_ccn               IN  VARCHAR2)
    p_ccn               IN  VARCHAR2,
    p_send_mail         IN  VARCHAR2 DEFAULT 'N')
    -- 2016-05-26 MOD-E
    RETURN NUMBER;

END C_C5608Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C5608Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_C5608Q';
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';    -- フリーメッセージ用
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';    -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';    -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';    -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';    -- システムエラー
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok             CONSTANT NUMBER(3) := 0;            -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3) := 100;          -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';        -- 文字型空値（Glovia.com仕様）
  c_glovia_null_number      CONSTANT NUMBER := 0;               -- 数値型空値（Glovia.com仕様）
  c_glovia_yes              CONSTANT VARCHAR2(1) := 'Y';        -- YES（Glovia.com仕様）
  c_empty                   CONSTANT VARCHAR2(1) := '';         -- 空文字列
  c_lock_time_format        CONSTANT VARCHAR2(8) := 'HH24MISS'; -- タイムスタンプ時刻書式
  c_update_dtm_format       CONSTANT VARCHAR2(21) := 'YYYY/MM/DD HH24:MI:SS'; -- 更新日時書式

  c_opr_bat                 CONSTANT VARCHAR2(3) := 'BAT';      -- オペレータID：バッチ処理
  c_notify_div_vouch        CONSTANT VARCHAR2(2) := '02';       -- 通知区分：検収通知
  c_notify_sts_none         CONSTANT VARCHAR2(1) := '0';        -- 受入通知ステータス：未受入
  c_notify_sts_partial      CONSTANT VARCHAR2(1) := '1';        -- 受入通知ステータス：部分受入
  c_notify_sts_complete     CONSTANT VARCHAR2(1) := '2';        -- 受入通知ステータス：受入済
  c_detail_no_delimiter     CONSTANT VARCHAR2(1) := ',';        -- 明細番号区切り文字
  c_replace_rfq_no          CONSTANT VARCHAR2(8) := '{RFQ_NO}';
  c_replace_user_name       CONSTANT VARCHAR2(11) := '{USER_NAME}';
  c_replace_rfq_detail_no   CONSTANT VARCHAR2(15) := '{RFQ_DETAIL_NO}';
  -- 2016-05-26 ADD-S by Shige Peve-068
  c_mail_send_mloc          CONSTANT VARCHAR2(3) := 'ALL';            -- 汎用マスタ MAS_LOC
  c_mail_send_key1          CONSTANT VARCHAR2(13) := 'MAIL_SEND_CHK'; -- 汎用マスタ CODE_KEY1
  c_mail_send_key2          CONSTANT VARCHAR2(6) := 'C5608Q';         -- 汎用マスタ CODE_KEY2
  -- 2016-05-26 ADD-E

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 検収未通知データ[注文依頼データ変換IF]検索カーソル
  CURSOR cu_c218d(
    p_ccn	c_c218d.ccn%TYPE)
  IS
    SELECT c.order_rqt_id,
           c.branch_no,
           c.rqt_no,
           c.order_rqt_id	AS rqt_id,
           c.branch_no    	AS rqt_branch_no,
           c.order_no,
           c.qty_ord,
           c.rec_qty,
           NULL AS rec_date,
           0 AS po_rec_qty,
           c.rec_notified_status,
           p.closed_date,
           v2.user_name,
           v2.mail_address
          -- 2016-05-26 ADD-S by Shige Peve-068
          ,c.user_alpha1
          -- 2016-05-26 ADD-E
      FROM c_c218d c
      LEFT JOIN c_c120v v1
        ON v1.rfq_no = c.order_rqt_id
     INNER JOIN c_c121v v2
        ON v2.user_id = v1.rfq_user_id
      LEFT JOIN po p
        ON p.pur_ccn = c.ccn
       AND p.po_num = c.order_no
     WHERE c.ccn = p_ccn
       AND c.order_no <> ' '
       AND c.qty_ord > 0
       -- 2016-05-26 MOD-S by Shige Peve-068
       --AND c.rec_notified_status <> '2'
       AND (c.rec_notified_status <> '2'
        OR  SUBSTR(c.user_alpha1,1,1) = 'Y')
       -- 2016-05-26 MOD-E
     ORDER BY c.order_rqt_id ASC, c.branch_no ASC;

  -- グローバル変数定義
  g_log_file_name   VARCHAR2(256);            -- ログファイル名
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_active_proc     CHAR(30);
  g_update_count    NUMBER;                   -- 更新件数
  -- 2016-05-26 MOD-S by Shige Peve-068
  --g_debug_log       VARCHAR2(1) := c_glovia_null_string;       -- デバッグログ出力（本番用）
  --g_debug_log       VARCHAR2(1) := c_glovia_yes;       -- デバッグログ出力（デバッグ用）
    g_debug_log       VARCHAR2(1) := c_glovia_yes;       -- メール送信(デフォルト：Y 行わない)
  -- 2016-05-26 MOD-E

  -- 型定義
  -- 明細番号リスト
  TYPE t_detail_no_list IS TABLE OF c_c218d.branch_no%TYPE INDEX BY BINARY_INTEGER;

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（検収通知）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    -- 2016-05-26 ADD-S by Shige Peve-068
    p_send_mail   IN  VARCHAR2,
    -- 2016-05-26 ADD-E
    p_ret_code    OUT NUMBER);

PROCEDURE write_debug_log
IS
BEGIN
  IF g_debug_log = c_glovia_yes THEN
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '[DEBUG]' || g_buffer);
  END IF;
END write_debug_log;

-- 2016-05-26 ADD-S by Shige Peve-068
PROCEDURE pr_mail_send_chk(
  p_ccn         IN  VARCHAR2)
IS
BEGIN
  SELECT a.characters_short1
    INTO g_debug_log
    FROM C_X107D a
   WHERE a.ccn = p_ccn
     AND a.mas_loc = c_mail_send_mloc
     AND a.code_key1 = c_mail_send_key1
     AND a.code_key2 = c_mail_send_key2;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    g_debug_log := 'Y';
END pr_mail_send_chk;
-- 2016-05-26 ADD-E

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_C5608q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_send_mail        : IN  メール送信有無（'Y'：行う、'N'：行わない）
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_C5608q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  -- 2016-05-26 MOD-S by Shige Peve-068
  --p_ccn               IN  VARCHAR2)
  p_ccn               IN  VARCHAR2,
  p_send_mail         IN  VARCHAR2)
  -- 2016-05-26 MOD-E
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_C5608q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  -- 2016-05-26 ADD-S by Shige Peve-068
  -- 入力引数ログ（メール送信有無）を出力
  g_buffer := '【パラメタ】Send_Mail[' || p_send_mail || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  -- 2016-05-26 ADD-E

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（検収通知）
  -- 2016-05-26 MOD-S by Shige Peve-068
  --pr_main(p_jobcode, p_ccn, v_ret_code);
  pr_main(p_jobcode, p_ccn, p_send_mail, v_ret_code);
  -- 2016-05-26 MOD-E

  IF v_ret_code = c_ret_code_ok THEN

    -- 正常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  ELSE

    -- 異常終了ログを出力
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);

  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN

    IF g_update_count > 0 THEN
      -- 更新ありの場合はロールバック
      ROLLBACK;
    END IF;

    BEGIN
      -- システムエラーログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    EXCEPTION
      WHEN OTHERS THEN
        NULL;
    END;

    RETURN c_ret_code_error;

END fn_C5608q_main;

PROCEDURE pr_get_receipt(
  p_ccn        IN  c_c205d.ccn%TYPE,
  p_order_num  IN  c_c205d.order_num%TYPE,
  p_qty_rec    OUT c_c218d.rec_qty%TYPE,
  p_rec_date   OUT c_c218d.REC_DATE%TYPE)
IS
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_get_receipt';

  -- DEBUG
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_order_num[' || p_order_num || ']';
  write_debug_log();

  -- PO受入数を取得
  SELECT
    p.qty_rec
  INTO
    p_qty_rec
  FROM
    po p
  WHERE p.pur_ccn	= p_ccn
    AND p.po_num	= p_order_num;

  BEGIN

    -- 直近のPO受入日を取得
    WITH cc205d AS (
      SELECT * FROM c_c205d
       -- 2016-07-13 MOD-S by Shige レスポンス対応(戻し)
       -- 2015-12-02 MOD-S by Shige レスポンス対応
       --WHERE TRUNC(REC_DATE) >= ADD_MONTHS(TRUNC(SYSDATE), -1)
       --  AND TRUNC(REC_DATE) <= TRUNC(SYSDATE)
       --WHERE REC_DATE >= ADD_MONTHS(TRUNC(SYSDATE), -1)
       --  AND REC_DATE <= TRUNC(SYSDATE)
       -- 2015-12-02 MOD-E by Shige
       WHERE TRUNC(REC_DATE) >= ADD_MONTHS(TRUNC(SYSDATE), -1)
         AND TRUNC(REC_DATE) <= TRUNC(SYSDATE)
       -- 2016-07-13 MOD-E by Shige
    )
    SELECT
      sq.rec_date
    INTO
      p_rec_date
    FROM
    (
      SELECT
        c205.order_num
       ,c205.rec_date
      FROM
        cc205d c205
      WHERE c205.ccn		= p_ccn
        AND c205.reason		= 'C101'
      ORDER BY c205.order_num asc
              ,c205.rec_date desc
    ) sq
    WHERE sq.order_num = p_order_num
      AND rownum = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      p_rec_date := NULL;
  END;
  -- DEBUG
  g_buffer := 'p_qty_rec[' || TO_CHAR(p_qty_rec) || ']';
  write_debug_log();
  g_buffer := 'p_rec_date[' || TO_CHAR(p_rec_date) || ']';
  write_debug_log();

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_qty_rec := 0;
    p_rec_date := NULL;
    -- DEBUG
    g_buffer := 'p_qty_rec[' || TO_CHAR(p_qty_rec) || ']';
    write_debug_log();
    g_buffer := 'p_rec_date[' || TO_CHAR(p_rec_date) || ']';
    write_debug_log();
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    RETURN;

END pr_get_receipt;

FUNCTION fn_update_rec_notified_status(
  -- 2016-05-26 MOD-S by Shige Peve-068
  --p_rec_c218d  IN  cu_c218d%ROWTYPE)
  p_rec_c218d  IN  cu_c218d%ROWTYPE,
  p_send_mail  IN  VARCHAR2)
  RETURN NUMBER
IS
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_update_dtm      DATE := SYSDATE;
  v_notify_status   c_c218d.rec_notified_status%TYPE;
  -- 2016-05-26 ADD-S by Shige Peve-068
  v_send_mail       VARCHAR2(1);
  -- 2016-05-26 ADD-E

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_update_rec_notified_status';

  -- DEBUG
  g_buffer := 'p_rec_c218d.order_rqt_id[' || p_rec_c218d.order_rqt_id || ']';
  write_debug_log();
  g_buffer := 'p_rec_c218d.branch_no[' || p_rec_c218d.branch_no || ']';
  write_debug_log();
  g_buffer := 'p_rec_c218d.po_qty_rec[' || p_rec_c218d.po_rec_qty || ']';
  write_debug_log();
  g_buffer := 'p_rec_c218d.qty_ord[' || p_rec_c218d.qty_ord || ']';
  write_debug_log();
  g_buffer := 'p_rec_c218d.rec_notified_status[' || p_rec_c218d.rec_notified_status || ']';
  write_debug_log();

  IF p_rec_c218d.closed_date IS NULL THEN
    IF p_rec_c218d.po_rec_qty = 0 THEN
      v_notify_status := c_notify_sts_none;
    ELSE
      v_notify_status := c_notify_sts_partial;
    END IF;
  ELSE
    v_notify_status := c_notify_sts_complete;
  END IF;

  -- DEBUG
  g_buffer := 'v_notify_status[' || v_notify_status || ']';
  write_debug_log();

  IF p_rec_c218d.rec_notified_status = c_notify_sts_none AND
     v_notify_status = c_notify_sts_none THEN
    -- 更新前の通知ステータス：未通知、かつ、更新後の通知ステータス：未通知の場合は更新しない
    g_active_proc := v_save_active_proc;
    RETURN 0;
  END IF;

  IF NOT((p_rec_c218d.rec_date IS NOT NULL AND p_rec_c218d.po_rec_qty > p_rec_c218d.rec_qty) OR p_rec_c218d.closed_date IS NOT NULL) THEN
     -- (受入情報あり、かつ、[受入履歴].受入数 > [注文依頼データ変換IF].受入数)、または、[PO].完了日がNULL以外の場合
     IF p_send_mail <> c_glovia_yes THEN
       -- 上記以外の場合で、受入なしでメール送信も行わない場合は更新しない
       g_active_proc := v_save_active_proc;
       RETURN 0;
     END IF;
  END IF;

-- 2016-05-26 ADD-S by Shige Peve-068
  IF p_send_mail = c_glovia_yes THEN
    v_send_mail := c_glovia_null_string;
  ELSE
    v_send_mail := c_glovia_yes;
  END IF;
-- 2016-05-26 ADD-E

  UPDATE c_c218d
     SET rec_qty = p_rec_c218d.po_rec_qty,
         rec_date = p_rec_c218d.rec_date,
         rec_notified_status = v_notify_status,
         lock_date = TRUNC(v_update_dtm),
         lock_time = TO_CHAR(v_update_dtm, c_lock_time_format),
         update_dtm = TO_CHAR(v_update_dtm, c_update_dtm_format),
         update_program = c_program_name,
         update_id = c_opr_bat
-- 2016-05-26 ADD-S by Shige Peve-068
        ,user_alpha1 = v_send_mail || substr(user_alpha1,2,9)
-- 2016-05-26 ADD-E
   WHERE order_rqt_id = p_rec_c218d.order_rqt_id
     AND branch_no = p_rec_c218d.branch_no;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END fn_update_rec_notified_status;


PROCEDURE pr_send_notify_email(
  p_email_host      IN  VARCHAR2,
  p_email_port      IN  NUMBER,
  p_subject_format  IN  VARCHAR2,
  p_body_format     IN  VARCHAR2,
  p_source_email    IN  VARCHAR2,
  p_send_email      IN  VARCHAR2,
  p_user_name       IN  VARCHAR2,
  p_rfq_no          IN  VARCHAR2,
  p_detail_no_list  IN  t_detail_no_list)
IS
  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

  v_subject         VARCHAR2(200);
  v_message         VARCHAR2(2048);
  v_detail_no       VARCHAR2(1024);
  v_mail_from       c_x9111q.mail_address;
  v_mail_to         c_x9111q.mail_address;
  v_mail_to_list    c_x9111q.mail_address_list;
  v_mail_cc_list    c_x9111q.mail_address_list;
  v_mail_bcc_list   c_x9111q.mail_address_list;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_send_notify_email';

  -- 明細番号リストを結合
  FOR idx IN p_detail_no_list.FIRST .. p_detail_no_list.LAST
  LOOP
    IF idx = p_detail_no_list.FIRST THEN
      v_detail_no := p_detail_no_list(idx);
    ELSE
      v_detail_no := v_detail_no || c_detail_no_delimiter || p_detail_no_list(idx);
    END IF;
  END LOOP;

  -- 送信元メールアドレス
  v_mail_from.description := NULL;
  v_mail_from.email := p_source_email;

  -- 送信先メールアドレス
  v_mail_to.description := p_user_name || '<' || p_send_email || '>';
  v_mail_to.email := p_send_email;
  v_mail_to_list(0) := v_mail_to;

  -- 件名
  v_subject := replace(p_subject_format, c_replace_rfq_no, p_rfq_no);
  -- 本文
  v_message := replace(p_body_format, c_replace_user_name, p_user_name);
  v_message := replace(v_message, c_replace_rfq_no, p_rfq_no);
  v_message := replace(v_message, c_replace_rfq_detail_no, v_detail_no);

  IF g_debug_log = c_glovia_yes THEN
    -- デバッグ時はログ出力のみ行う
    g_buffer := '【メール送信パラメータ】';
    write_debug_log();
    g_buffer := 'p_mailhost[' || p_email_host || ']';
    write_debug_log();
    g_buffer := 'p_mailport[' || p_email_port || ']';
    write_debug_log();
    g_buffer := 'p_from.description[' || v_mail_from.description || ']';
    write_debug_log();
    g_buffer := 'p_from.email[' || v_mail_from.email || ']';
    write_debug_log();
    FOR idx IN v_mail_to_list.FIRST .. v_mail_to_list.LAST
    LOOP
      g_buffer := 'p_to_list(' || idx || ').description[' || v_mail_to_list(idx).description || ']';
      write_debug_log();
      g_buffer := 'p_to_list(' || idx || ').email[' || v_mail_to_list(idx).email || ']';
      write_debug_log();
    END LOOP;
    g_buffer := 'p_subject[' || v_subject || ']';
    write_debug_log();
    g_buffer := 'p_message[' || v_message || ']';
    write_debug_log();
  ELSE
    -- メール送信
    c_x9111q.pr_send_mail(
      p_mailhost => p_email_host,
      p_mailport => p_email_port,
      p_from     => v_mail_from,
      p_to_list  => v_mail_to_list,
      p_cc_list  => v_mail_cc_list,
      p_bcc_list => v_mail_bcc_list,
      p_subject  => v_subject,
      p_message  => v_message
    );
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END pr_send_notify_email;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : [注文依頼データ変換IF]の受入数量と[購買オーダ]の受入数量に
           差異がある場合、見積依頼担当者宛に検収通知メールを送信する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_send_mail  : IN  メール送信有無（'Y'：行う、'N'：行わない）
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  -- 2016-05-26 ADD-S by Shige Peve-068
  p_send_mail   IN  VARCHAR2,
  -- 2016-05-26 ADD-E
  p_ret_code    OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                   -- 実行中プロシジャ名退避領域
  v_email_host        VARCHAR2(40);               -- メールサーバホスト名
  v_email_port        NUMBER(6);                  -- メールサーバポート番号
  v_source_email      VARCHAR2(40);               -- 送信元メールアドレス
  v_subject_format    VARCHAR2(80);               -- 件名フォーマット
  v_body_format       VARCHAR2(1024);             -- 本文フォーマット
  v_pre_rqt_id        c_c218d.ORDER_RQT_ID%TYPE;  -- 発注依頼番号(前レコード)
  v_pre_mail_address  VARCHAR2(40);               -- 送信先メールアドレス(前レコード)
  v_pre_user_name     VARCHAR2(40);               -- 発注依頼担当者名(前レコード)
  v_detail_no_list    t_detail_no_list;           -- 明細番号リスト
  v_ret_code          NUMBER(3);                  -- 処理結果コード
  v_send_count        NUMBER := 0;                -- 送信件数

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';
  -- 更新件数に0を設定
  g_update_count := 0;

  -- 検収通知メール情報取得
  BEGIN
    SELECT c.email_host,
           c.email_port,
           c.source_email,
           c.subject_format,
           c.body_format
      INTO v_email_host,
           v_email_port,
           v_source_email,
           v_subject_format,
           v_body_format
      FROM c_c122d c
     WHERE c.ccn = p_ccn
       AND c.notify_div = c_notify_div_vouch;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      GOTO lb_skip;
  END;

  -- 2015-11-24 FW)Shige ADD-START Peve-039
  pr_mail_send_chk(p_ccn);
  -- 2015-11-24 FW)Shige ADD-END

  v_pre_rqt_id := c_glovia_null_string;
  FOR rec IN cu_c218d(p_ccn) LOOP
    -- 受入情報取得
    pr_get_receipt(p_ccn, rec.order_no, rec.po_rec_qty, rec.rec_date);
    -- 2016-05-26 MOD-S by Shige Peve-068
    --IF (rec.rec_date IS NOT NULL AND rec.po_rec_qty > rec.rec_qty) OR rec.closed_date IS NOT NULL THEN
    --  -- (受入情報あり、かつ、[受入履歴].受入数 > [注文依頼データ変換IF].受入数)、または、[PO].完了日がNULL以外の場合
    IF (rec.rec_date IS NOT NULL AND rec.po_rec_qty > rec.rec_qty) OR rec.closed_date IS NOT NULL OR
        SUBSTR(rec.user_alpha1,1,1) = c_glovia_yes THEN
      -- (受入情報あり、かつ、[受入履歴].受入数 > [注文依頼データ変換IF].受入数)、または、[PO].完了日がNULL以外、または
      -- メール送信フラグ='Y'の場合
    -- 2016-05-26 MOD-E

      IF v_pre_rqt_id = c_glovia_null_string THEN
        -- 最初のレコード
        v_pre_rqt_id := rec.rqt_id;
        v_pre_mail_address := rec.mail_address;
        v_pre_user_name := rec.user_name;
        v_detail_no_list(v_detail_no_list.COUNT) := rec.rqt_branch_no;
      ELSIF v_pre_rqt_id = rec.rqt_id THEN
        -- 同じ見積依頼番号
        v_detail_no_list(v_detail_no_list.COUNT) := rec.rqt_branch_no;
      ELSE
        -- 異なる見積依頼番号
        IF v_pre_mail_address IS NOT NULL THEN
          -- メールアドレスが未設定の場合は送信しない
          -- 検収通知メール送信
          -- 2016-05-26 ADD-S by Shige Peve-068
          IF p_send_mail = c_glovia_yes THEN
          -- 2016-05-26 ADD-E
          
            pr_send_notify_email(
              p_email_host     => v_email_host,
              p_email_port     => v_email_port,
              p_subject_format => v_subject_format,
              p_body_format    => v_body_format,
              p_source_email   => v_source_email,
              p_send_email     => v_pre_mail_address,
              p_user_name      => v_pre_user_name,
              p_rfq_no         => v_pre_rqt_id,
              p_detail_no_list => v_detail_no_list
            );

            -- 送信件数を1加算
            v_send_count := v_send_count + 1;

          -- 2016-05-26 ADD-S by Shige Peve-068
          END IF;
          -- 2016-05-26 ADD-E

        END IF;

        -- 現レコードを前レコード情報として保持
        v_pre_rqt_id := rec.rqt_id;
        v_pre_mail_address := rec.mail_address;
        v_pre_user_name := rec.user_name;
        v_detail_no_list.DELETE;
        v_detail_no_list(v_detail_no_list.COUNT) := rec.rqt_branch_no;
      END IF;

      -- 検収通知更新
      g_update_count := g_update_count +
        -- 2016-05-26 MOD-S by Shige Peve-068
        --fn_update_rec_notified_status(rec);
        fn_update_rec_notified_status(rec, p_send_mail);
        -- 2016-05-26 MOD-E
    ELSIF rec.rec_notified_status = c_glovia_null_string THEN
      -- 検収通知更新(未検収)
      g_update_count := g_update_count +
        -- 2016-05-26 MOD-S by Shige Peve-068
        --fn_update_rec_notified_status(rec);
        fn_update_rec_notified_status(rec, p_send_mail);
        -- 2016-05-26 MOD-E
    END IF;

  END LOOP;

  IF v_detail_no_list.COUNT > 0 AND v_pre_mail_address IS NOT NULL THEN
    -- 検収通知メール送信
    -- 2016-05-26 ADD-S by Shige Peve-068
    IF p_send_mail = c_glovia_yes THEN
    -- 2016-05-26 ADD-E
      pr_send_notify_email(
        p_email_host     => v_email_host,
        p_email_port     => v_email_port,
        p_subject_format => v_subject_format,
        p_body_format    => v_body_format,
        p_source_email   => v_source_email,
        p_send_email     => v_pre_mail_address,
        p_user_name      => v_pre_user_name,
        p_rfq_no         => v_pre_rqt_id,
        p_detail_no_list => v_detail_no_list
        );
        -- 送信件数を1加算
        v_send_count := v_send_count + 1;
        
    -- 2016-05-26 ADD-S by Shige Peve-068
    END IF;
    -- 2016-05-26 ADD-E
  END IF;

<<lb_skip>>

  -- 処理件数（送信件数）ログを出力
  g_buffer := '【送信件数】' || TO_CHAR(v_send_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  -- 処理件数（更新件数）ログを出力
  g_buffer := '【更新件数】[注文依頼データ変換I/F]' || TO_CHAR(g_update_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  IF g_update_count > 0 THEN
    -- 更新ありの場合はコミット
    COMMIT;
  END IF;

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

<<lb_error_exit>>

  IF g_update_count > 0 THEN
    -- 更新ありの場合はロールバック
    ROLLBACK;
  END IF;

  --!★異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

END C_C5608Q;
/
