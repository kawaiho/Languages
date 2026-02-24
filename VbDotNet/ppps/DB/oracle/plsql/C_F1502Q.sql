CREATE OR REPLACE PACKAGE "C_F1502Q"
IS
  /****************************************************************************************
    タイプ : パッケージ
    機能   : 標準原価繰越処理
    概要   : 標準原価繰越処理を実行する。
    名前   : C_F1502Q
    履歴   :
      2015/03/03  H.SHIMIZU   新規作成  V1.1
      2016/05/07  FW)ITO      修正      V1.2
        1.  有効期間範囲チェックの修正
            システム日付(業務日付) ⇒ [パラメタ]原価適用日
      2018/05/07  FW)TATAMI   修正      V2.1
        1.  エラーログを出力するように修正
        2.  p_effbeg_dateの原価有効期間の比較をする際にTO_DATEで変換するように修正
  ****************************************************************************************/

  -- プロシージャ、関数宣言
  PROCEDURE pr_f1502q_main(
    p_jobcode           IN  VARCHAR2,       -- ジョブコード
    p_execute_datetime  IN  VARCHAR2,       -- 実行日時
    p_log_directory     IN  VARCHAR2,       -- ログ出力ディレクトリ
    p_ccn               IN  ccn.ccn%TYPE,   -- 会社コード
    p_condition         IN  VARCHAR2,       -- 繰越条件
    p_target            IN  VARCHAR2,       -- 対象
    p_effbeg_date       IN  VARCHAR2        -- 原価適用日
  );

END C_F1502Q;
/


