CREATE OR REPLACE PACKAGE C_C0205Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : バッチCPO納期、着手日補正
  概要   : [所要量結果詳細] の要求または品目の属性に沿って、必要ならばCPO納期
           および着手日を補正する。
  名前   : C_C0205Q
  履歴   :
    2009-12-24  CR)ISHIGURO  新規作成  V1.001
    2010-06-22  CR)ISHIGURO  修正  V1.002
                - 間材のとき、稼働日WCを[MRPサイクル]から取得するように変更
*******************************************************************************/

  -- 主処理
  PROCEDURE pr_c0205q_main(
    p_jobcode           IN  VARCHAR2,
    p_execute_datetime  IN  VARCHAR2,
    p_log_directory     IN  VARCHAR2,
    p_ccn               IN  net_det.ccn%TYPE,
    p_mrp_cycle_id      IN  net_det.mrp_cycle_id%TYPE,
    p_mps_type          IN  net_det.mps_type%TYPE);

END C_C0205Q;
/

CREATE OR REPLACE PACKAGE BODY C_C0205Q AS

  -- グローバル定数
  c_program_name          CONSTANT VARCHAR2(8) := 'C_C0205Q';
  c_messageid_freemsg     CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT VARCHAR2(5) := 'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT VARCHAR2(5) := 'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT VARCHAR2(5) := 'X003I';  -- プログラム終了(正常)　※途中プログラム用
  c_messageid_abort_end   CONSTANT VARCHAR2(5) := 'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT VARCHAR2(5) := 'X999E';  -- 例外時出力(出力後処理終了)

  c_log_ext               CONSTANT VARCHAR2(4) := '.log';
  c_ret_code_ok           CONSTANT VARCHAR2(1) := '0';  -- 正常終了
  c_ret_code_error        CONSTANT VARCHAR2(1) := '2';  -- 異常終了
  c_mas_loc_all           CONSTANT VARCHAR2(3) := 'ALL';-- 全マスターロケーション
  c_cpo                   CONSTANT VARCHAR2(1) := 'X';  -- CPO
  c_cpo_to_po_conversion  CONSTANT VARCHAR2(1) := 'P';  -- CPOからPOへの変換
  c_flg_y                 CONSTANT VARCHAR2(1) := 'Y';  -- フラグY値
  c_flg_n                 CONSTANT VARCHAR2(1) := 'N';  -- フラグN値
  c_flg_empty             CONSTANT VARCHAR2(1) := ' ';  -- フラグ空値（Glovia.com仕様）
  c_str_empty             CONSTANT VARCHAR2(1) := ' ';  -- 空文字列（Glovia.com仕様）

  -- グローバル変数
  g_log_file_name       VARCHAR2(256);                -- ログファイル名
  g_userdate            DATE;                         -- 運用日付
  g_buffer              VARCHAR2(1024);               -- 作業領域
  g_update_count        NUMBER;                       -- [所要量結果詳細] 更新件数
  g_active_proc         CHAR(30);                     -- 実行中プロシジャ名

  -- 主処理
  PROCEDURE pr_main(
    p_jobcode       IN  VARCHAR2,
    p_ccn           IN  net_det.ccn%TYPE,
    p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
    p_mps_type      IN  net_det.mps_type%TYPE,
    p_ret_code      OUT VARCHAR2,
    p_ret_dtl_code  OUT VARCHAR2);

  -- 間材補正
  PROCEDURE pr_correct_indirect(
    p_ccn           IN  net_det.ccn%TYPE,
    p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
    p_mps_type      IN  net_det.mps_type%TYPE,
    p_mas_loc       IN  net_det.mas_loc%TYPE,
    p_budget_group  IN  VARCHAR2,
    p_wrkd_wc       IN  cal_wrkd.wrkd_wc%TYPE,
    p_ret_code      OUT VARCHAR2,
    p_ret_dtl_code  OUT VARCHAR2);

  -- 直材補正
  PROCEDURE pr_correct_direct(
    p_ccn           IN  net_det.ccn%TYPE,
    p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
    p_mps_type      IN  net_det.mps_type%TYPE,
    p_mas_loc       IN  net_det.mas_loc%TYPE,
    p_budget_group  IN  VARCHAR2,
    p_ret_code      OUT VARCHAR2,
    p_ret_dtl_code  OUT VARCHAR2);

  -- L/T日換算
  FUNCTION fn_convert_lt_in_days(
    p_lt            IN  item_ccn.fix_lt%TYPE,
    p_lt_in_hours   IN  item_ccn.fix_lt_in_hrs%TYPE)
    RETURN NUMBER;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : バッチログ出力
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_c0205q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
    p_mrp_cycle_id     : IN  MRPサイクルID
    p_mps_type         : IN  MPSタイプ
