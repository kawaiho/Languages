CREATE OR REPLACE PACKAGE GLOVIA.C_F1503Q
IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 標準原価繰越処理(全体)
  概要   : 標準原価繰越処理(全体)を実行する。
  名前   : C_F1503Q
  履歴   :
    2015/03/03  H.SHIMIZU  新規作成  V1.001
*******************************************************************************/

  -- プロシージャ、関数宣言
PROCEDURE ctcrovu_main (
  p_ccn          ccn.ccn%TYPE,
  p_from_bcr     bom.bcr_type%TYPE,
  p_as_of_date   VARCHAR2,
  p_bom_rtg      CHAR,
  p_opr          mm_fin.usr_%TYPE,
  p_net_chg      VARCHAR2,
  p_target       VARCHAR2,
  p_effbeg_date  VARCHAR2,
  p_process_id   c_f302d.process_id%TYPE,
  p_ccn_rowid    ROWID,
  p_ffs_error_id CCN.ffs_error_rollup_id%TYPE,
  p_ftr_error_id CCN.ftr_error_rollup_id%TYPE
  );
                                                                        
END C_F1503Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_F1503Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 標準原価繰越(全体)
  概要   : BCR種別＇STD＇（標準）の原価品目情報、部品表情報、工順情報、
           コストセンタレート、標準原価積上情報を、BCR種別＇PRV＇（前期）に複写し、
           BCR種別＇FTR＇（翌期）の原価品目情報、部品表情報、工順情報、
           コストセンタレート、標準原価積上情報を、BCR種別＇STD＇に複写する。
  名前   : C_F1503Q
  履歴   :
    2015-03-26  FW)SHIMIZU    新規作成  V1.001
*******************************************************************************/

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8) := 'C_F1503Q';
  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5) := 'X003I';  -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)
  c_log_ext               CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok           CONSTANT VARCHAR2(1) := '0';      -- 正常終了
  c_ret_code_error        CONSTANT VARCHAR2(1) := '2';      -- 異常終了
  c_glovia_null_string    CONSTANT VARCHAR2(1) := ' ';      -- 空値（Glovia.com仕様）
  c_glovia_yes            CONSTANT VARCHAR2(1) := 'Y';      -- 真値（Glovia.com仕様）
  c_flag_yes              CONSTANT VARCHAR2(1) := 'Y';      -- フラグ真値
  c_flag_no               CONSTANT VARCHAR2(1) := 'N';      -- フラグ偽値
  c_tg_costing            CONSTANT VARCHAR2(2) := '06';     -- 処理グループ：原価
  c_bcr_type_ffs          CONSTANT VARCHAR2(3) := 'FFS';    -- BCR種別：次々期
  c_bcr_type_ftr          CONSTANT VARCHAR2(3) := 'FTR';    -- BCR種別：次期
  c_bcr_type_std          CONSTANT VARCHAR2(3) := 'STD';    -- BCR種別：標準
  c_bcr_type_prv          CONSTANT VARCHAR2(3) := 'PRV';    -- BCR種別：過去
  c_bcr_type_cur          CONSTANT VARCHAR2(3) := 'CUR';    -- BCR種別：現在
  c_bcr_type_ftr_01       CONSTANT VARCHAR2(3) := 'F01';    -- BCR種別：次期（材料退避用）
  c_bcr_type_std_01       CONSTANT VARCHAR2(3) := 'S01';    -- BCR種別：標準（材料退避用）
  c_condition_all         CONSTANT VARCHAR2(3) := 'ALL';    -- 繰越条件：全て繰越
  c_condition_diff        CONSTANT VARCHAR2(4) := 'DIFF';   -- 繰越条件：差異ありのみ
  c_target_all            CONSTANT VARCHAR2(1) := '1';      -- 対象：全体
  c_target_progress       CONSTANT VARCHAR2(1) := '2';      -- 対象：仕掛品
  c_target_material       CONSTANT VARCHAR2(1) := '3';      -- 対象：材料(直材/間材)
  c_opr_bat               CONSTANT VARCHAR2(3) := 'BAT';    -- オペレータID：バッチ処理

  -- グローバル変数
  g_debug_log           VARCHAR2(1) := 'Y';           -- デバッグログ出力
  g_buffer              VARCHAR2(1024);               -- 作業領域
  g_active_proc         CHAR(30);                     -- 実行中プロシジャ名
  g_process_id          c_f302d.process_id%TYPE;      -- プロセスID
  g_target		VARCHAR2(1);                  -- 対象
  -- 原価繰越処理グローバル変数
  g_error_id            CCN.ftr_error_rollup_id%TYPE;
  g_ccn                 CCN.CCN%TYPE ;
  g_as_of_date          DATE;
  g_bom_rtg             VARCHAR2(1) ;
  g_ok_date             DATE := TO_DATE('01/01/1800', 'MM/DD/YYYY') ;
  g_del_cond            CHAR(1) := 'N' ;
  g_final_step          CHAR;
  g_net_chg             CCN.net_chg_cost_rollup_active%TYPE;
  g_fin_detail          CHAR;
  g_small_date          CONSTANT DATE := TO_DATE('01011800','MMDDYYYY');
  g_big_date            CONSTANT DATE := TO_DATE('12314000','MMDDYYYY');
  g_mm_fin_seq          MM_FIN.mm_fin_seq%TYPE;
  g_msg                 VARCHAR2(255) ;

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
  p_ccn  ccn.ccn%TYPE) RETURN VARCHAR2
IS

  v_is_exists  VARCHAR2(1);

BEGIN

  SELECT c_flag_yes
    INTO v_is_exists
    FROM c_f103d f
   INNER JOIN item_ccn i
      ON i.ccn = f.ccn
     AND i.item = f.item
     AND i.revision = f.revision
   LEFT JOIN c_a105d a
      ON a.ccn = i.ccn
     AND a.item = i.item
     AND a.revision = i.revision
   WHERE f.ccn = p_ccn
     AND f.bcr_type = c_bcr_type_ftr
     AND i.mat_supply = c_glovia_yes
     AND (i.make = c_glovia_yes OR a.ven_payment = c_glovia_null_string)
     AND ROWNUM = 1;

  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_is_exists := c_flag_no;

  RETURN v_is_exists;

END exists_rollup_material;

PROCEDURE del_f302d (
  p_process_id c_f302d.process_id%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f302d       VARCHAR2(1);              -- 作業用[標準原価繰越(品目)ワーク]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_f302d';

  -- 入力引数ログを出力
  g_buffer := 'p_process_id[' || p_process_id || ']';
  write_debug_log();

  -- [標準原価繰越(品目)ワーク] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f302d
      FROM c_f302d f
     WHERE f.process_id = p_process_id
       AND ROWNUM       = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f302d := c_glovia_null_string;
  END;

  IF v_exist_f302d = c_glovia_yes THEN
    DELETE
      FROM c_f302d f
     WHERE f.process_id = p_process_id;
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_f302d;

PROCEDURE del_f103d (
  p_ccn        CCN.CCN%TYPE,
  p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f103d       VARCHAR2(1);              -- 作業用[標準原価積上情報]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_f103d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  -- [標準原価積上情報] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f103d
      FROM c_f103d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND ((g_del_cond = 'N') OR
            ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt ) > 0)))
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f103d := c_glovia_null_string;
  END;

  IF v_exist_f103d = c_glovia_yes THEN
    DELETE
      FROM c_f103d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND ((g_del_cond = 'N') OR
            ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt ) > 0)));
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_f103d;

PROCEDURE del_f104d (
  p_ccn        CCN.CCN%TYPE,
  p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f104d       VARCHAR2(1);              -- 作業用[標準原価積上(内訳)情報]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_f104d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  -- [標準原価積上(内訳)情報] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f104d
      FROM c_f104d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND ((g_del_cond = 'N') OR
            ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt ) > 0)))
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f104d := c_glovia_null_string;
  END;

  IF v_exist_f104d = c_glovia_yes THEN
    DELETE
      FROM c_f104d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND ((g_del_cond = 'N') OR
            ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt ) > 0)));
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_f104d;