CREATE OR REPLACE PACKAGE BODY "C_F1502Q" AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : 標準原価繰越
    概要   : 標準原価繰越の実行時チェック及び、全体繰越/差分繰越の
             振り分けを行う。
    名前   : C_F1502Q
    履歴   :
      2015-03-08  FW)SHIMIZU    新規作成  V1.001
      2016/05/07  FW)ITO        修正      V1.002
       1) 有効期間範囲チェックの修正
            システム日付(業務日付) ⇒ [パラメタ]原価適用日
  *******************************************************************************/

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8)  := 'C_F1502Q';
  c_messageid_freemsg     CONSTANT VARCHAR2(5)  := 'X000I';     -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5)  := 'X001I';     -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5)  := 'X002I';     -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5)  := 'X003I';     -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5)  := 'X009E';     -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5)  := 'X999E';     -- 例外時出力(出力後処理終了)
  c_log_ext               CONSTANT VARCHAR2(4)  := '.log';
  c_ret_code_ok           CONSTANT VARCHAR2(1)  := '0';         -- 正常終了
  c_ret_code_error        CONSTANT VARCHAR2(1)  := '2';         -- 異常終了
  c_glovia_null_string    CONSTANT VARCHAR2(1)  := ' ';         -- 空値（Glovia.com仕様）
  c_glovia_yes            CONSTANT VARCHAR2(1)  := 'Y';         -- 真値（Glovia.com仕様）
  c_flag_yes              CONSTANT VARCHAR2(1)  := 'Y';         -- フラグ真値
  c_flag_no               CONSTANT VARCHAR2(1)  := 'N';         -- フラグ偽値
  c_tg_costing            CONSTANT VARCHAR2(2)  := '06';        -- 処理グループ：原価
  c_bcr_type_ffs          CONSTANT VARCHAR2(3)  := 'FFS';       -- BCR種別：次々期
  c_bcr_type_ftr          CONSTANT VARCHAR2(3)  := 'FTR';       -- BCR種別：未来
  c_bcr_type_std          CONSTANT VARCHAR2(3)  := 'STD';       -- BCR種別：標準
  c_bcr_type_prv          CONSTANT VARCHAR2(3)  := 'PRV';       -- BCR種別：過去
  c_bcr_type_cur          CONSTANT VARCHAR2(3)  := 'CUR';       -- BCR種別：現在
  c_condition_all         CONSTANT VARCHAR2(3)  := 'ALL';       -- 繰越条件：全て繰越
  c_condition_diff        CONSTANT VARCHAR2(4)  := 'DIFF';      -- 繰越条件：差異ありのみ
  c_target_all            CONSTANT VARCHAR2(1)  := '1';         -- 対象：全体
  c_target_progress       CONSTANT VARCHAR2(1)  := '2';         -- 対象：仕掛品
  c_target_material       CONSTANT VARCHAR2(1)  := '3';         -- 対象：材料(直材/間材)
  c_prv_status_first      CONSTANT VARCHAR2(1)  := ' ';         -- 前回原価繰越状態：初回
  c_prv_status_material   CONSTANT VARCHAR2(1)  := '1';         -- 前回原価繰越状態：前回材料
  c_prv_status_all        CONSTANT VARCHAR2(1)  := '3';         -- 前回原価繰越状態：前回全体
  c_opr_bat               CONSTANT VARCHAR2(3)  := 'BAT';       -- オペレータID：バッチ処理

  -- グローバル変数
  g_debug_log             VARCHAR2(1)           := 'Y';         -- デバッグログ出力
  g_log_file_name         VARCHAR2(256);                        -- ログファイル名
  g_peve_date             DATE;                                 -- peve業務日付
  g_buffer                VARCHAR2(1024);                       -- 作業領域
  g_active_proc           CHAR(30);                             -- 実行中プロシジャ名

  -- 主処理
  PROCEDURE pr_main(
    p_jobcode       IN  VARCHAR2,     -- ジョブコード
    p_ccn           IN  ccn.ccn%TYPE, -- 会社コード
    p_condition     IN  VARCHAR2,     -- 繰越条件
    p_target        IN  VARCHAR2,     -- 対象
    p_effbeg_date   IN  VARCHAR2,     -- 原価適用日
    p_ret_code      OUT VARCHAR2      -- 処理結果コード
  );

  /*******************************************************************************
    タイプ : パッケージ
    機能   : 標準原価繰越処理
    概要   : 標準原価繰越処理を実行する。
    名前   : C_F1502Q
    履歴   :
      2015/03/03  H.SHIMIZU  新規作成  V1.001
  *******************************************************************************/
  PROCEDURE pr_f1502q_main(
    p_jobcode             IN  VARCHAR2,       -- ジョブコード
    p_execute_datetime    IN  VARCHAR2,       -- 実行日時
    p_log_directory       IN  VARCHAR2,       -- ログ出力ディレクトリ
    p_ccn                 IN  ccn.ccn%TYPE,   -- 会社コード
    p_condition           IN  VARCHAR2,       -- 繰越条件
    p_target              IN  VARCHAR2,       -- 対象
    p_effbeg_date         IN  VARCHAR2        -- 原価適用日
  )
  IS
    v_ret_code            VARCHAR2(1);        -- 処理結果コード
    v_save_active_proc    CHAR(30);           -- 退避実行中プロシジャ名
    v_effbeg_date         VARCHAR2(12);       -- 原価適用日ワーク
  BEGIN
    -- 実行中プロシジャ名を設定
    g_active_proc := 'pr_f1502q_main';

    -- 開始ログを出力
    g_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
    C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start, NULL);

    -- 原価適用日未設定時はSYSDATEを設定
    IF p_effbeg_date IS NULL THEN
      v_effbeg_date := TO_CHAR(SYSDATE, 'YYYY/MM/DD');
    ELSE
      v_effbeg_date := p_effbeg_date;
    END IF;

    -- 入力引数ログを出力
    g_buffer := '【パラメタ】 CCN         [' || p_ccn || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '【パラメタ】 CONDITION   [' || p_condition || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '【パラメタ】 TARGET      [' || p_target || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '【パラメタ】 EFFBEG_DATE [' || v_effbeg_date || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- peve業務日付ログを出力
    g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
    g_buffer := '【処理日】   ' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- 主処理（標準原価繰越）
    -- 全体の場合、差分に強制変更
    pr_main(p_jobcode, p_ccn, c_condition_diff, p_target, v_effbeg_date, v_ret_code);

    IF v_ret_code = c_ret_code_ok THEN
      -- 正常終了ログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    ELSE
      -- 異常終了ログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, SQLERRM);
      --c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    END IF;

    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      -- 例外異常終了ログを出力
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_sqlerr, NULL);
      ROLLBACK;

  END pr_f1502q_main;

  PROCEDURE write_debug_log
  IS
  BEGIN
    IF g_debug_log = c_flag_yes THEN
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '[DEBUG]' || g_buffer);
    END IF;
  END write_debug_log;

  FUNCTION get_process_id RETURN VARCHAR2
  IS
    v_process_id         VARCHAR2(8);
  BEGIN
    SELECT glovia_odom.u_nxtval('PROC')
    INTO   v_process_id
    FROM dual;

    RETURN v_process_id;

  END get_process_id;

  FUNCTION exists_rollup_material (
    p_ccn  ccn.ccn%TYPE
  ) RETURN VARCHAR2
  IS
    v_is_exists  VARCHAR2(1);
  BEGIN
    SELECT      c_flag_yes
    INTO        v_is_exists
    FROM        c_f103d f
    INNER JOIN  item_ccn i
      ON        i.ccn         = f.ccn
            AND i.item        = f.item
            AND i.revision    = f.revision
    LEFT JOIN   c_a105d a
      ON        a.ccn         = i.ccn
            AND a.item        = i.item
            AND a.revision    = i.revision
    WHERE       f.ccn         = p_ccn
            AND f.bcr_type    = c_bcr_type_ftr
            AND i.mat_supply  = c_glovia_yes
            AND (
                      i.make        = c_glovia_yes
                  OR  a.ven_payment = c_glovia_null_string
                )
            AND ROWNUM        = 1;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_is_exists := c_flag_no;
      RETURN v_is_exists;

  END exists_rollup_material;

  PROCEDURE add_f302d(
      p_process_id  c_f302d.process_id%TYPE
    , p_ccn         ccn.ccn%TYPE
    , p_condition   VARCHAR2
    , p_target      VARCHAR2
  )
  IS
    v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'add_f302d';

    -- 入力引数ログを出力
    g_buffer := 'p_process_id [' || p_process_id || ']';
    write_debug_log();
    g_buffer := 'p_ccn        [' || p_ccn || ']';
    write_debug_log();
    g_buffer := 'p_condition  [' || p_condition || ']';
    write_debug_log();
    g_buffer := 'p_target     [' || p_target || ']';
    write_debug_log();

    IF p_condition = c_condition_diff THEN
      -- 繰越条件：差分ありのみ
      IF p_target = c_target_all THEN
        -- 対象：全て
        INSERT
        INTO        c_f302d
                (
                    process_id
                  , ccn
                  , item
                  , revision
                )
        SELECT      p_process_id
                  , p_ccn
                  , f.item
                  , f.revision
        FROM        cost_itm f
        INNER JOIN  c_f103d f3
          ON        f.ccn = f3.ccn
                AND f.bcr_type = f3.bcr_type
                AND f.item = f3.item
                AND f.revision = f3.revision
                AND f.bcr_alt = f3.bcr_alt
                AND f3.comp_irregular = c_glovia_null_string
        LEFT JOIN   c_f103d f3_s
          ON        f3_s.ccn = f3.ccn
                AND f3_s.bcr_type = c_bcr_type_std
                AND f3_s.item = f3.item
                AND f3_s.revision = f3.revision
                AND f3_s.bcr_alt = f3.bcr_alt
        INNER JOIN  item_ccn i
          ON        i.ccn = f.ccn
                AND i.item = f.item
                AND i.revision = f.revision
        WHERE       f.ccn = p_ccn
                AND f.bcr_type = c_bcr_type_ftr
                AND f.bcr_alt = c_glovia_null_string
                AND (
                          (
                                (f3_s.SELF_VA_COST20 <> f3.SELF_VA_COST20)
                            OR  (f3_s.SELF_VA_COST20 IS NULL AND f3.SELF_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SELF_VA_COST20 IS NOT NULL AND f3.SELF_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.COMP_VA_COST20 <> f3.COMP_VA_COST20)
                            OR  (f3_s.COMP_VA_COST20 IS NULL AND f3.COMP_VA_COST20 IS NOT NULL)
                            OR  (f3_s.COMP_VA_COST20 IS NOT NULL AND f3.COMP_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.SUM_VA_COST20 <> f3.SUM_VA_COST20)
                            OR  (f3_s.SUM_VA_COST20 IS NULL AND f3.SUM_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SUM_VA_COST20 IS NOT NULL AND f3.SUM_VA_COST20 IS NULL)
                          )
                    );
      ELSIF p_target = c_target_progress THEN
        -- 対象：仕掛品
        INSERT
        INTO        c_f302d
                (
                    process_id
                  , ccn
                  , item
                  , revision
                )
        SELECT      p_process_id
                  , p_ccn
                  , f.item
                  , f.revision
        FROM        cost_itm f
        INNER JOIN  c_f103d f3
          ON        f.ccn             = f3.ccn
                AND f.bcr_type        = f3.bcr_type
                AND f.item            = f3.item
                AND f.revision        = f3.revision
                AND f.bcr_alt         = f3.bcr_alt
                AND f3.comp_irregular = c_glovia_null_string
        LEFT JOIN   c_f103d f3_s
          ON        f3_s.ccn          = f3.ccn
                AND f3_s.bcr_type     = c_bcr_type_std
                AND f3_s.item         = f3.item
                AND f3_s.revision     = f3.revision
                AND f3_s.bcr_alt      = f3.bcr_alt
        INNER JOIN  item_ccn i
          ON        i.ccn             = f.ccn
                AND i.item            = f.item
                AND i.revision        = f.revision
        WHERE       f.ccn             = p_ccn
                AND f.bcr_type        = c_bcr_type_ftr
                AND f.bcr_alt         = c_glovia_null_string
                AND (
                          i.make      = c_glovia_yes
                      OR  (
                                i.make    = c_glovia_null_string
                            AND EXISTS  (
                                          SELECT      1
                                          FROM        bom b
                                          INNER JOIN  item_ccn c
                                            ON        c.ccn       = b.ccn
                                                  AND c.item      = b.comp_item
                                                  AND c.revision  = b.comp_rev
                                          INNER JOIN  c_a105d a
                                            ON        a.ccn       = c.ccn
                                                  AND a.item      = c.item
                                                  AND a.revision  = c.revision
                                          WHERE       b.ccn       = f.ccn
                                                  AND b.bcr_type  = c_bcr_type_cur
                                                  AND b.item      = f.item
                                                  AND b.revision  = f.revision
                                                  AND b.bcr_alt   = f.bcr_alt
                                                  AND (
                                                            c.mat_supply  = c_glovia_yes
                                                        AND a.ven_payment = c_glovia_null_string
                                                      )
                                        )
                          )
                    )
                AND (
                          (
                                (f3_s.SELF_VA_COST20 <> f3.SELF_VA_COST20)
                            OR  (f3_s.SELF_VA_COST20 IS NULL AND f3.SELF_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SELF_VA_COST20 IS NOT NULL AND f3.SELF_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.COMP_VA_COST20 <> f3.COMP_VA_COST20)
                            OR  (f3_s.COMP_VA_COST20 IS NULL AND f3.COMP_VA_COST20 IS NOT NULL)
                            OR  (f3_s.COMP_VA_COST20 IS NOT NULL AND f3.COMP_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.SUM_VA_COST20 <> f3.SUM_VA_COST20)
                            OR  (f3_s.SUM_VA_COST20 IS NULL AND f3.SUM_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SUM_VA_COST20 IS NOT NULL AND f3.SUM_VA_COST20 IS NULL)
                          )
                    );
      ELSIF p_target = c_target_material THEN
        -- 対象：材料(直材/間材)
        INSERT
        INTO        c_f302d
                (
                    process_id
                  , ccn
                  , item
                  , revision
                )
        SELECT      p_process_id
                  , p_ccn
                  , f.item
                  , f.revision
        FROM        cost_itm f
        INNER JOIN  c_f103d f3
          ON        f.ccn             = f3.ccn
                AND f.bcr_type        = f3.bcr_type
                AND f.item            = f3.item
                AND f.revision        = f3.revision
                AND f.bcr_alt         = f3.bcr_alt
                AND f3.comp_irregular = c_glovia_null_string
        LEFT JOIN   c_f103d f3_s
          ON        f3_s.ccn          = f3.ccn
                AND f3_s.bcr_type     = c_bcr_type_std
                AND f3_s.item         = f3.item
                AND f3_s.revision     = f3.revision
                AND f3_s.bcr_alt      = f3.bcr_alt
        INNER JOIN  item_ccn i
          ON        i.ccn             = f.ccn
                AND i.item            = f.item
                AND i.revision        = f.revision
        WHERE       f.ccn             = p_ccn
                AND f.bcr_type        = c_bcr_type_ftr
                AND f.bcr_alt         = c_glovia_null_string
                AND i.make            = c_glovia_null_string
                AND NOT EXISTS  (
                                  SELECT      1
                                  FROM        bom b
                                  INNER JOIN  item_ccn c
                                    ON        c.ccn         = b.ccn
                                          AND c.item        = b.comp_item
                                          AND c.revision    = b.comp_rev
                                  INNER JOIN  c_a105d a
                                    ON        a.ccn         = c.ccn
                                          AND a.item        = c.item
                                          AND a.revision    = c.revision
                                  WHERE       b.ccn         = f.ccn
                                          AND b.bcr_type    = c_bcr_type_cur
                                          AND b.item        = f.item
                                          AND b.revision    = f.revision
                                          AND b.bcr_alt     = f.bcr_alt
                                          AND c.mat_supply  = c_glovia_yes
                                          AND a.ven_payment = c_glovia_null_string
                                )
                AND (
                          (
                                (f3_s.SELF_VA_COST20 <> f3.SELF_VA_COST20)
                            OR  (f3_s.SELF_VA_COST20 IS NULL AND f3.SELF_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SELF_VA_COST20 IS NOT NULL AND f3.SELF_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.COMP_VA_COST20 <> f3.COMP_VA_COST20)
                            OR  (f3_s.COMP_VA_COST20 IS NULL AND f3.COMP_VA_COST20 IS NOT NULL)
                            OR  (f3_s.COMP_VA_COST20 IS NOT NULL AND f3.COMP_VA_COST20 IS NULL)
                          )
                      OR  (
                                (f3_s.SUM_VA_COST20 <> f3.SUM_VA_COST20)
                            OR  (f3_s.SUM_VA_COST20 IS NULL AND f3.SUM_VA_COST20 IS NOT NULL)
                            OR  (f3_s.SUM_VA_COST20 IS NOT NULL AND f3.SUM_VA_COST20 IS NULL)
                          )
                    );
      END IF;
    END IF;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  END add_f302d;

  PROCEDURE del_f302d (
    p_process_id  c_f302d.process_id%TYPE
  )
  IS
    v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
    v_exist_f302d       VARCHAR2(1);              -- 作業用[標準原価繰越(品目)ワーク]存在フラグ
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc  :=  g_active_proc;
    g_active_proc       :=  'del_f302d';

    -- 入力引数ログを出力
    g_buffer := 'p_process_id [' || p_process_id || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- [標準原価繰越(品目)ワーク] 存在確認
    BEGIN
      SELECT  c_glovia_yes
      INTO    v_exist_f302d
      FROM    c_f302d f
      WHERE   f.process_id  = p_process_id
          AND ROWNUM        = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_exist_f302d := c_glovia_null_string;
    END;

    IF v_exist_f302d = c_glovia_yes THEN
      DELETE
      FROM    c_f302d f
      WHERE   f.process_id = p_process_id;
    END IF;

    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  END del_f302d;

  PROCEDURE clear_doing_flag(
    p_rowid     ROWID
  )
  IS
  BEGIN
    UPDATE  ccn c
    SET     c.user_alpha1 = c_glovia_null_string || SUBSTR(c.user_alpha1, 2)
    WHERE   ROWID = p_rowid;
  END clear_doing_flag;

  FUNCTION get_current_year_first_day(
    p_peve_date DATE
  ) RETURN VARCHAR2
  IS
    v_year  NUMBER(4);
    v_month NUMBER(2);
  BEGIN
    v_year  :=  EXTRACT(YEAR FROM p_peve_date);
    v_month :=  EXTRACT(MONTH FROM p_peve_date);
    IF v_month < 4 THEN
      RETURN TO_CHAR(v_year - 1) || '0401';
    ELSE
      RETURN TO_CHAR(v_year) || '0401';
    END IF;
  END get_current_year_first_day;

  FUNCTION get_current_year_last_day(
    p_peve_date DATE
  ) RETURN VARCHAR2
  IS
    v_year  NUMBER(4);
    v_month NUMBER(2);
  BEGIN
    v_year  :=  EXTRACT(YEAR FROM p_peve_date);
    v_month :=  EXTRACT(MONTH FROM p_peve_date);
    IF v_month < 4 THEN
      RETURN TO_CHAR(v_year) || '0331';
    ELSE
      RETURN TO_CHAR(v_year + 1) || '0331';
    END IF;
  END get_current_year_last_day;

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 主処理
    概要   : 引数のエラーチェックを行い、原価繰越処理を呼び出す。
             ※原価繰越処理は、その中でCOMMITを行っている。
    名前   : pr_main
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_jobcode     : IN  ジョブコード
      p_ccn         : IN  会社コード
      p_condition   : IN  繰越条件
      p_target      : IN  対象
      p_effbeg_date : IN  原価適用日
      p_ret_code    : OUT 処理結果コード（正常時: 0、異常時: 2）
  *******************************************************************************/
  PROCEDURE pr_main(
    p_jobcode       IN  VARCHAR2,     -- ジョブコード
    p_ccn           IN  ccn.ccn%TYPE, -- 会社コード
    p_condition     IN  VARCHAR2,     -- 繰越条件
    p_target        IN  VARCHAR2,     -- 対象
    p_effbeg_date   IN  VARCHAR2,     -- 原価適用日
    p_ret_code      OUT VARCHAR2      -- 処理結果コード
  )
  IS
    v_ftr_eligible_for_roll_over  ccn.ftr_eligible_for_roll_over%TYPE;  -- 原価繰越フラグ
    v_secure_beg_date     ccn_tg.secure_beg_date%TYPE;                  -- 有効期間開始日
    v_secure_end_date     ccn_tg.secure_end_date%TYPE;                  -- 有効期間終了日
    v_is_exists_material  VARCHAR2(1);                                  -- 材料繰越存在フラグ
    v_save_active_proc    CHAR(30);                                     -- 退避実行中プロシジャ名
    v_process_id          c_f302d.process_id%TYPE;                      -- プロセスID
    v_ccn_rowid           ROWID;                                        -- 会社ROWID
    v_ffs_error_id        CCN.ffs_error_rollup_id%TYPE;                 -- FFSエラーID
    v_ftr_error_id        CCN.ftr_error_rollup_id%TYPE;                 -- FTRエラーID
    v_net_chg             CCN.net_chg_cost_rollup_active%TYPE;
    v_prv_status          VARCHAR2(1);                                  -- 前回繰越ステータス
    v_prv_date            VARCHAR2(8);                                  -- 前回繰越日
    v_cur_year_first_day  DATE;                                         -- 今年度開始日
    v_cur_year_last_day   DATE;                                         -- 今年度最終日
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    v_save_active_proc := g_active_proc;
    g_active_proc := 'pr_main';

    -- 入力引数ログを出力
    g_buffer := 'p_jobcode      [' || p_jobcode || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'p_ccn          [' || p_ccn || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'p_condition    [' || p_condition || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'p_target       [' || p_target || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'p_effbeg_date  [' || p_effbeg_date || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- プロセスIDを取得
    v_process_id := get_process_id();
    g_buffer := 'v_process_id   [' || v_process_id || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- [会社コード] から繰越情報を取得
    BEGIN
      SELECT  ROWID
            , c.ftr_eligible_for_roll_over
            , c.ffs_error_rollup_id
            , c.ftr_error_rollup_id
            , DECODE(c.net_chg_cost_rollup_active, c_glovia_null_string, c_flag_no, c_flag_yes)
            , SUBSTR(c.user_alpha1, 3, 8)
            , SUBSTR(c.user_alpha1, 2, 1)
      INTO    v_ccn_rowid
            , v_ftr_eligible_for_roll_over
            , v_ffs_error_id
            , v_ftr_error_id
            , v_net_chg
            , v_prv_date
            , v_prv_status
      FROM    ccn c
      WHERE   c.ccn = p_ccn;

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        g_buffer := '【エラー情報】[E0002] 会社コードが[会社コード]に見つかりません。';
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --!★異常終了を設定（この場合は実行中フラグをクリアできない）
        p_ret_code := c_ret_code_error;
        GOTO lb_exit;

    END;

    -- 原価繰越ができない場合
    IF v_ftr_eligible_for_roll_over != 'Y' THEN
      g_buffer := '【エラー情報】[E0153] 原価繰越で翌期原価（FTR）が利用できません。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      -- ★異常終了を設定
      p_ret_code := c_ret_code_error;
      GOTO lb_clear_running_flg;
    END IF;

    -- [会社コード処理グループ] から有効期間情報を取得
    BEGIN
      SELECT  c.secure_beg_date
            , c.secure_end_date
      INTO    v_secure_beg_date
            , v_secure_end_date
      FROM    ccn_tg c
      WHERE   c.ccn         = p_ccn
          AND c.ccn_tg_seq  = c_tg_costing;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        g_buffer := '【エラー情報】[E0118] 会社コードが[会社コード処理グループ]に見つかりません。';
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        -- ★異常終了を設定
        p_ret_code := c_ret_code_error;
        GOTO lb_clear_running_flg;
    END;

    -- 処理日付が有効期間外の場合
    IF TO_DATE(p_effbeg_date, 'YYYY/MM/DD') NOT BETWEEN v_secure_beg_date AND v_secure_end_date THEN
      g_buffer := '【エラー情報】[E0071] 処理日が有効期間外です。';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      -- ★異常終了を設定
      p_ret_code := c_ret_code_error;
      GOTO lb_clear_running_flg;
    END IF;

    -- 実行日から年度開始日を取得
    v_cur_year_first_day := get_current_year_first_day(g_peve_date);
    -- 実行日から年度終了日を取得
    v_cur_year_last_day := get_current_year_last_day(g_peve_date);

    IF v_prv_date is NULL THEN
      v_prv_date := v_cur_year_first_day - 1;
    END IF;

    g_buffer := 'v_prv_date     [' || v_prv_date || ']';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    -- 前回繰越実行日が今年度の範囲外の場合
    IF NOT (v_prv_date BETWEEN v_cur_year_first_day AND v_cur_year_last_day) THEN
      v_prv_status := c_glovia_null_string;
    END IF;

    g_buffer := 'v_prv_status  [' || v_prv_status || ']';
    write_debug_log();

    IF p_condition = c_condition_all THEN
      IF v_prv_status = c_prv_status_first THEN
        IF p_condition = c_condition_all THEN
          IF p_target = c_target_progress THEN
            g_buffer := '【エラー情報】[E0275] 仕掛品指定時は、先に材料の繰越を行ってください。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            -- ★異常終了を設定
            p_ret_code := c_ret_code_error;
            GOTO lb_clear_running_flg;
          END IF;
        ELSIF p_condition = c_condition_diff THEN
          g_buffer := '【エラー情報】[E0277] 差分は、全体繰越後に行ってください。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          -- ★異常終了を設定
          p_ret_code := c_ret_code_error;
          GOTO lb_clear_running_flg;
        END IF;
      ELSIF v_prv_status = c_prv_status_material THEN
        IF p_condition = c_condition_diff THEN
          IF p_target = c_target_material OR p_target = c_target_all THEN
            g_buffer := '【エラー情報】[E0276] 材料繰越後は、仕掛品を繰越してください。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            -- ★異常終了を設定
            p_ret_code := c_ret_code_error;
            GOTO lb_clear_running_flg;
          END IF;
        ELSIF p_condition = c_condition_diff THEN
          g_buffer := '【エラー情報】[E0277] 差分は、全体繰越後に行ってください。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          -- ★異常終了を設定
          p_ret_code := c_ret_code_error;
          GOTO lb_clear_running_flg;
        END IF;
      END IF;
    END IF;

    -- 処理対象品目を処理対象ワークテーブルに追加
    add_f302d(v_process_id, p_ccn, p_condition, p_target);

    --!▼●■●ここまでに更新処理をするような修正をした場合には、
    --!        COMMITのタイミングについて考え直す必要がある。

    -- 標準原価に変更がある品目を[標準単価履歴]に登録
    MERGE
    INTO    c_a203d a
    USING (
            SELECT    i.item
                    , i.revision
                    , j.item_cost21 AS std_item_cost21
                    , j.user_num3   AS std_buy_item_cost
            FROM      cost_itm j
                    , cost_itm i
            WHERE     i.ccn         =   p_ccn
                  AND i.bcr_type    =   c_bcr_type_ftr
                  AND i.bcr_alt     =   c_glovia_null_string
                  AND j.ccn         =   i.ccn
                  AND j.bcr_type    =   c_bcr_type_std
                  AND j.item        =   i.item
                  AND j.revision    =   i.revision
                  AND j.bcr_alt     =   i.bcr_alt
                  AND j.user_num3   !=  i.user_num3
                  AND EXISTS  (
                                SELECT  1
                                FROM    c_f302d w
                                WHERE   w.process_id = v_process_id
                                    AND w.ccn        = i.ccn
                                    AND w.item       = i.item
                                    AND w.revision   = i.revision
                              )
          ) v
      ON  (
                      a.ccn         = p_ccn
                  AND a.item        = v.item
                  AND a.revision    = v.revision
                  AND a.switch_date = g_peve_date
          )
    WHEN MATCHED THEN
      UPDATE
      SET       a.old_price      = v.std_item_cost21
              , a.user_num3      = v.std_buy_item_cost
              , a.lock_date      = TRUNC(SYSDATE)
              , a.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')
              , a.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
              , a.update_program = c_program_name
              , a.update_id      = c_opr_bat
    WHEN NOT MATCHED THEN
      INSERT  (
                  ccn
                , item
                , revision
                , switch_date
                , old_price
                , user_num3
                , lock_date
                , lock_time
                , insert_dtm
                , insert_program
                , insert_id
                , update_dtm
                , update_program
                , update_id
              )
      VALUES  (
                  p_ccn
                , v.item
                , v.revision
                , g_peve_date
                , v.std_item_cost21
                , v.std_buy_item_cost
                , TRUNC(SYSDATE)
                , TO_CHAR(SYSDATE, 'HH24MISS')
                , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                , c_program_name
                , c_opr_bat
                , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')
                , c_program_name
                , c_opr_bat
              );

    -- FTRからSTDに原価繰越（COMMITも行っている）
    --  IF p_condition = c_condition_all THEN
    C_F1503Q.ctcrovu_main(
        p_ccn          => p_ccn
      , p_from_bcr     => c_bcr_type_ftr
      , p_as_of_date   => TO_CHAR(g_peve_date, 'MMDDYYYY')
      , p_bom_rtg      => c_glovia_null_string
      , p_opr          => c_opr_bat
      , p_net_chg      => v_net_chg
      , p_target       => p_target
      , p_effbeg_date  => p_effbeg_date
      , p_process_id   => v_process_id
      , p_ccn_rowid    => v_ccn_rowid
      , p_ffs_error_id => v_ffs_error_id
      , p_ftr_error_id => v_ftr_error_id
    );
    --  END IF;

    -- ☆正常終了を設定
    p_ret_code := c_ret_code_ok;

    <<lb_clear_running_flg>>
    -- 原価繰越実行中フラグをクリア
    clear_doing_flag(v_ccn_rowid);

    -- 標準原価繰越(品目)ワークを削除
    del_f302d(v_process_id);

    COMMIT;

    <<lb_exit>>
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, SQLERRM);
      ROLLBACK;
      BEGIN
        -- 原価繰越実行中フラグをクリア
        clear_doing_flag(v_ccn_rowid);
        -- 標準原価繰越(品目)ワークを削除
        del_f302d(v_process_id);
        COMMIT;
      EXCEPTION
        WHEN OTHERS THEN
          NULL;
      END;
  END pr_main;

END C_F1502Q;
/
