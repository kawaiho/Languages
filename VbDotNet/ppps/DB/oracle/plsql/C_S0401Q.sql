CREATE OR REPLACE PACKAGE GLOVIA.C_S0401Q IS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : かんばん発注品CPO削除
    概要   : かんばん発注品のCPOを削除します
    名前   : C_S0401Q
    履歴   :
      2017-11-06  CR)Keita TATAMI   新規作成
      2017-11-06  CR)Keita TATAMI   パラメータがNULL値の場合のログ出力内容を修正
  *******************************************************************************/
  PROCEDURE pr_s0401Q_OnlineMain(
        p_jobcode               IN  VARCHAR2
      , p_execute_datetime      IN  VARCHAR2
      , p_detail_log_dir        IN  VARCHAR2
      , p_ccn                   IN  mrp_job.ccn%TYPE
      , p_mrp_cycle             IN  mrp_job.mrp_cycle_id%TYPE
      , p_mps_type              IN  mrp_job.mps_type%TYPE       DEFAULT ' '
    );
  PROCEDURE pr_s0401Q_Main(
        p_jobcode               IN VARCHAR2
      , p_execute_datetime      IN VARCHAR2
      , p_detail_log_dir        IN VARCHAR2
      , p_ccn                   IN mrp_job.ccn%TYPE
      , p_mrp_cycle             IN mrp_job.mrp_cycle_id%TYPE
      , p_mps_type              IN mrp_job.mps_type%TYPE        DEFAULT ' '
    );