PROCEDURE del_f108d (
  p_ccn        CCN.CCN%TYPE,
  p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_exist_f108d       VARCHAR2(1);              -- 作業用[標準付加価値補正情報]存在フラグ

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_f108d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  -- [標準付加価値補正情報] 存在確認
  BEGIN
    SELECT c_glovia_yes
      INTO v_exist_f108d
      FROM c_f108d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND g_del_cond = 'N'
       AND ROWNUM     = 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_exist_f108d := c_glovia_null_string;
  END;

  IF v_exist_f108d = c_glovia_yes THEN
    DELETE
      FROM c_f108d f
     WHERE f.ccn      = p_ccn
       AND f.bcr_type = p_bcr_type
       AND g_del_cond = 'N';
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_f108d;

FUNCTION copy_f103d (
  p_ccn      CCN.CCN%TYPE,
  p_from_bcr BOM.bcr_type%TYPE,
  p_to_bcr   BOM.bcr_type%TYPE,
  p_effbeg_date c_f103d.cost_asof%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_f103d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();
  g_buffer := 'p_effbeg_date[' || p_effbeg_date || ']';
  write_debug_log();
  
  INSERT INTO c_f103d (
    CCN, BCR_TYPE, ITEM, REVISION, BCR_ALT, COST_ASOF, COMP_IRREGULAR,
    SELF_VA_COST1, SELF_VA_COST2, SELF_VA_COST3, SELF_VA_COST4, SELF_VA_COST5,
    SELF_VA_COST6, SELF_VA_COST7, SELF_VA_COST8, SELF_VA_COST9, SELF_VA_COST10,
    SELF_VA_COST11, SELF_VA_COST12, SELF_VA_COST13, SELF_VA_COST14, SELF_VA_COST15,
    SELF_VA_COST16, SELF_VA_COST17, SELF_VA_COST18, SELF_VA_COST19, SELF_VA_COST20,
    COMP_VA_COST1, COMP_VA_COST2, COMP_VA_COST3, COMP_VA_COST4, COMP_VA_COST5,
    COMP_VA_COST6, COMP_VA_COST7, COMP_VA_COST8, COMP_VA_COST9, COMP_VA_COST10,
    COMP_VA_COST11, COMP_VA_COST12, COMP_VA_COST13, COMP_VA_COST14, COMP_VA_COST15,
    COMP_VA_COST16, COMP_VA_COST17, COMP_VA_COST18, COMP_VA_COST19, COMP_VA_COST20,
    SUM_VA_COST1, SUM_VA_COST2, SUM_VA_COST3, SUM_VA_COST4, SUM_VA_COST5,
    SUM_VA_COST6, SUM_VA_COST7, SUM_VA_COST8, SUM_VA_COST9, SUM_VA_COST10,
    SUM_VA_COST11, SUM_VA_COST12, SUM_VA_COST13, SUM_VA_COST14, SUM_VA_COST15,
    SUM_VA_COST16, SUM_VA_COST17, SUM_VA_COST18, SUM_VA_COST19, SUM_VA_COST20,
    USER_ALPHA1, USER_ALPHA2, USER_ALPHA3, USER_NUM1, USER_NUM2, USER_NUM3,
    USER_DATE, USER_TIME, LOCK_DATE, LOCK_TIME,
    INSERT_DTM, INSERT_PROGRAM, INSERT_ID,
    UPDATE_DTM, UPDATE_PROGRAM, UPDATE_ID)
  (SELECT p_ccn,
          p_to_bcr, f.item, f.revision, f.bcr_alt, DECODE(p_from_bcr, 'FTR', p_effbeg_date, f.cost_asof), f.comp_irregular,
          f.self_va_cost1, f.self_va_cost2, f.self_va_cost3, f.self_va_cost4, f.self_va_cost5,
          f.self_va_cost6, f.self_va_cost7, f.self_va_cost8, f.self_va_cost9, f.self_va_cost10,
          f.self_va_cost11, f.self_va_cost12, f.self_va_cost13, f.self_va_cost14, f.self_va_cost15,
          f.self_va_cost16, f.self_va_cost17, f.self_va_cost18, f.self_va_cost19, f.self_va_cost20,
          f.comp_va_cost1, f.comp_va_cost2, f.comp_va_cost3, f.comp_va_cost4, f.comp_va_cost5,
          f.comp_va_cost6, f.comp_va_cost7, f.comp_va_cost8, f.comp_va_cost9, f.comp_va_cost10,
          f.comp_va_cost11, f.comp_va_cost12, f.comp_va_cost13, f.comp_va_cost14, f.comp_va_cost15,
          f.comp_va_cost16, f.comp_va_cost17, f.comp_va_cost18, f.comp_va_cost19, f.comp_va_cost20,
          f.sum_va_cost1, f.sum_va_cost2, f.sum_va_cost3, f.sum_va_cost4, f.sum_va_cost5,
          f.sum_va_cost6, f.sum_va_cost7, f.sum_va_cost8, f.sum_va_cost9, f.sum_va_cost10,
          f.sum_va_cost11, f.sum_va_cost12, f.sum_va_cost13, f.sum_va_cost14, f.sum_va_cost15,
          f.sum_va_cost16, f.sum_va_cost17, f.sum_va_cost18, f.sum_va_cost19, f.sum_va_cost20,
          f.user_alpha1, f.user_alpha2, f.user_alpha3, f.user_num1, f.user_num2, f.user_num3,
          f.user_date, f.user_time, TRUNC( SYSDATE ), TO_CHAR( SYSDATE, 'HH24MISS' ),
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat,
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat
     FROM c_f103d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_from_bcr
      AND (p_from_bcr != 'FTR'
        OR f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)
      AND EXISTS (
            SELECT *
              FROM c_f302d w
             WHERE w.process_id = g_process_id
               AND w.ccn        = f.ccn
               AND w.item       = f.item
               AND w.revision   = f.revision)
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  -- 追加件数を返す
  RETURN SQL%ROWCOUNT;

END copy_f103d;

FUNCTION copy_f104d (
  p_ccn      CCN.CCN%TYPE,
  p_from_bcr BOM.bcr_type%TYPE,
  p_to_bcr   BOM.bcr_type%TYPE,
  p_effbeg_date c_f104d.cost_asof%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_f104d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();
  g_buffer := 'p_effbeg_date[' || p_effbeg_date || ']';
  write_debug_log();
  
  INSERT INTO c_f104d (
    CCN, BCR_TYPE, ITEM, REVISION, BCR_ALT, COST_ASOF, 
    MKT_SLF_VA_CST_DTL1, MKT_SLF_VA_CST_DTL2, MKT_SLF_VA_CST_DTL3, MKT_SLF_VA_CST_DTL4, MKT_SLF_VA_CST_DTL5, 
    MKT_SLF_VA_CST_DTL6, MKT_SLF_VA_CST_DTL7, MKT_SLF_VA_CST_DTL8, MKT_SLF_VA_CST_DTL9, MKT_SLF_VA_CST_DTL10, 
    MKT_SLF_VA_CST_DTL11, MKT_SLF_VA_CST_DTL12, MKT_SLF_VA_CST_DTL13, MKT_SLF_VA_CST_DTL14, MKT_SLF_VA_CST_DTL15, 
    MKT_SLF_VA_CST_DTL16, MKT_SLF_VA_CST_DTL17, MKT_SLF_VA_CST_DTL18, MKT_SLF_VA_CST_DTL19, MKT_SLF_VA_CST_DTL20, 
    MKT_SLF_VA_CST_DTL21, MKT_SLF_VA_CST_DTL22, MKT_SLF_VA_CST_DTL23, MKT_SLF_VA_CST_DTL24, MKT_SLF_VA_CST_DTL25, 
    MKT_SLF_VA_CST_DTL26, MKT_SLF_VA_CST_DTL27, MKT_SLF_VA_CST_DTL28, MKT_SLF_VA_CST_DTL29, MKT_SLF_VA_CST_DTL30, 
    MKT_CMP_VA_CST_DTL1, MKT_CMP_VA_CST_DTL2, MKT_CMP_VA_CST_DTL3, MKT_CMP_VA_CST_DTL4, MKT_CMP_VA_CST_DTL5, 
    MKT_CMP_VA_CST_DTL6, MKT_CMP_VA_CST_DTL7, MKT_CMP_VA_CST_DTL8, MKT_CMP_VA_CST_DTL9, MKT_CMP_VA_CST_DTL10, 
    MKT_CMP_VA_CST_DTL11, MKT_CMP_VA_CST_DTL12, MKT_CMP_VA_CST_DTL13, MKT_CMP_VA_CST_DTL14, MKT_CMP_VA_CST_DTL15, 
    MKT_CMP_VA_CST_DTL16, MKT_CMP_VA_CST_DTL17, MKT_CMP_VA_CST_DTL18, MKT_CMP_VA_CST_DTL19, MKT_CMP_VA_CST_DTL20, 
    MKT_CMP_VA_CST_DTL21, MKT_CMP_VA_CST_DTL22, MKT_CMP_VA_CST_DTL23, MKT_CMP_VA_CST_DTL24, MKT_CMP_VA_CST_DTL25, 
    MKT_CMP_VA_CST_DTL26, MKT_CMP_VA_CST_DTL27, MKT_CMP_VA_CST_DTL28, MKT_CMP_VA_CST_DTL29, MKT_CMP_VA_CST_DTL30, 
    MKT_SUM_VA_CST_DTL1, MKT_SUM_VA_CST_DTL2, MKT_SUM_VA_CST_DTL3, MKT_SUM_VA_CST_DTL4, MKT_SUM_VA_CST_DTL5, 
    MKT_SUM_VA_CST_DTL6, MKT_SUM_VA_CST_DTL7, MKT_SUM_VA_CST_DTL8, MKT_SUM_VA_CST_DTL9, MKT_SUM_VA_CST_DTL10, 
    MKT_SUM_VA_CST_DTL11, MKT_SUM_VA_CST_DTL12, MKT_SUM_VA_CST_DTL13, MKT_SUM_VA_CST_DTL14, MKT_SUM_VA_CST_DTL15, 
    MKT_SUM_VA_CST_DTL16, MKT_SUM_VA_CST_DTL17, MKT_SUM_VA_CST_DTL18, MKT_SUM_VA_CST_DTL19, MKT_SUM_VA_CST_DTL20, 
    MKT_SUM_VA_CST_DTL21, MKT_SUM_VA_CST_DTL22, MKT_SUM_VA_CST_DTL23, MKT_SUM_VA_CST_DTL24, MKT_SUM_VA_CST_DTL25, 
    MKT_SUM_VA_CST_DTL26, MKT_SUM_VA_CST_DTL27, MKT_SUM_VA_CST_DTL28, MKT_SUM_VA_CST_DTL29, MKT_SUM_VA_CST_DTL30, 
    DSC_SLF_VA_CST_DTL1, DSC_SLF_VA_CST_DTL2, DSC_SLF_VA_CST_DTL3, DSC_SLF_VA_CST_DTL4, DSC_SLF_VA_CST_DTL5, 
    DSC_SLF_VA_CST_DTL6, DSC_SLF_VA_CST_DTL7, DSC_SLF_VA_CST_DTL8, DSC_SLF_VA_CST_DTL9, DSC_SLF_VA_CST_DTL10, 
    DSC_SLF_VA_CST_DTL11, DSC_SLF_VA_CST_DTL12, DSC_SLF_VA_CST_DTL13, DSC_SLF_VA_CST_DTL14, DSC_SLF_VA_CST_DTL15, 
    DSC_SLF_VA_CST_DTL16, DSC_SLF_VA_CST_DTL17, DSC_SLF_VA_CST_DTL18, DSC_SLF_VA_CST_DTL19, DSC_SLF_VA_CST_DTL20, 
    DSC_SLF_VA_CST_DTL21, DSC_SLF_VA_CST_DTL22, DSC_SLF_VA_CST_DTL23, DSC_SLF_VA_CST_DTL24, DSC_SLF_VA_CST_DTL25, 
    DSC_SLF_VA_CST_DTL26, DSC_SLF_VA_CST_DTL27, DSC_SLF_VA_CST_DTL28, DSC_SLF_VA_CST_DTL29, DSC_SLF_VA_CST_DTL30, 
    DSC_CMP_VA_CST_DTL1, DSC_CMP_VA_CST_DTL2, DSC_CMP_VA_CST_DTL3, DSC_CMP_VA_CST_DTL4, DSC_CMP_VA_CST_DTL5, 
    DSC_CMP_VA_CST_DTL6, DSC_CMP_VA_CST_DTL7, DSC_CMP_VA_CST_DTL8, DSC_CMP_VA_CST_DTL9, DSC_CMP_VA_CST_DTL10, 
    DSC_CMP_VA_CST_DTL11, DSC_CMP_VA_CST_DTL12, DSC_CMP_VA_CST_DTL13, DSC_CMP_VA_CST_DTL14, DSC_CMP_VA_CST_DTL15, 
    DSC_CMP_VA_CST_DTL16, DSC_CMP_VA_CST_DTL17, DSC_CMP_VA_CST_DTL18, DSC_CMP_VA_CST_DTL19, DSC_CMP_VA_CST_DTL20, 
    DSC_CMP_VA_CST_DTL21, DSC_CMP_VA_CST_DTL22, DSC_CMP_VA_CST_DTL23, DSC_CMP_VA_CST_DTL24, DSC_CMP_VA_CST_DTL25, 
    DSC_CMP_VA_CST_DTL26, DSC_CMP_VA_CST_DTL27, DSC_CMP_VA_CST_DTL28, DSC_CMP_VA_CST_DTL29, DSC_CMP_VA_CST_DTL30, 
    DSC_SUM_VA_CST_DTL1, DSC_SUM_VA_CST_DTL2, DSC_SUM_VA_CST_DTL3, DSC_SUM_VA_CST_DTL4, DSC_SUM_VA_CST_DTL5, 
    DSC_SUM_VA_CST_DTL6, DSC_SUM_VA_CST_DTL7, DSC_SUM_VA_CST_DTL8, DSC_SUM_VA_CST_DTL9, DSC_SUM_VA_CST_DTL10, 
    DSC_SUM_VA_CST_DTL11, DSC_SUM_VA_CST_DTL12, DSC_SUM_VA_CST_DTL13, DSC_SUM_VA_CST_DTL14, DSC_SUM_VA_CST_DTL15, 
    DSC_SUM_VA_CST_DTL16, DSC_SUM_VA_CST_DTL17, DSC_SUM_VA_CST_DTL18, DSC_SUM_VA_CST_DTL19, DSC_SUM_VA_CST_DTL20, 
    DSC_SUM_VA_CST_DTL21, DSC_SUM_VA_CST_DTL22, DSC_SUM_VA_CST_DTL23, DSC_SUM_VA_CST_DTL24, DSC_SUM_VA_CST_DTL25, 
    DSC_SUM_VA_CST_DTL26, DSC_SUM_VA_CST_DTL27, DSC_SUM_VA_CST_DTL28, DSC_SUM_VA_CST_DTL29, DSC_SUM_VA_CST_DTL30, 
    SUM_SLF_VA_CST_DTL1, SUM_SLF_VA_CST_DTL2, SUM_SLF_VA_CST_DTL3, SUM_SLF_VA_CST_DTL4, SUM_SLF_VA_CST_DTL5, 
    SUM_SLF_VA_CST_DTL6, SUM_SLF_VA_CST_DTL7, SUM_SLF_VA_CST_DTL8, SUM_SLF_VA_CST_DTL9, SUM_SLF_VA_CST_DTL10, 
    SUM_SLF_VA_CST_DTL11, SUM_SLF_VA_CST_DTL12, SUM_SLF_VA_CST_DTL13, SUM_SLF_VA_CST_DTL14, SUM_SLF_VA_CST_DTL15, 
    SUM_SLF_VA_CST_DTL16, SUM_SLF_VA_CST_DTL17, SUM_SLF_VA_CST_DTL18, SUM_SLF_VA_CST_DTL19, SUM_SLF_VA_CST_DTL20, 
    SUM_SLF_VA_CST_DTL21, SUM_SLF_VA_CST_DTL22, SUM_SLF_VA_CST_DTL23, SUM_SLF_VA_CST_DTL24, SUM_SLF_VA_CST_DTL25, 
    SUM_SLF_VA_CST_DTL26, SUM_SLF_VA_CST_DTL27, SUM_SLF_VA_CST_DTL28, SUM_SLF_VA_CST_DTL29, SUM_SLF_VA_CST_DTL30, 
    SUM_CMP_VA_CST_DTL1, SUM_CMP_VA_CST_DTL2, SUM_CMP_VA_CST_DTL3, SUM_CMP_VA_CST_DTL4, SUM_CMP_VA_CST_DTL5, 
    SUM_CMP_VA_CST_DTL6, SUM_CMP_VA_CST_DTL7, SUM_CMP_VA_CST_DTL8, SUM_CMP_VA_CST_DTL9, SUM_CMP_VA_CST_DTL10, 
    SUM_CMP_VA_CST_DTL11, SUM_CMP_VA_CST_DTL12, SUM_CMP_VA_CST_DTL13, SUM_CMP_VA_CST_DTL14, SUM_CMP_VA_CST_DTL15, 
    SUM_CMP_VA_CST_DTL16, SUM_CMP_VA_CST_DTL17, SUM_CMP_VA_CST_DTL18, SUM_CMP_VA_CST_DTL19, SUM_CMP_VA_CST_DTL20, 
    SUM_CMP_VA_CST_DTL21, SUM_CMP_VA_CST_DTL22, SUM_CMP_VA_CST_DTL23, SUM_CMP_VA_CST_DTL24, SUM_CMP_VA_CST_DTL25, 
    SUM_CMP_VA_CST_DTL26, SUM_CMP_VA_CST_DTL27, SUM_CMP_VA_CST_DTL28, SUM_CMP_VA_CST_DTL29, SUM_CMP_VA_CST_DTL30, 
    SUM_SUM_VA_CST_DTL1, SUM_SUM_VA_CST_DTL2, SUM_SUM_VA_CST_DTL3, SUM_SUM_VA_CST_DTL4, SUM_SUM_VA_CST_DTL5, 
    SUM_SUM_VA_CST_DTL6, SUM_SUM_VA_CST_DTL7, SUM_SUM_VA_CST_DTL8, SUM_SUM_VA_CST_DTL9, SUM_SUM_VA_CST_DTL10, 
    SUM_SUM_VA_CST_DTL11, SUM_SUM_VA_CST_DTL12, SUM_SUM_VA_CST_DTL13, SUM_SUM_VA_CST_DTL14, SUM_SUM_VA_CST_DTL15, 
    SUM_SUM_VA_CST_DTL16, SUM_SUM_VA_CST_DTL17, SUM_SUM_VA_CST_DTL18, SUM_SUM_VA_CST_DTL19, SUM_SUM_VA_CST_DTL20, 
    SUM_SUM_VA_CST_DTL21, SUM_SUM_VA_CST_DTL22, SUM_SUM_VA_CST_DTL23, SUM_SUM_VA_CST_DTL24, SUM_SUM_VA_CST_DTL25, 
    SUM_SUM_VA_CST_DTL26, SUM_SUM_VA_CST_DTL27, SUM_SUM_VA_CST_DTL28, SUM_SUM_VA_CST_DTL29, SUM_SUM_VA_CST_DTL30, 
    USER_ALPHA1, USER_ALPHA2, USER_ALPHA3, USER_NUM1, USER_NUM2, USER_NUM3,
    USER_DATE, USER_TIME, LOCK_DATE, LOCK_TIME, 
    INSERT_DTM, INSERT_PROGRAM, INSERT_ID, 
    UPDATE_DTM, UPDATE_PROGRAM, UPDATE_ID)
  (SELECT p_ccn,
          p_to_bcr, f.item, f.revision, f.bcr_alt, DECODE(p_from_bcr, 'FTR', p_effbeg_date, f.cost_asof), 
          f.mkt_slf_va_cst_dtl1, f.mkt_slf_va_cst_dtl2, f.mkt_slf_va_cst_dtl3, f.mkt_slf_va_cst_dtl4, f.mkt_slf_va_cst_dtl5, 
          f.mkt_slf_va_cst_dtl6, f.mkt_slf_va_cst_dtl7, f.mkt_slf_va_cst_dtl8, f.mkt_slf_va_cst_dtl9, f.mkt_slf_va_cst_dtl10, 
          f.mkt_slf_va_cst_dtl11, f.mkt_slf_va_cst_dtl12, f.mkt_slf_va_cst_dtl13, f.mkt_slf_va_cst_dtl14, f.mkt_slf_va_cst_dtl15, 
          f.mkt_slf_va_cst_dtl16, f.mkt_slf_va_cst_dtl17, f.mkt_slf_va_cst_dtl18, f.mkt_slf_va_cst_dtl19, f.mkt_slf_va_cst_dtl20, 
          f.mkt_slf_va_cst_dtl21, f.mkt_slf_va_cst_dtl22, f.mkt_slf_va_cst_dtl23, f.mkt_slf_va_cst_dtl24, f.mkt_slf_va_cst_dtl25, 
          f.mkt_slf_va_cst_dtl26, f.mkt_slf_va_cst_dtl27, f.mkt_slf_va_cst_dtl28, f.mkt_slf_va_cst_dtl29, f.mkt_slf_va_cst_dtl30, 
          f.mkt_cmp_va_cst_dtl1, f.mkt_cmp_va_cst_dtl2, f.mkt_cmp_va_cst_dtl3, f.mkt_cmp_va_cst_dtl4, f.mkt_cmp_va_cst_dtl5, 
          f.mkt_cmp_va_cst_dtl6, f.mkt_cmp_va_cst_dtl7, f.mkt_cmp_va_cst_dtl8, f.mkt_cmp_va_cst_dtl9, f.mkt_cmp_va_cst_dtl10, 
          f.mkt_cmp_va_cst_dtl11, f.mkt_cmp_va_cst_dtl12, f.mkt_cmp_va_cst_dtl13, f.mkt_cmp_va_cst_dtl14, f.mkt_cmp_va_cst_dtl15, 
          f.mkt_cmp_va_cst_dtl16, f.mkt_cmp_va_cst_dtl17, f.mkt_cmp_va_cst_dtl18, f.mkt_cmp_va_cst_dtl19, f.mkt_cmp_va_cst_dtl20, 
          f.mkt_cmp_va_cst_dtl21, f.mkt_cmp_va_cst_dtl22, f.mkt_cmp_va_cst_dtl23, f.mkt_cmp_va_cst_dtl24, f.mkt_cmp_va_cst_dtl25, 
          f.mkt_cmp_va_cst_dtl26, f.mkt_cmp_va_cst_dtl27, f.mkt_cmp_va_cst_dtl28, f.mkt_cmp_va_cst_dtl29, f.mkt_cmp_va_cst_dtl30, 
          f.mkt_sum_va_cst_dtl1, f.mkt_sum_va_cst_dtl2, f.mkt_sum_va_cst_dtl3, f.mkt_sum_va_cst_dtl4, f.mkt_sum_va_cst_dtl5, 
          f.mkt_sum_va_cst_dtl6, f.mkt_sum_va_cst_dtl7, f.mkt_sum_va_cst_dtl8, f.mkt_sum_va_cst_dtl9, f.mkt_sum_va_cst_dtl10, 
          f.mkt_sum_va_cst_dtl11, f.mkt_sum_va_cst_dtl12, f.mkt_sum_va_cst_dtl13, f.mkt_sum_va_cst_dtl14, f.mkt_sum_va_cst_dtl15, 
          f.mkt_sum_va_cst_dtl16, f.mkt_sum_va_cst_dtl17, f.mkt_sum_va_cst_dtl18, f.mkt_sum_va_cst_dtl19, f.mkt_sum_va_cst_dtl20, 
          f.mkt_sum_va_cst_dtl21, f.mkt_sum_va_cst_dtl22, f.mkt_sum_va_cst_dtl23, f.mkt_sum_va_cst_dtl24, f.mkt_sum_va_cst_dtl25, 
          f.mkt_sum_va_cst_dtl26, f.mkt_sum_va_cst_dtl27, f.mkt_sum_va_cst_dtl28, f.mkt_sum_va_cst_dtl29, f.mkt_sum_va_cst_dtl30, 
          f.dsc_slf_va_cst_dtl1, f.dsc_slf_va_cst_dtl2, f.dsc_slf_va_cst_dtl3, f.dsc_slf_va_cst_dtl4, f.dsc_slf_va_cst_dtl5, 
          f.dsc_slf_va_cst_dtl6, f.dsc_slf_va_cst_dtl7, f.dsc_slf_va_cst_dtl8, f.dsc_slf_va_cst_dtl9, f.dsc_slf_va_cst_dtl10, 
          f.dsc_slf_va_cst_dtl11, f.dsc_slf_va_cst_dtl12, f.dsc_slf_va_cst_dtl13, f.dsc_slf_va_cst_dtl14, f.dsc_slf_va_cst_dtl15, 
          f.dsc_slf_va_cst_dtl16, f.dsc_slf_va_cst_dtl17, f.dsc_slf_va_cst_dtl18, f.dsc_slf_va_cst_dtl19, f.dsc_slf_va_cst_dtl20, 
          f.dsc_slf_va_cst_dtl21, f.dsc_slf_va_cst_dtl22, f.dsc_slf_va_cst_dtl23, f.dsc_slf_va_cst_dtl24, f.dsc_slf_va_cst_dtl25, 
          f.dsc_slf_va_cst_dtl26, f.dsc_slf_va_cst_dtl27, f.dsc_slf_va_cst_dtl28, f.dsc_slf_va_cst_dtl29, f.dsc_slf_va_cst_dtl30, 
          f.dsc_cmp_va_cst_dtl1, f.dsc_cmp_va_cst_dtl2, f.dsc_cmp_va_cst_dtl3, f.dsc_cmp_va_cst_dtl4, f.dsc_cmp_va_cst_dtl5, 
          f.dsc_cmp_va_cst_dtl6, f.dsc_cmp_va_cst_dtl7, f.dsc_cmp_va_cst_dtl8, f.dsc_cmp_va_cst_dtl9, f.dsc_cmp_va_cst_dtl10, 
          f.dsc_cmp_va_cst_dtl11, f.dsc_cmp_va_cst_dtl12, f.dsc_cmp_va_cst_dtl13, f.dsc_cmp_va_cst_dtl14, f.dsc_cmp_va_cst_dtl15, 
          f.dsc_cmp_va_cst_dtl16, f.dsc_cmp_va_cst_dtl17, f.dsc_cmp_va_cst_dtl18, f.dsc_cmp_va_cst_dtl19, f.dsc_cmp_va_cst_dtl20, 
          f.dsc_cmp_va_cst_dtl21, f.dsc_cmp_va_cst_dtl22, f.dsc_cmp_va_cst_dtl23, f.dsc_cmp_va_cst_dtl24, f.dsc_cmp_va_cst_dtl25, 
          f.dsc_cmp_va_cst_dtl26, f.dsc_cmp_va_cst_dtl27, f.dsc_cmp_va_cst_dtl28, f.dsc_cmp_va_cst_dtl29, f.dsc_cmp_va_cst_dtl30, 
          f.dsc_sum_va_cst_dtl1, f.dsc_sum_va_cst_dtl2, f.dsc_sum_va_cst_dtl3, f.dsc_sum_va_cst_dtl4, f.dsc_sum_va_cst_dtl5, 
          f.dsc_sum_va_cst_dtl6, f.dsc_sum_va_cst_dtl7, f.dsc_sum_va_cst_dtl8, f.dsc_sum_va_cst_dtl9, f.dsc_sum_va_cst_dtl10, 
          f.dsc_sum_va_cst_dtl11, f.dsc_sum_va_cst_dtl12, f.dsc_sum_va_cst_dtl13, f.dsc_sum_va_cst_dtl14, f.dsc_sum_va_cst_dtl15, 
          f.dsc_sum_va_cst_dtl16, f.dsc_sum_va_cst_dtl17, f.dsc_sum_va_cst_dtl18, f.dsc_sum_va_cst_dtl19, f.dsc_sum_va_cst_dtl20, 
          f.dsc_sum_va_cst_dtl21, f.dsc_sum_va_cst_dtl22, f.dsc_sum_va_cst_dtl23, f.dsc_sum_va_cst_dtl24, f.dsc_sum_va_cst_dtl25, 
          f.dsc_sum_va_cst_dtl26, f.dsc_sum_va_cst_dtl27, f.dsc_sum_va_cst_dtl28, f.dsc_sum_va_cst_dtl29, f.dsc_sum_va_cst_dtl30, 
          f.sum_slf_va_cst_dtl1, f.sum_slf_va_cst_dtl2, f.sum_slf_va_cst_dtl3, f.sum_slf_va_cst_dtl4, f.sum_slf_va_cst_dtl5, 
          f.sum_slf_va_cst_dtl6, f.sum_slf_va_cst_dtl7, f.sum_slf_va_cst_dtl8, f.sum_slf_va_cst_dtl9, f.sum_slf_va_cst_dtl10, 
          f.sum_slf_va_cst_dtl11, f.sum_slf_va_cst_dtl12, f.sum_slf_va_cst_dtl13, f.sum_slf_va_cst_dtl14, f.sum_slf_va_cst_dtl15, 
          f.sum_slf_va_cst_dtl16, f.sum_slf_va_cst_dtl17, f.sum_slf_va_cst_dtl18, f.sum_slf_va_cst_dtl19, f.sum_slf_va_cst_dtl20, 
          f.sum_slf_va_cst_dtl21, f.sum_slf_va_cst_dtl22, f.sum_slf_va_cst_dtl23, f.sum_slf_va_cst_dtl24, f.sum_slf_va_cst_dtl25, 
          f.sum_slf_va_cst_dtl26, f.sum_slf_va_cst_dtl27, f.sum_slf_va_cst_dtl28, f.sum_slf_va_cst_dtl29, f.sum_slf_va_cst_dtl30, 
          f.sum_cmp_va_cst_dtl1, f.sum_cmp_va_cst_dtl2, f.sum_cmp_va_cst_dtl3, f.sum_cmp_va_cst_dtl4, f.sum_cmp_va_cst_dtl5, 
          f.sum_cmp_va_cst_dtl6, f.sum_cmp_va_cst_dtl7, f.sum_cmp_va_cst_dtl8, f.sum_cmp_va_cst_dtl9, f.sum_cmp_va_cst_dtl10, 
          f.sum_cmp_va_cst_dtl11, f.sum_cmp_va_cst_dtl12, f.sum_cmp_va_cst_dtl13, f.sum_cmp_va_cst_dtl14, f.sum_cmp_va_cst_dtl15, 
          f.sum_cmp_va_cst_dtl16, f.sum_cmp_va_cst_dtl17, f.sum_cmp_va_cst_dtl18, f.sum_cmp_va_cst_dtl19, f.sum_cmp_va_cst_dtl20, 
          f.sum_cmp_va_cst_dtl21, f.sum_cmp_va_cst_dtl22, f.sum_cmp_va_cst_dtl23, f.sum_cmp_va_cst_dtl24, f.sum_cmp_va_cst_dtl25, 
          f.sum_cmp_va_cst_dtl26, f.sum_cmp_va_cst_dtl27, f.sum_cmp_va_cst_dtl28, f.sum_cmp_va_cst_dtl29, f.sum_cmp_va_cst_dtl30, 
          f.sum_sum_va_cst_dtl1, f.sum_sum_va_cst_dtl2, f.sum_sum_va_cst_dtl3, f.sum_sum_va_cst_dtl4, f.sum_sum_va_cst_dtl5, 
          f.sum_sum_va_cst_dtl6, f.sum_sum_va_cst_dtl7, f.sum_sum_va_cst_dtl8, f.sum_sum_va_cst_dtl9, f.sum_sum_va_cst_dtl10, 
          f.sum_sum_va_cst_dtl11, f.sum_sum_va_cst_dtl12, f.sum_sum_va_cst_dtl13, f.sum_sum_va_cst_dtl14, f.sum_sum_va_cst_dtl15, 
          f.sum_sum_va_cst_dtl16, f.sum_sum_va_cst_dtl17, f.sum_sum_va_cst_dtl18, f.sum_sum_va_cst_dtl19, f.sum_sum_va_cst_dtl20, 
          f.sum_sum_va_cst_dtl21, f.sum_sum_va_cst_dtl22, f.sum_sum_va_cst_dtl23, f.sum_sum_va_cst_dtl24, f.sum_sum_va_cst_dtl25, 
          f.sum_sum_va_cst_dtl26, f.sum_sum_va_cst_dtl27, f.sum_sum_va_cst_dtl28, f.sum_sum_va_cst_dtl29, f.sum_sum_va_cst_dtl30, 
          f.user_alpha1, f.user_alpha2, f.user_alpha3, f.user_num1, f.user_num2, f.user_num3,
          f.user_date, f.user_time, TRUNC( SYSDATE ), TO_CHAR( SYSDATE, 'HH24MISS' ),
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat,
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat
     FROM c_f104d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_from_bcr
      AND (p_from_bcr != 'FTR'
        OR f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)
      AND EXISTS (
            SELECT *
              FROM c_f302d w
             WHERE w.process_id = g_process_id
               AND w.ccn        = f.ccn
               AND w.item       = f.item
               AND w.revision   = f.revision)
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  -- 追加件数を返す
  RETURN SQL%ROWCOUNT;

END copy_f104d;

FUNCTION copy_f108d (
  p_ccn      CCN.CCN%TYPE,
  p_from_bcr BOM.bcr_type%TYPE,
  p_to_bcr   BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_f108d';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();
  
  INSERT INTO c_f108d (
    CCN, BCR_TYPE, ZONE_CD, HPL_CLASS, CUS_ITEM, ITEM, REVISION,
    FORCE, ERROR_IGNORE, ZONE_YEILD_RATIO, VA_COST_UM, BIND_MULTIPLE, EFFBEG_DATE,
    VA_COST1, VA_COST2, VA_COST3, VA_COST4, VA_COST5,
    VA_COST6, VA_COST7, VA_COST8, VA_COST9, VA_COST10,
    VA_COST11, VA_COST12, VA_COST13, VA_COST14, VA_COST15,
    VA_COST16, VA_COST17, VA_COST18, VA_COST19, VA_COST20,
    USER_ALPHA1, USER_ALPHA2, USER_ALPHA3, USER_NUM1, USER_NUM2, USER_NUM3,
    USER_DATE, USER_TIME, LOCK_DATE, LOCK_TIME,
    INSERT_DTM, INSERT_PROGRAM, INSERT_ID, UPDATE_DTM, UPDATE_PROGRAM, UPDATE_ID)
  (SELECT p_ccn, p_to_bcr, f.zone_cd, f.hpl_class, f.cus_item, f.item, f.revision,
          f.force, f.error_ignore, f.zone_yeild_ratio, f.va_cost_um, f.bind_multiple, f.effbeg_date, 
          f.va_cost1, f.va_cost2, f.va_cost3, f.va_cost4, f.va_cost5,
          f.va_cost6, f.va_cost7, f.va_cost8, f.va_cost9, f.va_cost10, 
          f.va_cost11, f.va_cost12, f.va_cost13, f.va_cost14, f.va_cost15, 
          f.va_cost16, f.va_cost17, f.va_cost18, f.va_cost19, f.va_cost20,
          f.user_alpha1, f.user_alpha2, f.user_alpha3, f.user_num1, f.user_num2, f.user_num3,
          f.user_date, f.user_time, TRUNC( SYSDATE ), TO_CHAR( SYSDATE, 'HH24MISS' ),
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat,
          TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS'), c_program_name, c_opr_bat
     FROM c_f108d f
    WHERE f.ccn      = p_ccn
      AND f.bcr_type = p_from_bcr
  );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  -- 追加件数を返す
  RETURN SQL%ROWCOUNT;

END copy_f108d;

/*  delete records from all relevent tables */

PROCEDURE ctcrovu_delete (
   p_ccn       CCN.CCN%TYPE,
   p_del_bcr   BOM.bcr_type%TYPE);

/*JSC  Delete Procedures. Delete Conditional clause added which is applicable to FTR only.*/

PROCEDURE del_cost_itm (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_cost_itm';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM cost_itm f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND EXISTS (
           SELECT *
             FROM c_f302d w
            WHERE w.process_id = g_process_id
              AND w.ccn        = f.ccn
              AND w.item       = f.item
              AND w.revision   = f.revision)
     AND ((p_bcr_type != 'FTR') OR (g_del_cond = 'N') OR
          ((item_cost_error_at_this_level != g_error_id) AND
          (item_cost_error_at_lower_level != g_error_id)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
          
END del_cost_itm;

PROCEDURE del_cst_idet (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_cst_idet';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  /* delete cst_idet unconditionally or delete if FTR and cost exists in STD*/
  DELETE
    FROM cst_idet f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND EXISTS (
           SELECT *
             FROM c_f302d w
            WHERE w.process_id = g_process_id
              AND w.ccn        = f.ccn
              AND w.item       = f.item
              AND w.revision   = f.revision)
     AND ((g_del_cond = 'N') OR
          ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt ) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_cst_idet;

PROCEDURE del_bom_hdr (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_bom_hdr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM bom_hdr f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_bom_hdr;

PROCEDURE del_rtg_hdr (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_rtg_hdr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM rtg_hdr f
   WHERE ccn = p_ccn
     AND bcr_type =   p_bcr_type
     AND ((g_del_cond = 'N') OR ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_rtg_hdr;

PROCEDURE del_bom (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_bom';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM bom f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item , revision, bcr_alt ) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_bom;

PROCEDURE del_bom_ref (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_bom_ref';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM bom_ref f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_bom_ref;

PROCEDURE del_routing (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_routing';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM routing f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_routing;

PROCEDURE del_rtg_add (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_rtg_add';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM rtg_add f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_rtg_add;

PROCEDURE del_rtg_text (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_rtg_text';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM rtg_text f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_rtg_text;

PROCEDURE del_rtg_tool (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_rtg_tool';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM rtg_tool f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_rtg_tool;

PROCEDURE del_cost_opr (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_cost_opr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM cost_opr f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_cost_opr;

PROCEDURE del_cst_odet (
   p_ccn        CCN.CCN%TYPE,
   p_bcr_type   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'del_cst_odet';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_bcr_type[' || p_bcr_type || ']';
  write_debug_log();

  DELETE
    FROM cst_odet f
   WHERE ccn = p_ccn
     AND bcr_type = p_bcr_type
     AND ((g_del_cond = 'N') OR
         ((p_bcr_type = 'FTR') AND (f_cost_itm(g_ccn, item, revision, bcr_alt) > 0)));

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

END del_cst_odet;

FUNCTION copy_cost_itm (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE,
   p_effbeg_date c_f103d.cost_asof%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_cost_itm';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();
  g_buffer := 'p_effbeg_date[' || p_effbeg_date || ']';
  write_debug_log();

  INSERT
    INTO cost_itm(
         ccn, bcr_type, item, revision, bcr_alt, cost_asof, cost_description,
         cost_manual, cost_scrap_pct, cc, cost_rollup_date,
         item_cost1, item_cost2, item_cost3, item_cost4, item_cost5,
         item_cost6, item_cost7, item_cost8, item_cost9, item_cost10,
         item_cost11, item_cost12, item_cost13, item_cost14, item_cost15,
         item_cost16, item_cost17, item_cost18, item_cost19, item_cost20,
         item_cost21, item_cost22, item_cost23, item_cost24,
         item_has_oper_costs, item_cost_error_at_this_level,
         item_cost_error_at_lower_level, user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs)
  SELECT p_ccn,
         DECODE(p_to_bcr, 'STD', f_cost_error(g_error_id,
                                              item_cost_error_at_this_level,
                                              item_cost_error_at_lower_level),
           p_to_bcr),
         item, revision, bcr_alt, DECODE(p_from_bcr, 'FTR', p_effbeg_date, cost_asof),cost_description, cost_manual,
         cost_scrap_pct, cc, cost_rollup_date,
         item_cost1, item_cost2, item_cost3, item_cost4, item_cost5,
         item_cost6, item_cost7, item_cost8, item_cost9, item_cost10,
         item_cost11, item_cost12, item_cost13, item_cost14, item_cost15,
         item_cost16, item_cost17, item_cost18, item_cost19, item_cost20,
         item_cost21, item_cost22, item_cost23, item_cost24,
         item_has_oper_costs, item_cost_error_at_this_level,
         item_cost_error_at_lower_level, user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs
    FROM cost_itm f
     WHERE ccn = p_ccn
       AND bcr_type = p_from_bcr
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND ( (p_from_bcr != 'FTR')
          OR ( (item_cost_error_at_this_level != g_error_id)
           AND (item_cost_error_at_lower_level != g_error_id) ) );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_cost_itm;

FUNCTION copy_cst_idet (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_cst_idet';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO cst_idet(
         ccn, bcr_type, item, revision, bcr_alt,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM cst_idet f
     WHERE ccn = p_ccn
       AND bcr_type = p_from_bcr
       AND EXISTS (
             SELECT *
               FROM c_f302d w
              WHERE w.process_id = g_process_id
                AND w.ccn        = f.ccn
                AND w.item       = f.item
                AND w.revision   = f.revision)
       AND (p_from_bcr != 'FTR'
         OR f_cost_itm(g_ccn, item, revision, bcr_alt) > 0);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_cst_idet;

FUNCTION copy_bom_hdr (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_bom_hdr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO bom_hdr(
         ccn, bcr_type, item, revision, bcr_alt,
         bom_description, bom_increment, bom_lastseq, bom_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         bom_description, bom_increment, bom_lastseq, bom_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom_hdr f
     WHERE CCN = p_ccn
       AND BCR_TYPE = p_from_bcr
       AND ( p_from_bcr != 'FTR'
         OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_bom_hdr;

/* Procedure to copy rtg_hdr records. */
FUNCTION copy_rtg_hdr (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_rtg_hdr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO rtg_hdr(
         ccn, bcr_type, item, revision, bcr_alt,
         rtg_description, rtg_increment, rtg_lastseq, rtg_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt,
         rtg_description, rtg_increment, rtg_lastseq, rtg_chgflg,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_hdr f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != c_bcr_type_ftr
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_rtg_hdr;

FUNCTION copy_bom (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  	CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_bom_ins_count	NUMBER(8) := 0;

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_bom';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO bom(
         ccn, bcr_type, item, revision, bcr_alt, bom_useq, alt_comp,
         balloon, comp_item, comp_qty, comp_rev, comp_shrink_pct, ecn, ecndate,
         effbeg, effend, engstat, lto, operation, zz_checked, ref_des_qty,
         backflush, commit_, print, refdes_rec, zz_bom_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, bom_useq, alt_comp,
         balloon, comp_item, comp_qty, comp_rev, comp_shrink_pct, ecn, ecndate,
         effbeg, effend, engstat, lto, operation, zz_checked, ref_des_qty,
         backflush, commit_, print, refdes_rec, zz_bom_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom f
   WHERE CCN = p_ccn
     AND BCR_TYPE = p_from_bcr
     AND ((g_bom_rtg != c_flag_yes)
       OR (g_as_of_date BETWEEN NVL(effbeg, g_small_date)
              AND NVL(effend, g_big_date)))
     AND (p_from_bcr != c_bcr_type_ftr
       OR f_cost_itm(g_ccn,ITEM,revision,bcr_alt) > 0 );

  v_bom_ins_count := SQL%ROWCOUNT;

   -- JSC not efficent. Find better method
   IF p_to_bcr = c_bcr_type_std THEN
   
      UPDATE bom f
         SET operation = c_glovia_null_string
       WHERE ccn = p_ccn
         AND bcr_type = c_bcr_type_std
         AND NOT EXISTS (
            SELECT 'TRUE'
              FROM routing
             WHERE ccn = f.CCN
               AND bcr_type = f.bcr_type
               AND item = f.item
               AND revision = f.revision
               AND bcr_alt = f.bcr_alt
               AND operation = f.operation);
   END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_bom_ins_count;

END copy_bom;

/* Procedure to copy bom_ref records. */
FUNCTION copy_bom_ref (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_bom_ref';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO bom_ref(
         ccn, bcr_type, item, revision, bcr_alt, bom_useq,
         bom_refdes, description, qty,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision,
                  bcr_alt, 'BOM', bom_useq),
         item, revision, bcr_alt, bom_useq,
         bom_refdes, description, qty,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM bom_ref f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, ITEM, revision, bcr_alt, 'BOM', bom_useq);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_bom_ref;

/* Procedure to copy routing records. */
FUNCTION copy_routing (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_routing';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO routing(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         alt_oper, function_, oper_type, crew_size, ecn, ecndate,
         effbeg, effend, lab_cc, lab_run, lab_su, machines, mach_cc,
         mach_run, mach_su, move, ol_pct, ol_qty, op_cost,
         op_fix_lt, op_var_lt, pacer, qty_or, su_qty, time_study, um,
         useq, wc, linked_comp, vendor, pay_point, zz_rtg_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         ven_loc, machine_num, m_status)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         alt_oper, function_, oper_type, crew_size, ecn, ecndate,
         effbeg, effend, lab_cc, lab_run, lab_su, machines, mach_cc,
         mach_run, mach_su, move, ol_pct, ol_qty, op_cost,
         op_fix_lt, op_var_lt, pacer, qty_or, su_qty, time_study, um,
         useq, wc, linked_comp, vendor, pay_point, zz_rtg_delete,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         ven_loc, machine_num, m_status
    FROM routing f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ((g_bom_rtg != c_flag_yes) OR
         (g_as_of_date BETWEEN NVL(effbeg, g_small_date) AND NVL(effend, g_big_date)))
     AND (p_from_bcr != c_bcr_type_ftr OR f_cost_itm(g_ccn, ITEM, revision, bcr_alt) > 0);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_routing;

/* Procedure to copy rtg_add records. */
FUNCTION copy_rtg_add (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_rtg_add';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO rtg_add(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         param_code1, param_code2, param_code3, param_code4, param_code5,
         param_value1, param_value2, param_value3, param_value4, param_value5,
         machine_grp, max_break, um, su_operator, use_max_break,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         param_code1, param_code2, param_code3, param_code4, param_code5,
         param_value1, param_value2, param_value3, param_value4, param_value5,
         machine_grp, max_break, um, su_operator, use_max_break,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_add f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND (g_bom_rtg != c_flag_yes) AND (p_from_bcr != c_bcr_type_ftr OR f_cost_itm(g_ccn, item, revision, bcr_alt) > 0);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_rtg_add;

/* Procedure to copy rtg_tool records. */
FUNCTION copy_rtg_tool (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_rtg_tool';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO rtg_tool(
         ccn, bcr_type, item, revision, bcr_alt, operation, tool_seq, rtg_tool,
         qty, rev,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt,
                  'RTG', operation),
         item, revision, bcr_alt, operation, tool_seq, rtg_tool,
         qty, rev,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_tool f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt, 'RTG', operation);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_rtg_tool;

/* Procedure to copy rtg_text records */
FUNCTION copy_rtg_text (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_rtg_text';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO rtg_text(
         ccn, bcr_type, item, revision, bcr_alt, operation, rtg_seq, oper_text,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt,
                  'RTG', operation),
         item, revision, bcr_alt, operation, rtg_seq, oper_text,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM rtg_text f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND p_from_bcr != tgt_bomrtg(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt, 'RTG', operation);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_rtg_text;

/* Procedure to copy cost_opr records. */
FUNCTION copy_cost_opr (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_cost_opr';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO cost_opr(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         opr_cost1, opr_cost2, opr_cost3, opr_cost4, opr_cost5,
         opr_cost6, opr_cost7, opr_cost8, opr_cost9, opr_cost10,
         opr_cost11, opr_cost12, opr_cost13, opr_cost14, opr_cost15,
         opr_cost16, opr_cost17, opr_cost18, opr_cost19, opr_cost20,
         opr_cost21, opr_cost22, opr_cost23, opr_cost24,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         opr_cost1, opr_cost2, opr_cost3, opr_cost4, opr_cost5,
         opr_cost6, opr_cost7, opr_cost8, opr_cost9, opr_cost10,
         opr_cost11, opr_cost12, opr_cost13, opr_cost14, opr_cost15,
         opr_cost16, opr_cost17, opr_cost18, opr_cost19, opr_cost20,
         opr_cost21, opr_cost22, opr_cost23, opr_cost24,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time,
         mach_su_hrs, mach_run_hrs, lab_su_hrs, lab_run_hrs
    FROM cost_opr f
   WHERE ccn = p_ccn
     AND bcr_type  = p_from_bcr
     AND (p_from_bcr != c_bcr_type_ftr OR f_cost_itm(g_ccn, item, revision, bcr_alt) > 0);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_cost_opr;

/* Procedure to copy cst_odet */
FUNCTION copy_cst_odet (
   p_ccn        CCN.CCN%TYPE,
   p_from_bcr   BOM.bcr_type%TYPE,
   p_to_bcr     BOM.bcr_type%TYPE) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_cst_odet';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

  INSERT
    INTO cst_odet(
         ccn, bcr_type, item, revision, bcr_alt, operation,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time)
  SELECT p_ccn, tgt_cost(g_ccn, p_from_bcr, p_to_bcr, item, revision, bcr_alt),
         item, revision, bcr_alt, operation,
         cp_cost_amt1, cp_cost_amt2, cp_cost_amt3, cp_cost_amt4, cp_cost_amt5,
         cp_cost_amt6, cp_cost_amt7, cp_cost_amt8, cp_cost_amt9, cp_cost_amt10,
         cp_cost_amt11, cp_cost_amt12, cp_cost_amt13, cp_cost_amt14,
         cp_cost_amt15, cp_cost_amt16, cp_cost_amt17, cp_cost_amt18,
         cp_cost_amt19, cp_cost_amt20, cp_cost_amt21, cp_cost_amt22,
         cp_cost_amt23, cp_cost_amt24,
         va_cost_amt1, va_cost_amt2, va_cost_amt3, va_cost_amt4, va_cost_amt5,
         va_cost_amt6, va_cost_amt7, va_cost_amt8, va_cost_amt9, va_cost_amt10,
         va_cost_amt11, va_cost_amt12, va_cost_amt13, va_cost_amt14,
         va_cost_amt15, va_cost_amt16, va_cost_amt17, va_cost_amt18,
         va_cost_amt19, va_cost_amt20, va_cost_amt21, va_cost_amt22,
         va_cost_amt23, va_cost_amt24,
         cp_mach_su_hrs, cp_mach_run_hrs, cp_lab_su_hrs, cp_lab_run_hrs,
         va_mach_su_hrs, va_mach_run_hrs, va_lab_su_hrs, va_lab_run_hrs,
         user_alpha1, user_alpha2, user_alpha3,
         user_num1, user_num2, user_num3, user_date, user_time
    FROM cst_odet f
   WHERE ccn = p_ccn
     AND bcr_type = p_from_bcr
     AND ( p_from_bcr != 'FTR'
       OR  f_cost_itm(g_ccn, item, revision, bcr_alt) > 0 );

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_cst_odet ;

FUNCTION copy_cc_rate (
      p_ccn          ccn.ccn%TYPE,
      p_from_bcr   bom.bcr_type%TYPE,
      p_to_bcr      bom.bcr_type%TYPE ) RETURN NUMBER
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'copy_cc_rate';

  -- 入力引数ログを出力
  g_buffer := 'p_ccn[' || p_ccn || ']';
  write_debug_log();
  g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
  write_debug_log();
  g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
  write_debug_log();

Insert INTO CC_RATE (CCN, BCR_TYPE,
 CC, CC_EFFBEG_DATE,   CC_EFFEND,   CC_LAB_RUN_FOH,
 CC_LAB_RUN_RATE ,   CC_LAB_RUN_VOH_PCT ,   CC_LAB_SU_FOH,
 CC_LAB_SU_RATE,      CC_LAB_SU_VOH_PCT    ,  CC_MACH_RUN_FOH,
 CC_MACH_RUN_RATE, CC_MACH_RUN_VOH_PCT,   CC_MACH_SU_FOH,
 CC_MACH_SU_RATE ,  CC_MACH_SU_VOH_PCT ,  CC_MAT_OH_PCT,
 USER_ALPHA1,  USER_ALPHA2,  USER_ALPHA3,
 USER_NUM1,  USER_NUM2,   USER_NUM3,   USER_DATE,   USER_TIME )
(Select p_ccn, p_to_bcr,
 CC, CC_EFFBEG_DATE,   CC_EFFEND,   CC_LAB_RUN_FOH,
 CC_LAB_RUN_RATE ,   CC_LAB_RUN_VOH_PCT ,   CC_LAB_SU_FOH,
 CC_LAB_SU_RATE,      CC_LAB_SU_VOH_PCT    ,  CC_MACH_RUN_FOH,
 CC_MACH_RUN_RATE, CC_MACH_RUN_VOH_PCT,   CC_MACH_SU_FOH,
 CC_MACH_SU_RATE ,  CC_MACH_SU_VOH_PCT ,  CC_MAT_OH_PCT,
 USER_ALPHA1,  USER_ALPHA2,  USER_ALPHA3,
 USER_NUM1,  USER_NUM2,   USER_NUM3,   USER_DATE,   USER_TIME

From  CC_RATE
Where  CCN = p_ccn and
            BCR_TYPE = p_from_bcr ) ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN SQL%ROWCOUNT;

END copy_cc_rate ;

PROCEDURE p_commit IS
BEGIN
   COMMIT ;
   SET TRANSACTION USE ROLLBACK SEGMENT R01;  -- edit if needed
   EXCEPTION
   WHEN OTHERS THEN COMMIT; -- If I can not get my choice then anything will do
END p_commit;

PROCEDURE write_addcount_log (
  p_item_name	VARCHAR2,
  p_from_bcr	VARCHAR2,
  p_to_bcr	VARCHAR2,
  p_addcount	NUMBER
)
IS
BEGIN

   g_buffer := '【追加件数】(' || p_from_bcr || '->' || p_to_bcr || ')[' || p_item_name || '] ' || TO_CHAR(p_addcount) || '件';
   c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

END write_addcount_log;

PROCEDURE ctcrovu_delete (
   p_ccn       CCN.CCN%TYPE,
   p_del_bcr   BOM.bcr_type%TYPE)
IS

  v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

   -- 実行中プロシジャ名を退避、設定
   v_save_active_proc := g_active_proc;
   g_active_proc := 'ctcrovu_delete';

   -- 入力引数ログを出力
   g_buffer := 'p_ccn[' || p_ccn || ']';
   write_debug_log();
   g_buffer := 'p_del_bcr[' || p_del_bcr || ']';
   write_debug_log();

   IF g_net_chg = c_flag_no THEN
      del_cost_itm(p_ccn, p_del_bcr);
      del_f103d(p_ccn, p_del_bcr);
      del_f104d(p_ccn, p_del_bcr);

      IF p_del_bcr = c_bcr_type_std THEN
         del_f103d(p_ccn, c_bcr_type_std_01);
         del_f104d(p_ccn, c_bcr_type_std_01);
      END IF;
      IF p_del_bcr != c_bcr_type_ftr THEN
         del_f108d(p_ccn, p_del_bcr);
      END IF;
   END IF;
   del_cst_idet(p_ccn, p_del_bcr);

   del_bom_hdr(p_ccn, p_del_bcr);
   del_rtg_hdr(p_ccn, p_del_bcr);
   del_bom(p_ccn, p_del_bcr);
   del_bom_ref(p_ccn, p_del_bcr);
   del_routing(p_ccn, p_del_bcr);
   del_rtg_add(p_ccn, p_del_bcr);
   del_rtg_text(p_ccn, p_del_bcr);
   del_rtg_tool(p_ccn, p_del_bcr);
   del_cost_opr(p_ccn, p_del_bcr);
   del_cst_odet(p_ccn, p_del_bcr);
   ctcrov3.del_cc_rate(p_ccn, p_del_bcr);

   -- 実行中プロシジャ名を復元
   g_active_proc := v_save_active_proc;

END ctcrovu_delete ;

PROCEDURE ctcrovu_copy (
   p_ccn        	CCN.CCN%TYPE,
   p_from_bcr   	BOM.bcr_type%TYPE,
   p_to_bcr     	BOM.bcr_type%TYPE,
   p_effbeg_date	VARCHAR2)
IS

  v_save_active_proc	CHAR(30);                 -- 実行中プロシジャ名退避領域
  v_f103d_count		NUMBER(8) := 0;
  v_f103d_f01_count	NUMBER(8) := 0;
  v_f104d_count		NUMBER(8) := 0;
  v_f104d_f01_count	NUMBER(8) := 0;
  v_f108d_count		NUMBER(8) := 0;
  v_cost_itm_count	NUMBER(8) := 0;
  v_cst_idet_count	NUMBER(8) := 0;
  v_bom_hdr_count	NUMBER(8) := 0;
  v_rtg_hdr_count	NUMBER(8) := 0;
  v_routing_count	NUMBER(8) := 0;
  v_rtg_add_count	NUMBER(8) := 0;
  v_rtg_text_count	NUMBER(8) := 0;
  v_rtg_tool_count	NUMBER(8) := 0;
  v_bom_count		NUMBER(8) := 0;
  v_bom_ref_count	NUMBER(8) := 0;
  v_cost_opr_count	NUMBER(8) := 0;
  v_cst_odet_count	NUMBER(8) := 0;
  v_cc_rate_count	NUMBER(8) := 0;

BEGIN

   -- 実行中プロシジャ名を退避、設定
   v_save_active_proc := g_active_proc;
   g_active_proc := 'ctcrovu_copy';

   -- 入力引数ログを出力
   g_buffer := 'p_ccn[' || p_ccn || ']';
   write_debug_log();
   g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
   write_debug_log();
   g_buffer := 'p_to_bcr[' || p_to_bcr || ']';
   write_debug_log();
   g_buffer := 'p_effbeg_date[' || p_effbeg_date || ']';
   write_debug_log();

   IF p_from_bcr = c_bcr_type_ffs THEN
      ctcrovu_delete(p_ccn,c_bcr_type_ftr);
   END IF;
   v_cost_itm_count := copy_cost_itm(p_ccn, p_from_bcr, p_to_bcr, TO_DATE(p_effbeg_date, 'YYYY/MM/DD'));
   v_f103d_count := copy_f103d(p_ccn, p_from_bcr, p_to_bcr, TO_DATE(p_effbeg_date, 'YYYY/MM/DD'));
   v_f104d_count := copy_f104d(p_ccn, p_from_bcr, p_to_bcr, TO_DATE(p_effbeg_date, 'YYYY/MM/DD'));
   v_f108d_count := copy_f108d(p_ccn, p_from_bcr, p_to_bcr);
   v_cst_idet_count := copy_cst_idet(p_ccn, p_from_bcr, p_to_bcr);

   -- 追加件数をログに出力
   write_addcount_log('標準原価積上情報', p_from_bcr, p_to_bcr, v_f103d_count);
   write_addcount_log('標準原価積上情報（内訳）', p_from_bcr, p_to_bcr, v_f104d_count);
   write_addcount_log('品目付加価値原価マスタ', p_from_bcr, p_to_bcr, v_f108d_count);
   write_addcount_log('原価品目', p_from_bcr, p_to_bcr, v_cost_itm_count);
   write_addcount_log('原価品目詳細', p_from_bcr, p_to_bcr, v_cst_idet_count);

   IF p_from_bcr = c_bcr_type_ftr THEN
      v_f103d_f01_count := copy_f103d(p_ccn, c_bcr_type_ftr_01, c_bcr_type_std_01, TO_DATE(p_effbeg_date, 'YYYY/MM/DD'));
      v_f104d_f01_count := copy_f104d(p_ccn, c_bcr_type_ftr_01, c_bcr_type_std_01, TO_DATE(p_effbeg_date, 'YYYY/MM/DD'));
      write_addcount_log('標準原価積上情報_ftr_01', c_bcr_type_ftr_01, c_bcr_type_std_01, v_f103d_f01_count);
      write_addcount_log('標準原価積上情報（内訳）_ftr_01', c_bcr_type_ftr_01, c_bcr_type_std_01, v_f104d_f01_count);
   END IF;

   v_bom_hdr_count := copy_bom_hdr(p_ccn, p_from_bcr, p_to_bcr);
   v_rtg_hdr_count := copy_rtg_hdr(p_ccn, p_from_bcr, p_to_bcr);
   v_routing_count := copy_routing(p_ccn, p_from_bcr, p_to_bcr);
   v_rtg_add_count := copy_rtg_add(p_ccn, p_from_bcr, p_to_bcr);
   v_rtg_text_count := copy_rtg_text(p_ccn, p_from_bcr, p_to_bcr);
   v_rtg_tool_count := copy_rtg_tool(p_ccn, p_from_bcr, p_to_bcr);
   v_bom_count := copy_bom(p_ccn, p_from_bcr, p_to_bcr);
   v_bom_ref_count := copy_bom_ref(p_ccn, p_from_bcr, p_to_bcr);
   v_cost_opr_count := copy_cost_opr(p_ccn, p_from_bcr, p_to_bcr);
   v_cst_odet_count := copy_cst_odet(p_ccn, p_from_bcr, p_to_bcr);
   v_cc_rate_count := copy_cc_rate(p_ccn, p_from_bcr, p_to_bcr);
   -- 追加件数をログに出力
   write_addcount_log('部品表ヘッダ', p_from_bcr, p_to_bcr, v_bom_hdr_count);
   write_addcount_log('部品表', p_from_bcr, p_to_bcr, v_bom_count);
   write_addcount_log('部品表参照', p_from_bcr, p_to_bcr, v_bom_ref_count);
   write_addcount_log('工順ヘッダ', p_from_bcr, p_to_bcr, v_rtg_hdr_count);
   write_addcount_log('工順', p_from_bcr, p_to_bcr, v_routing_count);
   write_addcount_log('工順追加情報', p_from_bcr, p_to_bcr, v_rtg_add_count);
   write_addcount_log('工順テキスト', p_from_bcr, p_to_bcr, v_rtg_text_count);
   write_addcount_log('工順ツール', p_from_bcr, p_to_bcr, v_rtg_tool_count);
   write_addcount_log('原価工程', p_from_bcr, p_to_bcr, v_cost_opr_count);
   write_addcount_log('原価工程詳細', p_from_bcr, p_to_bcr, v_cst_odet_count);
   write_addcount_log('コストセンタレート', p_from_bcr, p_to_bcr, v_cc_rate_count);

   -- 実行中プロシジャ名を復元
   g_active_proc := v_save_active_proc;

END ctcrovu_copy;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 原価繰越メイン処理
  概要   : 原価繰越処理を行う。
  名前   : ctcrovu_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_from_bcr     : IN  BCR種別(From)
    p_as_of_date   : IN  適用日
    p_bom_rtg      : IN  部品表工順
    p_opr          : IN  作業者
    p_net_chg      : IN  
    p_target       : IN  対象
    p_effbeg_date  : IN  原価繰越適用日
    p_process_id   : IN  プロセスID
    p_ccn_rowid    : IN  会社ROWID
    p_ffs_error_id : IN  FFSエラーID
    p_ftr_error_id : IN  FTRエラーID
*******************************************************************************/
PROCEDURE ctcrovu_main (
  p_ccn          ccn.ccn%TYPE,
  p_from_bcr     bom.bcr_type%TYPE,
  p_as_of_date   VARCHAR2,
  p_bom_rtg      CHAR,
  p_opr          mm_fin.usr_%TYPE,
  p_net_chg      VARCHAR2,
  p_target       VARCHAR2,
  p_effbeg_date	 VARCHAR2,
  p_process_id   c_f302d.process_id%TYPE,
  p_ccn_rowid    ROWID,
  p_ffs_error_id CCN.ffs_error_rollup_id%TYPE,
  p_ftr_error_id CCN.ftr_error_rollup_id%TYPE
  )
IS
   v_tgt_bcr        BOM.bcr_type%TYPE := c_bcr_type_std ;
   v_src_bcr        BOM.bcr_type%TYPE;
   v_tmp_bcr        BOM.bcr_type%TYPE;
   v_err_recs       VARCHAR2(1) := c_flag_no;
   v_no             NUMBER; -- JSC temp
   v_prv_status	    VARCHAR2(1);
   v_save_active_proc  CHAR(30);                 -- 実行中プロシジャ名退避領域

BEGIN

   -- 実行中プロシジャ名を退避、設定
   v_save_active_proc := g_active_proc;
   g_active_proc := 'ctcrovu_main';

   -- 入力引数ログを出力
   g_buffer := 'p_ccn[' || p_ccn || ']';
   write_debug_log();
   g_buffer := 'p_from_bcr[' || p_from_bcr || ']';
   write_debug_log();
   g_buffer := 'p_as_of_date[' || p_as_of_date || ']';
   write_debug_log();
   g_buffer := 'p_bom_rtg[' || p_bom_rtg || ']';
   write_debug_log();
   g_buffer := 'p_opr[' || p_opr || ']';
   write_debug_log();
   g_buffer := 'p_target[' || p_target || ']';
   write_debug_log();
   g_buffer := 'p_effbeg_date[' || p_effbeg_date || ']';
   write_debug_log();
   g_buffer := 'p_process_id[' || p_process_id || ']';
   write_debug_log();

   g_final_step := c_flag_no;
   g_msg        := ' ';
   g_ccn        := p_ccn;
   g_as_of_date := TO_DATE(p_as_of_date, 'MMDDYYYY');
   g_bom_rtg    := p_bom_rtg ;
   g_fin_detail := c_flag_no;
   g_net_chg    := p_net_chg;
   g_target     := p_target;
   g_process_id := p_process_id;

   g_mm_fin_seq := glovia_odom.u_nxtval('MMFIN', ' ', p_ccn, ' ', ' ', ' ', ' ', ' ',' ', ' ', ' ', ' ',
                                       p_ccn, ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ');

   IF p_from_bcr != c_bcr_type_ftr THEN
     g_net_chg := c_flag_no;
   END IF;
   IF p_from_bcr = c_bcr_type_std THEN
      v_src_bcr  := c_bcr_type_prv;
      v_tmp_bcr  := c_bcr_type_ftr;
      g_error_id := 999999;
   ELSIF p_from_bcr = c_bcr_type_ftr THEN
      v_src_bcr  := p_from_bcr;
      v_tmp_bcr  := c_bcr_type_prv;
      g_error_id := p_ftr_error_id;
   ELSIF p_from_bcr = c_bcr_type_ffs THEN
      v_src_bcr  := p_from_bcr;
      v_tmp_bcr  := c_bcr_type_prv;
      g_error_id := p_ffs_error_id ;
   END IF;
   g_del_cond := c_flag_no; -- delete unconditionally

   IF g_net_chg != c_flag_yes THEN
      -- step 1
      ctcrovu_delete(p_ccn, v_tmp_bcr);
      p_commit;
      -- step 2
      ctcrovu_copy(p_ccn, c_bcr_type_std, v_tmp_bcr, p_effbeg_date);
      p_commit;
      -- step 3
      ctcrovu_delete(p_ccn, c_bcr_type_std);
      -- step 4
      ctcrovu_copy(p_ccn, v_src_bcr, c_bcr_type_std, p_effbeg_date);
      C_F0404Q.fim_posting(p_ccn, c_bcr_type_std, v_tmp_bcr, g_mm_fin_seq, c_flag_no,
        g_error_id, g_fin_detail);
      C_F0404Q.fim_posting(p_ccn, v_tmp_bcr, c_bcr_type_std, g_mm_fin_seq, c_flag_no,
        g_error_id, g_fin_detail);
   ELSE
      /* delete BOM_UP and RTG_BOM for STD because these will be created fresh */
      g_del_cond := c_flag_yes; -- delete  extra records if any in FTR
      ctcrovu_delete(p_ccn, c_bcr_type_ftr);
      C_F0404Q.fim_posting(p_ccn, c_bcr_type_ftr, c_bcr_type_std, g_mm_fin_seq, c_flag_yes, g_error_id, g_fin_detail);
      ctcrovu_copy(p_ccn, c_bcr_type_ftr, c_bcr_type_std, p_effbeg_date);
   END IF;

   DELETE
     FROM q_costh
    WHERE ccn = p_ccn
      AND bcr_type = c_bcr_type_std;
   DELETE
     FROM q_costru
    WHERE ccn = p_ccn
      AND bcr_type = c_bcr_type_std; /* JSC PROBLEM ? */

   BEGIN
      SELECT c_flag_yes
        INTO v_err_recs
        FROM cost_itm
       WHERE ccn = g_ccn
         AND bcr_type = c_bcr_type_ftr
         AND ((item_cost_error_at_this_level = g_error_id) OR
             (item_cost_error_at_lower_level = g_error_id))
         AND ROWNUM < 2;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_err_recs := c_flag_no;
   END;

   /* update ccn table to indicate results */
   IF g_target = c_target_all OR g_target = c_target_progress THEN
      v_prv_status := '3';
   ELSIF g_target = c_target_material THEN
      v_prv_status := '1';
   ELSE
      v_prv_status := c_glovia_null_string;
   END IF;

   IF v_src_bcr = c_bcr_type_ftr THEN
      g_buffer := 'DEBUG update ccn (1)';
      write_debug_log();

      UPDATE ccn
         SET prv_cost_asof_date = DECODE(g_net_chg, c_flag_no, std_cost_asof_date, prv_cost_asof_date),
             std_cost_asof_date = DECODE(g_net_chg, c_flag_no, ftr_cost_asof_date, std_cost_asof_date),
             ftr_cost_asof_date = DECODE(v_err_recs, c_flag_no, NULL, ftr_cost_asof_date),
--             ftr_eligible_for_roll_over = c_glovia_null_string,
             net_chg_cost_rollup_active = c_glovia_null_string,
             user_alpha1 = SUBSTR(user_alpha1, 1, 1) || v_prv_status || TO_CHAR(g_as_of_date, 'YYYYMMDD')
       WHERE ROWID = p_ccn_rowid;

   ELSIF v_src_bcr = c_bcr_type_ffs THEN
      g_buffer := 'DEBUG update ccn (2)';
      write_debug_log();

      UPDATE ccn
         SET prv_cost_asof_date = std_cost_asof_date,
             std_cost_asof_date = ffs_cost_asof_date,
             ftr_cost_asof_date = DECODE(v_err_recs, c_flag_yes, ffs_cost_asof_date, NULL),
             ffs_cost_asof_date = NULL,
             ffs_eligible_for_roll_over = c_glovia_null_string,
--             ftr_eligible_for_roll_over = DECODE(v_err_recs, c_flag_yes, ffs_eligible_for_roll_over,c_glovia_null_string),
             ftr_error_rollup_id = DECODE(v_err_recs, c_flag_yes, ffs_error_rollup_id, ftr_error_rollup_id),
             net_chg_cost_rollup_active = c_glovia_null_string,
             user_alpha1 = SUBSTR(user_alpha1, 1, 1) || v_prv_status || TO_CHAR(g_as_of_date, 'YYYYMMDD')
       WHERE ROWID = p_ccn_rowid ;

   ELSIF v_src_bcr = c_bcr_type_std THEN
      g_buffer := 'DEBUG update ccn (3)';
      write_debug_log();

      UPDATE ccn
         SET ftr_cost_asof_date = std_cost_asof_date,
             std_cost_asof_date = prv_cost_asof_date,
             prv_cost_asof_date = NULL,
             net_chg_cost_rollup_active = c_glovia_null_string,
             user_alpha1 = SUBSTR(user_alpha1, 1, 1) || v_prv_status || TO_CHAR(g_as_of_date, 'YYYYMMDD')
       WHERE ROWID = p_ccn_rowid;

   END IF;

   IF g_fin_detail = c_flag_yes THEN

      INSERT
        INTO mm_fin (
             ccn, mm_fin_seq, application, asof_date, created_date, usr_,
             ccn_tg_seq)
      VALUES (
             p_ccn, g_mm_fin_seq, 'CT', g_as_of_date, SYSDATE, p_opr,
             c_tg_costing);

   END IF;
   p_commit;

   g_final_step := c_flag_yes;
   -- step 5 if SOURCE was FTR then delete conditionaly
   IF v_src_bcr = c_bcr_type_ftr THEN
      g_del_cond := c_flag_yes ; -- delete conditionally
   END IF ;

   g_net_chg := c_flag_no;
   ctcrovu_delete(p_ccn, v_src_bcr);
   p_commit;

EXCEPTION
   WHEN OTHERS THEN
      ROLLBACK;
      IF g_final_step = c_flag_yes THEN
         g_msg := glovia.error_code || SQLCODE || glovia.del_bcr_type || v_src_bcr;
         RAISE_APPLICATION_ERROR(-20001,g_msg);
      ELSE
         RAISE;
      END IF;

   -- 実行中プロシジャ名を復元
   g_active_proc := v_save_active_proc;

END ctcrovu_main;


END C_F1503Q;
/