*******************************************************************************/
PROCEDURE pr_c0205q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  net_det.ccn%TYPE,
  p_mrp_cycle_id      IN  net_det.mrp_cycle_id%TYPE,
  p_mps_type          IN  net_det.mps_type%TYPE)
IS

  v_ret_code            VARCHAR2(1);              -- 処理結果コード
  v_ret_dtl_code        VARCHAR2(5);              -- 処理結果詳細コード
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'pr_c0205q_main';

  -- 開始ログを出力
  g_log_file_name :=
    p_execute_datetime || '_' || c_program_name || '_' || p_jobcode
      || c_log_ext;
  C_X9141Q.pr_createlog(p_ccn, p_log_directory, g_log_file_name);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_start,
    NULL);

  -- 入力引数ログを出力
  g_buffer :=
    '【パラメタ】CCN[' || p_ccn || '] ' ||
      'MPS_TYPE[' || NVL(p_mps_type, ' ') || '] ' ||
      'MRP_CYCLE_ID[' || NVL(p_mrp_cycle_ID, ' ') || ']';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
    g_buffer);

  -- ユーザ日付ログを出力
--pr_getuserdate(p_ccn, g_userdate);
--g_buffer := '【処理日】' || TO_CHAR(g_userdate, 'YYYY-MM-DD');
--c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg,
--  g_buffer);

  -- 主処理
  pr_main(p_jobcode, p_ccn, p_mrp_cycle_id, p_mps_type, v_ret_code,
    v_ret_dtl_code);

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

--  -- SQL例外メッセージをデバグログ出力（PT後に削除する）
--  C_DBGMSG(c_program_name || '.' || g_active_proc, SQLERRM);

    -- 例外異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_sqlerr,
      NULL);

END pr_c0205q_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : [MRPサイクル] に従って、順次、CPO納期、着手日補正処理を呼び出す。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode      : IN  ジョブコード
    p_ccn          : IN  会社コード
    p_mrp_cycle_id : IN  MRPサイクルID
    p_mps_type     : IN  MPSタイプ
    p_ret_code     : OUT 処理結果コード
                         （正常時: 0、異常時: 2）
    p_ret_dtl_code : OUT 処理結果詳細コード
                         （正常時: 空白、異常時: エラーメッセージID）
*******************************************************************************/
PROCEDURE pr_main(
  p_jobcode       IN  VARCHAR2,
  p_ccn           IN  net_det.ccn%TYPE,
  p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
  p_mps_type      IN  net_det.mps_type%TYPE,
  p_ret_code      OUT VARCHAR2,
  p_ret_dtl_code  OUT VARCHAR2)
IS

  v_budget_group        c_x113d.budget_group%TYPE;-- 作業用予算単位
  v_indirect_flg        VARCHAR2(1);              -- 作業用間材フラグ
  v_wrkd_wc             cal_wrkd.wrkd_wc%TYPE;    -- 作業用稼働日WC
  v_mas_loc             c_x113d.mas_loc%TYPE;     -- 作業用マスターロケーション
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- 更新件数を初期化
  g_update_count := 0;

  -- [MRPサイクル] から予算単位、間材フラグを取得
  SELECT m.cyc_user_alpha1,
         SUBSTR(m.cyc_user_alpha2, 1, 1) AS indirect_flg,
         SUBSTR(m.cyc_user_alpha3, 1, 8) AS wrkd_wc,
         x.mas_loc
    INTO v_budget_group,
         v_indirect_flg,
         v_wrkd_wc,
         v_mas_loc
    FROM mrp_cyc m
   INNER JOIN c_x113d x
           ON x.ccn          = m.ccn
          AND x.budget_group = m.cyc_user_alpha1
   WHERE m.ccn          = p_ccn
     AND m.mps_type     = p_mps_type
     AND m.mrp_cycle_id = p_mrp_cycle_id;

  IF v_indirect_flg = c_flg_y THEN
  -- 間材の場合

    -- 間材のCPOの納期、着手日補正
    pr_correct_indirect(p_ccn, p_mrp_cycle_id, p_mps_type, v_mas_loc,
      v_budget_group, v_wrkd_wc, p_ret_code, p_ret_dtl_code);

  ELSE
  -- 直材の場合

    -- 直材のCPOの納期、着手日補正
    pr_correct_direct(p_ccn, p_mrp_cycle_id, p_mps_type, v_mas_loc,
      v_budget_group, p_ret_code, p_ret_dtl_code);

  END IF;

  COMMIT;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_main;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 間材補正
  概要   : 納期を新たな着手日として納期を再計算し、再設定する。
  名前   : pr_correct_indirect
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_mrp_cycle_id : IN  MRPサイクルID
    p_mps_type     : IN  MRP/MPS種別
    p_mas_loc      : IN  マスターロケーション
    p_budget_group : IN  予算単位
    p_wrkd_wc      : IN  稼働日WC
    p_ret_code     : OUT 処理結果コード
                         （正常時: 0、異常時: 2）
    p_ret_dtl_code : OUT 処理結果詳細コード
                         （正常時: 空白、異常時: エラーメッセージID）