END C_S0401Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_S0401Q IS
  ----------------------------------------------------------<< 共通設定項目 >>
  c_messageid_freemsg     CONSTANT  VARCHAR2(5)   :=  'X000I';  -- フリーメッセージ用
  c_messageid_start       CONSTANT  VARCHAR2(5)   :=  'X001I';  -- プログラム開始
  c_messageid_normal_end  CONSTANT  VARCHAR2(5)   :=  'X002I';  -- プログラム終了(正常)
  c_messageid_proc_end    CONSTANT  VARCHAR2(5)   :=  'X003I';  -- プログラム終了(正常) ※途中プログラム用
  c_messageid_abort_end   CONSTANT  VARCHAR2(5)   :=  'X009E';  -- プログラム終了(異常)
  c_messageid_sqlerr      CONSTANT  VARCHAR2(5)   :=  'X999E';  -- 例外時出力(出力後処理終了)
  c_messageid_error       CONSTANT  VARCHAR2(5)   :=  'E0302';  -- かんばん発注品CPO削除処理でエラーが発生しました。
  c_messageid_error_msg   CONSTANT  VARCHAR2(100) :=  'かんばん発注品CPO削除処理でエラーが発生しました。';
  -- ログファイル関連
  c_log_ext               CONSTANT  VARCHAR2(4)   := '.log';
  g_file_name                       VARCHAR2(100);
  -- システム日付
  g_sysdate                         VARCHAR2(14);
  -- 運用日付
  g_userdate                        DATE;
  -- 運用月
  g_usermonth                       NUMBER(6);
  -- MRP基準日
  g_basedate                        DATE;
  -- 実行中プロシジャ名
  g_active_proc                     VARCHAR2(30);
  -- 引数例外
  argument_exception                EXCEPTION;
  ----------------------------------------------------------<< ＰＧ別変更項目 >>
  -- ローカルファンクション戻り値
  ex_return_no_data                 EXCEPTION;                        -- データなし
  ex_return_error                   EXCEPTION;                        -- 異常終了
  -- プログラム名
  c_program_name          CONSTANT  VARCHAR2(8)   :=  'C_S0401Q';
  -- プログラム名
  c_execute_kbn           CONSTANT  VARCHAR2(8)   :=  'ONLINE';
  -- MPSのMPS_TYPE文字列
  c_mps_mps_type          CONSTANT  VARCHAR2(3)   :=  'CUR';
  -- オペレータID：バッチ処理
  c_opr_bat               CONSTANT  VARCHAR2(3)   :=  'BAT';
  -- 作業領域
  g_buffer                          VARCHAR2(1024);
  -- 正常終了
  c_ret_code_ok           CONSTANT  NUMBER        := 0;
  -- かんばん所要量結果バックアップの保存日数（汎用マスタに未設定の場合のみ使用する）
  c_kanban_cpo_save_days  CONSTANT  NUMBER        := 90;



  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： かんばん発注品CPO削除
    概要   ： かんばん発注品のCPOを削除します
    名前   ： pr_s0401Q_OnlineMain
  --------------------------------------------------------------------------------
    パラメタ一覧
    p_jobcode               ：ジョブコード
    p_execute_datetime      ：実行日時(YYYYMMDDHH24MISS)
    p_detail_log_dir        ：ログディレクトリ
    p_ccn                   ：会社コード
    p_mrp_cycle             ：MRPサイクル
    p_mps_type              ：MPSタイプ
  *******************************************************************************/
  PROCEDURE pr_s0401Q_OnlineMain(
        p_jobcode               IN  VARCHAR2
      , p_execute_datetime      IN  VARCHAR2
      , p_detail_log_dir        IN  VARCHAR2
      , p_ccn                   IN  mrp_job.ccn%TYPE
      , p_mrp_cycle             IN  mrp_job.mrp_cycle_id%TYPE
      , p_mps_type              IN  mrp_job.mps_type%TYPE       DEFAULT ' '
    )
    IS
      -- ファンクション名
      c_function_name             CONSTANT  CHAR(30)      := 'pr_s0401Q_OnlineMain';
      v_save_active_proc                    VARCHAR2(30);
    BEGIN
      g_active_proc := c_function_name;
      C_S0401Q.pr_s0401Q_Main( p_jobcode, p_execute_datetime, p_detail_log_dir, p_ccn, p_mrp_cycle, p_mps_type );
  END pr_s0401Q_OnlineMain;

  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： かんばん発注品CPO削除メイン
    概要   ： ＭＲＰをバッチ処理で起動する。
    名前   ： pr_s0401Q_Main
  --------------------------------------------------------------------------------
    パラメタ一覧
    p_jobcode               ：ジョブコード
    p_execute_datetime      ：実行日時(YYYYMMDDHH24MISS)
    p_detail_log_dir        ：ログディレクトリ
    p_ccn                   ：会社コード
    p_mrp_cycle             ：MRPサイクル
    p_mps_type              ：MPSタイプ
  *******************************************************************************/
  PROCEDURE pr_s0401Q_Main(
        p_jobcode               IN  VARCHAR2
      , p_execute_datetime      IN  VARCHAR2
      , p_detail_log_dir        IN  VARCHAR2
      , p_ccn                   IN  mrp_job.ccn%TYPE
      , p_mrp_cycle             IN  mrp_job.mrp_cycle_id%TYPE
      , p_mps_type              IN  mrp_job.mps_type%TYPE        DEFAULT ' '
    )
    IS
      c_function_name             CONSTANT CHAR(30) :=  'pr_s0401Q_Main';
      v_save_active_proc          VARCHAR2(30);
      param_check                 BOOLEAN           :=  FALSE;
      target_rownum               NUMBER            :=  0;
      kanban_cpo_save_days        c_x107d.numerical1%TYPE;
      ret_code                    NUMBER            :=  0;
      job_no                      c_s303d.job_no%TYPE;

    BEGIN
      ------------------------------------------
      -- 実行プロシジャ情報設定
      ------------------------------------------
      g_active_proc := c_function_name;

      ------------------------------------------
      -- システムセッティング
      ------------------------------------------
      glovia.system('BAT','');

      ------------------------------------------
      -- 共通初期処理
      ------------------------------------------
      -- ログ生成
      g_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
      C_X9141Q.PR_CREATELOG( p_ccn, p_detail_log_dir, g_file_name );
      -- 開始ログ出力
      C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_start, 'かんばん発注品CPO削除を開始します。' );
      -- 業務日付取得
      g_userdate := C_X9101Q.FN_GET_PEVE_DATE( p_ccn );
      -- 業務日付ログ出力
      g_buffer := '処理日    = ' || to_char( g_userdate, 'YYYY-MM-DD' );
      C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      -- 会社コードログ出力
      g_buffer := 'CCN       = ' || NVL( p_ccn, '(NULL)' );
      C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      -- MRP_CYCLEログ出力
      g_buffer := 'MRP_CYCLE = ' || NVL( p_mrp_cycle, '(NULL)' );
      C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      -- MPS_TYPEログ出力
      g_buffer := 'MPS_TYPE  = ' || NVL( p_mps_type, '(NULL)' );
      C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

      ------------------------------------------
      -- 引数チェック
      ------------------------------------------
      if p_jobcode is null or TRIM(p_jobcode) is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「ジョブコード」が未設定です。' );
        param_check := TRUE;
      end if;
      if p_execute_datetime is null or TRIM(p_execute_datetime) is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「実行日時」が未設定です。' );
        param_check := TRUE;
      end if;
      if p_detail_log_dir is null or TRIM(p_detail_log_dir) is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「ログディレクトリ」が未設定です。' );
        param_check := TRUE;
      end if;
      if p_ccn is null or TRIM(p_ccn) is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「会社コード」が未設定です。' );
        param_check := TRUE;
      end if;
      if p_mrp_cycle is null or TRIM(p_mrp_cycle) is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「MRPサイクル」が未設定です。' );
        param_check := TRUE;
      end if;
      if p_mps_type is null then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタ「MPSタイプ」が未設定です。' );
        param_check := TRUE;
      end if;
      if param_check then
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, '必須パラメタが設定されていません。' );
        raise argument_exception;
      end if;

      ------------------------------------------
      -- メイン処理
      ------------------------------------------
      BEGIN

        -- 1) MRPで算出された所要量結果から、かんばん発注品の所要量をバックアップテーブルに登録する。

        -- かんばん所要量結果バックアップ管理No採番
        C_X9131Q.pr_get_del_cpo_job_no(p_ccn, c_opr_bat, c_program_name, ret_code, job_no);

        if ret_code <> c_ret_code_ok then
          C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, 'かんばん所要量結果バックアップ管理No採番で異常。' );
          raise ex_return_error;
        end if;

        INSERT
        INTO
            C_S303D
        (
            JOB_NO
           ,DTL_NO
           ,CCN
           ,MPS_TYPE
           ,MRP_CYCLE_ID
           ,MRP_LLC_HDR
           ,MRP_LLC
           ,ITEM
           ,REVISION
           ,MRP_NET_SEQ
           ,DUE_DATE
           ,PQX
           ,SOURCE
           ,REFERENCE
           ,REF_LINE
           ,MAS_LOC
           ,MOVE_FLAG
           ,ORD_QTY
           ,DOCK_DEL_DATE
           ,NEXT_ASSEM
           ,NET_AVAIL_QTY
           ,CPO_IS_CONVERTED
           ,RTNG_USED
           ,SCHED_CODE
           ,WO_ORD_QTY
           ,NEXT_ASSEM_REVISION
           ,START_DATE
           ,CPO_CONV_DATE
           ,CPO_CONV_QTY
           ,CPO_CONV_DOCK_DEL_DATE
           ,CPO_CONV_OPERATOR_ID
           ,ORDER_TYPE
           ,ORDER_NUM
           ,ORDER_LINE
           ,RP_SCHED
           ,CPO_CONV_TIME
           ,DUE_ADATE
           ,ALLOWABLE_CONV_QTY
           ,PEGGED
           ,APS_START_DATE
           ,APS_END_DATE
           ,APS_START_TIME
           ,APS_END_TIME
           ,ACCEPT_APS_DATES_FLAG
           ,FIX
           ,APS_PLAN_ID
           ,ORDER_DEL_NUM
           ,WC
           ,SOURCE_CCN
           ,SOURCE_MAS_LOC
           ,MAT_SUPPLY
           ,CPO_AUTO_CONV_TYPE
           ,LOCATION
           ,ENT_NET_AVAIL_QTY
           ,NOT_CONVERTIBLE
           ,MAS_LOC_TYPE
           ,APS_DATES_SYNC
           ,PRODUCTION_BUCKET
           ,DEMAND_CUSTOMER
           ,CUS_BUY_LOC
           ,SUB_BOM_USEQ
           ,ALLOW_SUBSTITUTE
           ,SUB_PRIORITY_ASC
           ,REQD_OR_SUB_ITEM
           ,REQD_OR_SUB_REV
           ,SUB_RENETTING
           ,DUE_TIME
           ,ORDER_DATE
           ,ORDER_TIME
           ,DOCK_DEL_TIME
           ,START_TIME
           ,SUB_EXC_GRP
           ,SUB_EXCL_GRP
           ,USER_ALPHA1
           ,USER_ALPHA2
           ,USER_ALPHA3
           ,USER_NUM1
           ,USER_NUM2
           ,USER_NUM3
           ,USER_DATE
           ,USER_TIME
           ,LOCK_DATE
           ,LOCK_TIME
           ,INSERT_DTM
           ,INSERT_PROGRAM
           ,INSERT_ID
           ,UPDATE_DTM
           ,UPDATE_PROGRAM
           ,UPDATE_ID
        )
        SELECT
            job_no
           ,ROW_NUMBER() OVER (PARTITION BY CCN ORDER BY CCN, MPS_TYPE, MRP_CYCLE_ID,MRP_LLC_HDR,MRP_LLC,ITEM,REVISION)
           ,net.CCN
           ,net.MPS_TYPE
           ,net.MRP_CYCLE_ID
           ,net.MRP_LLC_HDR
           ,net.MRP_LLC
           ,net.ITEM
           ,net.REVISION
           ,net.MRP_NET_SEQ
           ,net.DUE_DATE
           ,net.PQX
           ,net.SOURCE
           ,net.REFERENCE
           ,net.REF_LINE
           ,net.MAS_LOC
           ,net.MOVE_FLAG
           ,net.ORD_QTY
           ,net.DOCK_DEL_DATE
           ,net.NEXT_ASSEM
           ,net.NET_AVAIL_QTY
           ,net.CPO_IS_CONVERTED
           ,net.RTNG_USED
           ,net.SCHED_CODE
           ,net.WO_ORD_QTY
           ,net.NEXT_ASSEM_REVISION
           ,net.START_DATE
           ,net.CPO_CONV_DATE
           ,net.CPO_CONV_QTY
           ,net.CPO_CONV_DOCK_DEL_DATE
           ,net.CPO_CONV_OPERATOR_ID
           ,net.ORDER_TYPE
           ,net.ORDER_NUM
           ,net.ORDER_LINE
           ,net.RP_SCHED
           ,net.CPO_CONV_TIME
           ,net.DUE_ADATE
           ,net.ALLOWABLE_CONV_QTY
           ,net.PEGGED
           ,net.APS_START_DATE
           ,net.APS_END_DATE
           ,net.APS_START_TIME
           ,net.APS_END_TIME
           ,net.ACCEPT_APS_DATES_FLAG
           ,net.FIX
           ,net.APS_PLAN_ID
           ,net.ORDER_DEL_NUM
           ,net.WC
           ,net.SOURCE_CCN
           ,net.SOURCE_MAS_LOC
           ,net.MAT_SUPPLY
           ,net.CPO_AUTO_CONV_TYPE
           ,net.LOCATION
           ,net.ENT_NET_AVAIL_QTY
           ,net.NOT_CONVERTIBLE
           ,net.MAS_LOC_TYPE
           ,net.APS_DATES_SYNC
           ,net.PRODUCTION_BUCKET
           ,net.DEMAND_CUSTOMER
           ,net.CUS_BUY_LOC
           ,net.SUB_BOM_USEQ
           ,net.ALLOW_SUBSTITUTE
           ,net.SUB_PRIORITY_ASC
           ,net.REQD_OR_SUB_ITEM
           ,net.REQD_OR_SUB_REV
           ,net.SUB_RENETTING
           ,net.DUE_TIME
           ,net.ORDER_DATE
           ,net.ORDER_TIME
           ,net.DOCK_DEL_TIME
           ,net.START_TIME
           ,net.SUB_EXC_GRP
           ,net.SUB_EXCL_GRP
           ,net.USER_ALPHA1
           ,net.USER_ALPHA2
           ,net.USER_ALPHA3
           ,net.USER_NUM1
           ,net.USER_NUM2
           ,net.USER_NUM3
           ,net.USER_DATE
           ,net.USER_TIME
           ,TRUNC(SYSDATE)
           ,TO_CHAR(SYSDATE,'HH24MISS')
           ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
           ,c_program_name
           ,c_opr_bat
           ,TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
           ,c_program_name
           ,c_opr_bat
        FROM
            NET_DET net
        where   exists  (
                          select    1
                          from      MRP_CYC cyc
                          where     cyc.CCN           = net.CCN
                                and cyc.MPS_TYPE      = net.MPS_TYPE
                                and cyc.MRP_CYCLE_ID  = net.MRP_CYCLE_ID
                        )
            and exists  (
                          select    1
                          from      C_S101D s101d
                          where     s101d.CCN           = net.CCN
                                and s101d.ITEM          = net.ITEM
                                and s101d.REVISION      = net.REVISION
                                and s101d.BUDGET_GROUP  = net.USER_ALPHA1
                                --and s101d.ORDER_TYPE    = 'D'
                                and s101d.DELV_TYPE     = 'D'  -- 納入区分 
-- ３ヶ月情報で参照している日付に合わせない
                                and net.DUE_DATE        between   s101d.EFFBEG_DATE   and   s101d.EFFEND_DATE
--                                and net.DOCK_DEL_DATE   between   s101d.EFFBEG_DATE   and   s101d.EFFEND_DATE
                        )
          and net.CCN             = p_ccn
          and net.MPS_TYPE        = p_mps_type
          and net.MRP_CYCLE_ID    = p_mrp_cycle
          and net.PQX             = 'X'
          and net.SOURCE          = 'CPO'
        ;

        target_rownum := SQL%ROWCOUNT;
        g_buffer := 'かんばん所要量結果バックアップ　合計「' || TO_CHAR(target_rownum) || '件」を登録しました。';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

        -- 2) バックアップテーブルの古いデータを削除する。
        -- 2)①汎用マスタからかんばんCPO保存日数を取得する。
        begin
          SELECT 
              NUMERICAL1
          INTO kanban_cpo_save_days
          FROM
              C_X107D
          WHERE
              CCN = p_ccn
          AND MAS_LOC = 'ALL'
          AND CODE_KEY1 = 'KANBAN_CPO_SAVE_DAYS'
          ;
        exception
          when no_data_found then
            kanban_cpo_save_days := c_kanban_cpo_save_days;
        end;

        g_buffer := 'かんばん所要量結果バックアップの保存日数「' || TO_CHAR(kanban_cpo_save_days) || '」日';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

        -- 2)②バックアップテーブルから該当レコードを削除する。
        DELETE FROM C_S303D
        WHERE
            TO_DATE(SUBSTRB(INSERT_DTM, 1, 10), 'YYYY/MM/DD') <= SYSDATE - kanban_cpo_save_days
        ;

        target_rownum := SQL%ROWCOUNT;
        g_buffer := 'かんばん所要量結果バックアップ　合計「' || TO_CHAR(target_rownum) || '件」を削除しました。';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

        -- 3) MRPで算出された所要量結果から、かんばん発注品の所要量を削除する。
        delete
        from    NET_DET net
        where   exists  (
                          select    1
                          from      MRP_CYC cyc
                          where     cyc.CCN           = net.CCN
                                and cyc.MPS_TYPE      = net.MPS_TYPE
                                and cyc.MRP_CYCLE_ID  = net.MRP_CYCLE_ID
                        )
            and exists  (
                          select    1
                          from      C_S101D s101d
                          where     s101d.CCN           = net.CCN
                                and s101d.ITEM          = net.ITEM
                                and s101d.REVISION      = net.REVISION
                                and s101d.BUDGET_GROUP  = net.USER_ALPHA1
                                --and s101d.ORDER_TYPE    = 'D'
                                and s101d.DELV_TYPE     = 'D'  -- 納入区分 
-- ３ヶ月情報で参照している日付に合わせない
                                and net.DUE_DATE        between   s101d.EFFBEG_DATE   and   s101d.EFFEND_DATE
--                                and net.DOCK_DEL_DATE   between   s101d.EFFBEG_DATE   and   s101d.EFFEND_DATE
                        )
            and net.CCN             = p_ccn
            and net.MPS_TYPE        = p_mps_type
            and net.MRP_CYCLE_ID    = p_mrp_cycle
            and net.PQX             = 'X'
            and net.SOURCE          = 'CPO';

        -- 件数確認
        target_rownum := SQL%ROWCOUNT;
        g_buffer := '所要量結果　合計「' || TO_CHAR(target_rownum) || '件」を削除しました。';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

        -- コミット
        COMMIT;
        g_buffer := '修正をコミットしました。';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        -- 終了ログ
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_normal_end, 'かんばん発注品CPO削除を正常終了します。' );

      EXCEPTION
        WHEN ex_return_error THEN
          -- ロールバック
          ROLLBACK;
          g_buffer := '修正をロールバックしました。';
          C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
          -- 異常終了ログの出力
          C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_error, c_messageid_error_msg );
          C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_abort_end, 'かんばん発注品CPO削除を異常終了します。' );
      END;
    EXCEPTION
      WHEN OTHERS THEN
        -- ロールバック
        ROLLBACK;
        g_buffer := '修正をロールバックしました。';
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        -- 例外異常終了ログの出力
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_sqlerr, NULL );
        C_X9141Q.PR_WRITELOG( c_program_name, g_active_proc, c_messageid_abort_end, 'かんばん発注品CPO削除を異常終了(例外)します。' );
  END pr_s0401Q_Main;

END C_S0401Q;
/
