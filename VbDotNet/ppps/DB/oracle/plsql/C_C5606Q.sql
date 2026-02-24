CREATE OR REPLACE PACKAGE GLOVIA.C_C5606Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 見積回答登録通知バッチ
  概要   : [見積データIF]から、見積回答登録日付が設定されており、かつ、
           見積回答通知済フラグが'Y'以外の見積データを取得し、
           見積依頼担当者宛に通知メールを送信する。
  名前   : C_C5606Q
  履歴   :
    2015-03-31  FW)SHIMIZU  新規作成  V1.001
    2015-11-24  FW)Shige    修正      V1.002
     1) 通知メール送信のトリガーを見積回答登録から見積承認に変更する。
*******************************************************************************/

  -- 外部呼出し口
  FUNCTION fn_c5606q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  VARCHAR2)
    RETURN NUMBER;

END C_C5606Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_C5606Q AS

  -- グローバル定数定義
  c_program_name            CONSTANT VARCHAR2(8) := 'C_C5606Q';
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
  c_notify_div_reply        CONSTANT VARCHAR2(2) := '01';       -- 通知区分：見積回答通知
  c_detail_no_delimiter     CONSTANT VARCHAR2(1) := ',';        -- 明細番号区切り文字
  c_replace_rfq_no          CONSTANT VARCHAR2(8) := '{RFQ_NO}';
  c_replace_user_name       CONSTANT VARCHAR2(11) := '{USER_NAME}';
  c_replace_rfq_detail_no   CONSTANT VARCHAR2(15) := '{RFQ_DETAIL_NO}';
  -- 2015-11-24 FW)Shige MOD-START Peve-039
  c_mail_send_mloc          CONSTANT VARCHAR2(3) := 'ALL';            -- 汎用マスタ MAS_LOC
  c_mail_send_key1          CONSTANT VARCHAR2(13) := 'MAIL_SEND_CHK'; -- 汎用マスタ CODE_KEY1
  c_mail_send_key2          CONSTANT VARCHAR2(6) := 'C5606Q';         -- 汎用マスタ CODE_KEY2
  -- 2015-11-24 FW)Shige MOD-END
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 見積回答登録未通知データ[見積データIF]検索カーソル
  CURSOR cu_c222d(
    p_ccn	c_c222d.ccn%TYPE)
  IS
    SELECT c.ccn,
           c.rfq_no,
           c.rfq_detail_no,
           v2.user_name,
           v2.mail_address
      FROM c_c222d c
     INNER JOIN c_c120v v1
        ON v1.rfq_no	= c.rfq_no
     INNER JOIN c_c121v v2
        ON v2.user_id	= v1.rfq_user_id
     WHERE c.ccn	= p_ccn
  -- 2015-11-24 FW)Shige ADD-START Peve-039
  --     AND c.reply_input_date IS NOT NULL
       AND c.reply_appr_date IS NOT NULL
  -- 2015-11-24 FW)Shige ADD-END
       AND c.reply_notified_flag <> c_glovia_yes
     ORDER BY c.rfq_no ASC,
              c.rfq_detail_no ASC;

  -- グローバル変数定義
  g_log_file_name   VARCHAR2(256);            -- ログファイル名
  g_buffer          VARCHAR2(1024);           -- 作業領域
  g_active_proc     CHAR(30);
  g_send_count      NUMBER(6);                -- 送信件数
  -- 2015-11-24 FW)Shige MOD-START Peve-039
--  g_debug_log       VARCHAR2(1) := c_glovia_null_string;       -- デバッグログ出力(本番用)
--  g_debug_log       VARCHAR2(1) := c_glovia_yes;               -- デバッグログ出力(デバッグ用)
  g_debug_log       VARCHAR2(1) := c_glovia_yes;       -- メール送信(デフォルト：Y 行わない)
  -- 2015-11-24 FW)Shige MOD-END

  -- 型定義
  -- 明細番号リスト
  TYPE t_detail_no_list IS TABLE OF VARCHAR2(2) INDEX BY BINARY_INTEGER;

  ----------------------------------------------
  -- グローバルプロシジャ・ファンクション定義
  ----------------------------------------------

  -- 主処理（見積回答登録通知）
  PROCEDURE pr_main(
    p_jobcode     IN  VARCHAR2,
    p_ccn         IN  VARCHAR2,
    p_ret_code    OUT NUMBER);