*******************************************************************************/
PROCEDURE pr_correct_indirect(
  p_ccn           IN  net_det.ccn%TYPE,
  p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
  p_mps_type      IN  net_det.mps_type%TYPE,
  p_mas_loc       IN  net_det.mas_loc%TYPE,
  p_budget_group  IN  VARCHAR2,
  p_wrkd_wc       IN  cal_wrkd.wrkd_wc%TYPE,
  p_ret_code      OUT VARCHAR2,
  p_ret_dtl_code  OUT VARCHAR2)
IS

--v_wrkd_wc             cal_wrkd.wrkd_wc%TYPE;      -- 作業用稼働日WC
  v_offset              item_ccn.fix_lt%TYPE;       -- 作業用L/T
  v_new_dock_del_date   net_det.dock_del_date%TYPE; -- 作業用納期
  v_new_start_date      net_det.start_date%TYPE;    -- 作業用開始日
  v_save_active_proc    CHAR(30);                   -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_correct_indirect';

  -- デフォールト処理結果コードを設定
  p_ret_code     := c_ret_code_ok;
  p_ret_dtl_code := c_str_empty;

---- 間材用のカレンダの稼働日WCを取得
--BEGIN
--
--  SELECT x.characters_short1
--    INTO v_wrkd_wc
--    FROM c_x107d x
--   WHERE x.ccn       = p_ccn
--     AND x.mas_loc   = c_mas_loc_all
--     AND x.code_key1 = 'MRP_CALENDAR'             -- MRPカレンダー
--     AND x.code_key2 = 'INDIRECT_MATERIAL';       -- 間材
--
--EXCEPTION
--  WHEN NO_DATA_FOUND THEN
--    -- 間材用の稼働日WCが設定されていません。
--    p_ret_code     := c_ret_code_error;
--    p_ret_dtl_code := 'E0058';
--    -- 実行中プロシジャ名を復元
--    g_active_proc := v_save_active_proc;
--    RETURN;
--END;

  DECLARE

    -- [所要量結果明細] 検索カーソル
    CURSOR cur_net_det IS
      SELECT c.item,
             c.revision,
             c.mrp_llc,
             n.mrp_llc_hdr,
             n.mrp_net_seq,
             n.ord_qty,
             n.dock_del_date,
             n.start_date,
             j.fix_lt,
             j.fix_lt_in_hrs,
             j.var_lt,
             j.var_lt_in_hrs
        FROM cnv_cpo c
       INNER JOIN net_det n            -- [x_netdet] ＋αによる結合
               ON n.ccn                = c.ccn
              AND n.mps_type           = c.mps_type
              AND n.mrp_cycle_id       = c.mrp_cycle_id
              AND n.mrp_llc            = c.mrp_llc
              AND n.item               = c.item
              AND n.revision           = c.revision
              AND n.pqx                = c_cpo
              AND n.cpo_is_converted   = c_flg_empty
              AND n.cpo_auto_conv_type = c.cpo_auto_conv_type
              AND n.not_convertible    = c_flg_empty
              AND n.user_alpha1        = p_budget_group
              AND RTRIM(SUBSTR(n.user_alpha3, 1, 16), ' ') IS NULL
       INNER JOIN item i       -- 主キー＋αによる結合
               ON i.item       = n.item
              AND i.revision   = n.revision
              AND i.configured = c_flg_empty
       INNER JOIN item_ccn j   -- 主キーによる結合
               ON j.ccn        = n.ccn
              AND j.item       = n.item
              AND j.revision   = n.revision
       WHERE c.ccn                = p_ccn
         AND c.mps_type           = p_mps_type
         AND c.mrp_cycle_id       = p_mrp_cycle_id
         AND c.cpo_auto_conv_type = c_cpo_to_po_conversion
         AND ( j.phantom = c_flg_empty
           OR  j.spare   = c_flg_empty
           OR  ( n.next_assem = c_str_empty AND n.source != 'DEP' ) );

  BEGIN

    -- [所要量結果明細] を検索
    FOR rec IN cur_net_det LOOP

      -- 稼働日補正した新開始日を取得
      v_new_start_date :=
        CAL_DATE(
          p_ccn     => p_ccn,
          p_in_date => rec.dock_del_date,
          p_offset  => 0,
--        p_wc      => v_wrkd_wc);
          p_wc      => p_wrkd_wc);

      -- L/Tを計算
      --!※端数は、CAL_DATE()内で処理される。
      v_offset :=
        fn_convert_lt_in_days(rec.fix_lt, rec.fix_lt_in_hrs)
        + fn_convert_lt_in_days(rec.var_lt, rec.var_lt_in_hrs) * rec.ord_qty;

      -- L/T日先の稼働日（=新納期）を取得
      v_new_dock_del_date :=
        CAL_DATE(
          p_ccn     => p_ccn,
          p_in_date => v_new_start_date,
          p_offset  => v_offset,
--        p_wc      => v_wrkd_wc);
          p_wc      => p_wrkd_wc);

      -- 新納期、新開始日を再設定
      UPDATE net_det n
         SET n.dock_del_date = v_new_dock_del_date,
             n.start_date    = v_new_start_date,
             n.user_alpha3   = TO_CHAR(n.start_date,'YYYYMMDD')
                               || TO_CHAR(n.dock_del_date,'YYYYMMDD')
       WHERE n.ccn          = p_ccn
         AND n.mps_type     = p_mps_type
         AND n.mrp_cycle_id = p_mrp_cycle_id
         AND n.mrp_llc_hdr  = rec.mrp_llc_hdr
         AND n.mrp_llc      = rec.mrp_llc
         AND n.item         = rec.item
         AND n.revision     = rec.revision
         AND n.mrp_net_seq  = rec.mrp_net_seq;

      -- 更新件数を更新
      g_update_count := g_update_count + 1;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_correct_indirect;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 直材補正
  概要   : [品目カレンダ] に存在する品目の場合、納期が休日ならば、納期を新たな
           着手日として納期を再計算し、再設定する。
  名前   : pr_correct_direct
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn          : IN  会社コード
    p_mrp_cycle_id : IN  MRPサイクルID
    p_mps_type     : IN  MRP/MPS種別
    p_mas_loc      : IN  マスターロケーション
    p_budget_group : IN  予算単位
    p_ret_code     : OUT 処理結果コード
                         （正常時: 0、異常時: 2）
    p_ret_dtl_code : OUT 処理結果詳細コード
                         （正常時: 空白、異常時: エラーメッセージID）
*******************************************************************************/
PROCEDURE pr_correct_direct(
  p_ccn           IN  net_det.ccn%TYPE,
  p_mrp_cycle_id  IN  net_det.mrp_cycle_id%TYPE,
  p_mps_type      IN  net_det.mps_type%TYPE,
  p_mas_loc       IN  net_det.mas_loc%TYPE,
  p_budget_group  IN  VARCHAR2,
  p_ret_code      OUT VARCHAR2,
  p_ret_dtl_code  OUT VARCHAR2)
IS

  v_offset              item_ccn.fix_lt%TYPE;     -- 作業用L/T
  v_new_start_date      net_det.start_date%TYPE;  -- 作業用納期
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名

BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_correct_direct';

  -- デフォールト処理結果コードを設定
  p_ret_code     := c_ret_code_ok;
  p_ret_dtl_code := c_str_empty;

  DECLARE

    -- [所要量結果明細] 検索カーソル
    CURSOR cur_net_det IS
      SELECT a.wrkd_wc,
             c.item,
             c.revision,
             c.mrp_llc,
             n.mrp_llc_hdr,
             n.mrp_net_seq,
             n.ord_qty,
             n.dock_del_date,
             n.start_date,
             w.cal_date AS new_dock_del_date,
             j.fix_lt,
             j.fix_lt_in_hrs,
             j.var_lt,
             j.var_lt_in_hrs
        FROM c_a110d a
       INNER JOIN cnv_cpo c      -- 主キーによる結合
               ON c.ccn          = a.ccn
              AND c.mps_type     = p_mps_type
              AND c.mrp_cycle_id = p_mrp_cycle_id
              AND c.item         = a.item
              AND c.revision     = a.revision
              AND c.cpo_auto_conv_type = c_cpo_to_po_conversion
       INNER JOIN net_det n            -- 外部キー [x_netdet]＋α による結合
               ON n.ccn                = c.ccn
              AND n.mps_type           = c.mps_type
              AND n.mrp_cycle_id       = c.mrp_cycle_id
              AND n.mrp_llc            = c.mrp_llc
              AND n.item               = c.item
              AND n.revision           = c.revision
              AND n.pqx                = c_cpo
              AND n.cpo_is_converted   = c_flg_empty
              AND n.cpo_auto_conv_type = c.cpo_auto_conv_type
              AND n.not_convertible    = c_flg_empty
              AND n.user_alpha1        = p_budget_group
              AND RTRIM(SUBSTR(n.user_alpha3, 1, 16), ' ') IS NULL
       INNER JOIN cal_wrkd l   -- 主キー＋αによる結合
               ON l.ccn        = n.ccn
              AND l.wrkd_wc    = a.wrkd_wc
              AND l.wrkd_type  = 'CUR'
              AND l.cal_date   = n.dock_del_date
              AND l.cal_date_is_holiday = c_flg_y
       INNER JOIN wrk_cald w   -- 主キーによる結合
               ON w.ccn        = l.ccn
              AND w.wrkd_wc    = l.wrkd_wc
              AND w.wrkd_type  = l.wrkd_type
              AND w.wrk_date   = l.wrk_date
       INNER JOIN item i       -- 主キー＋αによる結合
               ON i.item       = n.item
              AND i.revision   = n.revision
              AND i.configured = c_flg_empty
       INNER JOIN item_ccn j   -- 主キーによる結合
               ON j.ccn        = n.ccn
              AND j.item       = n.item
              AND j.revision   = n.revision
       WHERE a.ccn     = p_ccn
         AND a.mas_loc = p_mas_loc;

  BEGIN

    -- [所要量結果明細] を検索
    FOR rec IN cur_net_det LOOP

      -- L/Tを計算
      --!※端数は、CAL_DATE()内で処理される。
      v_offset :=
        fn_convert_lt_in_days(rec.fix_lt, rec.fix_lt_in_hrs)
        + fn_convert_lt_in_days(rec.var_lt, rec.var_lt_in_hrs) * rec.ord_qty;
      -- 過去方向への稼働日検索のため負値に変換
      v_offset := -(v_offset);

      -- L/T日前の稼働日（=開始日）を取得
      v_new_start_date :=
        CAL_DATE(
          p_ccn     => p_ccn,
          p_in_date => rec.new_dock_del_date,
          p_offset  => v_offset,
          p_wc      => rec.wrkd_wc);

      -- 納期、開始日を再設定
      UPDATE net_det n
         SET n.dock_del_date = rec.new_dock_del_date,
             n.start_date    = v_new_start_date,
             n.user_alpha3   = TO_CHAR(n.start_date,'YYYYMMDD')
                               || TO_CHAR(n.dock_del_date,'YYYYMMDD')
       WHERE n.ccn          = p_ccn
         AND n.mps_type     = p_mps_type
         AND n.mrp_cycle_id = p_mrp_cycle_id
         AND n.mrp_llc_hdr  = rec.mrp_llc_hdr
         AND n.mrp_llc      = rec.mrp_llc
         AND n.item         = rec.item
         AND n.revision     = rec.revision
         AND n.mrp_net_seq  = rec.mrp_net_seq;

      -- 更新件数を更新
      g_update_count := g_update_count + 1;

    END LOOP;

  END;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

END pr_correct_direct;

/*******************************************************************************
  タイプ : ファンクション
  機能   : L/T日換算
  概要   : L/Tが時間単位の場合に、日に換算する。
  名前   : fn_convert_lt_in_days
--------------------------------------------------------------------------------
  パラメタ一覧
    p_lt          : IN  L/T（単位は、日または時間）
    p_lt_in_hours : IN  時間単位L/Tフラグ
--------------------------------------------------------------------------------
  戻り値
    NUMBER（日換算されたL/T）
*******************************************************************************/
FUNCTION fn_convert_lt_in_days(
  p_lt            IN  item_ccn.fix_lt%TYPE,
  p_lt_in_hours   IN  item_ccn.fix_lt_in_hrs%TYPE)
  RETURN NUMBER
IS

BEGIN

  RETURN
    CASE p_lt_in_hours
      WHEN c_flg_y THEN
        p_lt / 24
      ELSE
        p_lt
    END;

END fn_convert_lt_in_days;

END C_C0205Q;
/