PROCEDURE write_debug_log
IS
BEGIN
  IF g_debug_log = c_glovia_yes THEN
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '[DEBUG]' || g_buffer);
  END IF;
END write_debug_log;

-- 2015-11-24 FW)Shige ADD-START Peve-039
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
-- 2015-11-24 FW)Shige ADD-END

/*******************************************************************************
  タイプ : ファンクション
  機能   : 外部呼出し口
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_c5606q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  返値
    NUMBER : 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
FUNCTION fn_c5606q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2)
  RETURN NUMBER
IS

  v_exec_date         DATE;                     -- 作業用実行日
  v_ret_code          NUMBER(3);                -- 処理結果コード

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_c5606q_main';

  -- 開始ログを出力
  g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

  -- 入力引数ログ（会社コード）を出力
  g_buffer := '【パラメタ】CCN[' || p_ccn || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行日ログを出力
  v_exec_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【実行日】' || TO_CHAR(v_exec_date, 'YYYY-MM-DD');
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理（見積回答登録通知）
  pr_main(p_jobcode, p_ccn, v_ret_code);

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

    IF g_send_count > 0 THEN
      -- メール送信ありの場合はロールバック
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

END fn_c5606q_main;

FUNCTION fn_update_reply_notified_flag(
  p_ccn             IN  VARCHAR2,
  p_rfq_no          IN  VARCHAR2,
  p_detail_no_list  IN  t_detail_no_list)
  RETURN NUMBER
IS

  v_update_dtm      DATE := SYSDATE;

BEGIN
  
  FOR idx IN p_detail_no_list.FIRST .. p_detail_no_list.LAST
  LOOP
    UPDATE c_c222d
       SET reply_notified_date = TRUNC(v_update_dtm),
           reply_notified_flag = c_glovia_yes,
           lock_date = TRUNC(v_update_dtm),
           lock_time = TO_CHAR(v_update_dtm, c_lock_time_format),
           update_dtm = TO_CHAR(v_update_dtm, c_update_dtm_format),
           update_program = c_program_name,
           update_id = c_opr_bat
     WHERE ccn = p_ccn
       AND rfq_no = p_rfq_no
       AND rfq_detail_no = p_detail_no_list(idx);
  END LOOP;
  
  RETURN SQL%ROWCOUNT;
  
END fn_update_reply_notified_flag;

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

  -- DEBUG
  g_buffer := '【パラメータ】p_email_host[' || p_email_host || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_email_port[' || p_email_port || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_subject_format[' || p_subject_format || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_body_format[' || p_body_format || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_source_email[' || p_source_email || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_send_email[' || p_send_email || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_user_name[' || p_user_name || ']';
  write_debug_log();
  g_buffer := '【パラメータ】p_rfq_no[' || p_rfq_no || ']';
  write_debug_log();
  FOR idx IN p_detail_no_list.FIRST .. p_detail_no_list.LAST
  LOOP
    g_buffer := '【パラメータ】p_detail_no_list(' || idx || ') [' || p_detail_no_list(idx) || ']';
    write_debug_log();
  END LOOP;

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
  概要   : [見積データIF]から、見積回答登録日付に値あり、かつ、
           見積回答通知済フラグが'Y'以外の見積データを取得し、
           見積依頼担当者宛に通知メールを送信する。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode    : IN  ジョブコード
    p_ccn        : IN  会社コード
    p_ret_code   : OUT 処理結果コード（正常時: 0、異常時: 100）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode     IN  VARCHAR2,
  p_ccn         IN  VARCHAR2,
  p_ret_code    OUT NUMBER)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_email_host        VARCHAR2(40);             -- メールサーバホスト名
  v_email_port        NUMBER(6);                -- メールサーバポート番号
  v_source_email      VARCHAR2(40);             -- 送信元メールアドレス
  v_subject_format    VARCHAR2(80);             -- 件名フォーマット
  v_body_format       VARCHAR2(1024);           -- 本文フォーマット
  v_pre_rfq_no        VARCHAR2(10);             -- 見積依頼番号(前レコード)
  v_pre_mail_address  VARCHAR2(40);             -- 送信先メールアドレス(前レコード)
  v_pre_user_name     VARCHAR2(40);             -- 見積依頼担当者名(前レコード)
  v_detail_no_list    t_detail_no_list;         -- 明細番号リスト
  v_ret_code          NUMBER(3);                -- 処理結果コード
  v_update_count      NUMBER;                   -- 更新件数

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';
  -- 送信件数に0を設定
  g_send_count := 0;

  -- 見積回答登録通知メール情報取得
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
       AND c.notify_div = c_notify_div_reply;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      GOTO lb_skip;
  END;

  -- 2015-11-24 FW)Shige ADD-START Peve-039
  pr_mail_send_chk(p_ccn);
  -- 2015-11-24 FW)Shige ADD-END

  v_pre_rfq_no := c_glovia_null_string;
  FOR rec IN cu_c222d(p_ccn) LOOP

    IF v_pre_rfq_no = c_glovia_null_string THEN
      -- 最初のレコード
      v_pre_rfq_no := rec.rfq_no;
      v_pre_mail_address := rec.mail_address;
      v_pre_user_name := rec.user_name;
      v_detail_no_list(v_detail_no_list.COUNT) := rec.rfq_detail_no;
    ELSIF v_pre_rfq_no = rec.rfq_no THEN
      -- 同じ見積依頼番号
      v_detail_no_list(v_detail_no_list.COUNT) := rec.rfq_detail_no;
    ELSE
      -- 異なる見積依頼番号
      IF v_pre_mail_address IS NOT NULL THEN
        -- メールアドレスが未設定の場合は送信しない
        -- 見積回答登録通知メール送信
        pr_send_notify_email(
          p_email_host     => v_email_host,
          p_email_port     => v_email_port,
          p_subject_format => v_subject_format,
          p_body_format    => v_body_format,
          p_source_email   => v_source_email,
          p_send_email     => v_pre_mail_address,
          p_user_name      => v_pre_user_name,
          p_rfq_no         => v_pre_rfq_no,
          p_detail_no_list => v_detail_no_list
        );

        -- 送信件数を1加算
        g_send_count := g_send_count + 1;
      END IF;

      -- 見積回答登録通知更新
      v_update_count := fn_update_reply_notified_flag(p_ccn, v_pre_rfq_no, v_detail_no_list);

      -- 現レコードを前レコード情報として保持
      v_pre_rfq_no := rec.rfq_no;
      v_pre_mail_address := rec.mail_address;
      v_pre_user_name := rec.user_name;
      v_detail_no_list.DELETE;
      v_detail_no_list(v_detail_no_list.COUNT) := rec.rfq_detail_no;
    END IF;
    
  END LOOP;

  IF v_detail_no_list.COUNT > 0 AND v_pre_mail_address IS NOT NULL THEN
    -- 見積回答登録通知メール送信
    pr_send_notify_email(
      p_email_host     => v_email_host,
      p_email_port     => v_email_port,
      p_subject_format => v_subject_format,
      p_body_format    => v_body_format,
      p_source_email   => v_source_email,
      p_send_email     => v_pre_mail_address,
      p_user_name      => v_pre_user_name,
      p_rfq_no         => v_pre_rfq_no,
      p_detail_no_list => v_detail_no_list
      );
    -- 見積回答登録通知更新
    v_update_count := fn_update_reply_notified_flag(p_ccn, v_pre_rfq_no, v_detail_no_list);
      -- 送信件数を1加算
    g_send_count := g_send_count + 1;
  END IF;

<<lb_skip>>

  -- 処理件数（送信件数）ログを出力
  g_buffer := '【送信件数】' || TO_CHAR(g_send_count) || '件';
  c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  IF g_send_count > 0 THEN
    -- メール送信ありの場合はコミット
    COMMIT;
  END IF;

  -- ☆正常終了を設定
  p_ret_code := c_ret_code_ok;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

<<lb_error_exit>>
  
  IF g_send_count > 0 THEN
    -- メール送信ありの場合はロールバック
    ROLLBACK;
  END IF;

  --!★異常終了を設定
  p_ret_code := c_ret_code_error;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

END C_C5606Q;
/
