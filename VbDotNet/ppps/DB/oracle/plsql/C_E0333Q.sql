CREATE OR REPLACE PACKAGE GLOVIA.C_E0333Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（円筒リビルト品反映）バッチ
  概要   : 
  名前   : C_E0333Q
  履歴   :
    2015-06-01  FW)YONEYAMA  新規作成  V1.001
    2015-08-25  FW)YONEYAMA  更新      V1.002
         ・日報承認テーブルの反映処理を追加
         ・日報ヘッダテーブルの反映処理を追加
    2015-09-25  FW)YONEYAMA  更新      V1.003
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0333q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0333Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0333Q AS

  ----------------------------
  -- グローバル定数定義
  ---------------------------- 

  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0333Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';          -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';          -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';          -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';          -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';          -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;                -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;              -- 異常終了


  -- メッセージ一覧のID番号と内容を定義
  c_messageid_E0188         CONSTANT VARCHAR2(5)   := 'E0188';
  c_message_E0188           CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(150) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  c_messageid_E0176         CONSTANT VARCHAR2(10)  := 'E0176';  
  c_message_E0176           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */


  -- 他の定数
  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';             -- 空値
  c_num_type1               CONSTANT VARCHAR2(7)   := 'E_ISSUE';       -- 番号種別：品番振替（出庫）peve入出庫履歴No取得用

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';                               -- 汎用マスタのマスタロケーションの設定値
  c_x107d_code_key1         CONSTANT VARCHAR2(30)  := 'DAILY_REPORT_TIGHTENED_CLASS';      -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)   := '31';                                -- 円筒リビルトの日報コード
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */


  c_no_link                 CONSTANT VARCHAR2(1)  := '0';             -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';             -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';             -- 反映処理中

  -- 理由コード
  c_reason_item_return      CONSTANT VARCHAR2(4)  := 'I106';          -- 材料消費戻し

  -- 入出庫コード
  c_in_out_code_in          CONSTANT VARCHAR2(4)  := '1';             -- 入庫

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  -- 日報承認区分の取得カーソル
  CURSOR cur_c_x107d_2ndkey(
      x_ccn         VARCHAR2
    , x_mas_loc     VARCHAR2
    , x_code_key1   VARCHAR2
  )
  IS
    SELECT
        code_key2
      , characters_short1
      , characters_short2
    FROM
      c_x107d 
    WHERE
          c_x107d.ccn       = x_ccn
      AND c_x107d.mas_loc   = x_mas_loc
      AND c_x107d.code_key1 = x_code_key1
      AND NVL( c_x107d.characters_short1, c_glovia_null_string ) <> c_glovia_null_string
    ORDER BY
      code_key2
  ;
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */

  -- 新品の材料戻しのデータを取得するカーソル(peve入出庫履歴作成用)
  CURSOR cur_peve_add_data(
      x_ccn         VARCHAR2
  )
  IS
     SELECT
         a.ccn               -- 会社コード
       , a.budget_group      -- 予算単位コード
       , a.prod_date         -- 生産日
       , a.item              -- 品目
       , a.revision          -- 版数
       , SUM( a.in_out_qty06 ) AS in_out_qty06   -- 入出庫数06(円筒 引渡し数-リビルト)
       , x113d.mas_loc       -- マスタLOC
       , item_c.stock_um       AS stock_um       -- 在庫単位
       , item_c.buy_um         AS buy_um         -- 購買単位
       , CASE WHEN item_c.stock_um = item_c.buy_um
           THEN
             1
           ELSE
             CASE WHEN um_itm.um_itm_scalar IS NULL
               THEN
                 -- [品目単位換算マスタ]が取得できない
                 NVL( um_gen.um_scalar, 0 )   
               ELSE
                 -- [品目単位換算マスタ]が取得できた
                 um_itm.um_itm_scalar
             END
         END                   AS scalar         -- 単位換算値
     FROM
       zv_c_u282d  a     /* [作業日報完成実績情報(円筒・リビルト)] */
       INNER JOIN
         ( SELECT DISTINCT
               head.ccn
             , head.budget_group
             , head.prod_date
           FROM
             zv_c_u281d  head  /* [作業日報ヘッダ(円筒・リビルト)] */
           WHERE
                 head.ccn      = x_ccn
             AND head.link_flg = c_edit_target
       ) b
          ON  b.ccn          = a.ccn
         AND  b.budget_group = a.budget_group
         AND  b.prod_date    = a.prod_date
       INNER JOIN c_x113d  x113d           /* [予算単位マスタ] */
          ON  x113d.ccn          = a.ccn
         AND  x113d.budget_group = a.budget_group
       INNER JOIN item_ccn  item_c         /* [品目マスタ] */
          ON  item_c.ccn        = a.ccn
         AND  item_c.item       = a.item
         AND  item_c.revision   = a.revision
       LEFT OUTER JOIN um_itm_s  um_itm    /* [品目単位換算マスタ] */
          ON  um_itm.item       = item_c.item
         AND  um_itm.revision   = item_c.revision
         AND  um_itm.um_itm_in  = item_c.buy_um
         AND  um_itm.um_itm_out = item_c.stock_um
       LEFT OUTER JOIN um_gen_s  um_gen    /* [一般単位換算マスタ] */
          ON  um_gen.um_in      = item_c.buy_um
         AND  um_gen.um_out     = item_c.stock_um
     WHERE
       a.in_out_qty06 <> 0
     GROUP BY
         a.ccn               -- 会社コード
       , a.budget_group      -- 予算単位コード
       , a.prod_date         -- 生産日
       , a.item              -- 品目
       , a.revision          -- 版数
       , x113d.mas_loc       -- マスタLOC
       , item_c.stock_um     -- 在庫単位
       , item_c.buy_um       -- 購買単位
       , CASE WHEN item_c.stock_um = item_c.buy_um
          THEN
            1
          ELSE
            CASE WHEN um_itm.um_itm_scalar IS NULL
              THEN
                NVL( um_gen.um_scalar, 0 )
              ELSE
                um_itm.um_itm_scalar
            END
        END                  -- 単位換算値
     ;


  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  FUNCTION fn_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 作業日報ヘッダ反映開始更新処理( 連携フラグを1 → 2にする ）
  FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER;

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
    p_ccn         IN  VARCHAR2
    );

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  );
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */

  -- 新品材料戻し履歴再作成処理
  PROCEDURE pr_regenerate_rebuilt_data(
    p_ccn         IN  VARCHAR2
  );

  -- peve入出庫履歴削除処理
  PROCEDURE pr_delete_c206d(
    p_ccn         IN  VARCHAR2
  );

  -- peve入出庫履歴追加処理
  PROCEDURE pr_add_c206d(
    p_c206d       IN  c_c206d%ROWTYPE
  );

  -- 作業日報ヘッダ反映終了更新処理( 連携フラグを2 → 0にする ）
  PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(円筒リビルト品反映）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0333q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0333q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_e0333q_main';

  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.003 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.003 */
  
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  g_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(g_peve_date, 'YYYY-MM-DD');
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力                                                
  g_buffer := '【パラメータ】CCN[' || p_ccn || ']';  
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 主処理
  v_ret_code := fn_main( p_jobcode, p_execute_datetime, p_log_directory, p_ccn );

  IF v_ret_code = c_ret_code_ok THEN
    -- 正常終了ログを出力  
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    -- コミット
    COMMIT;
  ELSE
    -- 異常終了ログを出力  
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;

  RETURN v_ret_code;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_e0333q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグが連携対象になっている日報データを正規テーブルに反映する
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_ret               NUMBER(10) := 0;          -- 戻り値
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN
    
    /* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    
    -- 日報ヘッダ追加、更新処理
    pr_regist_dailyrepo( p_ccn );
    /* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */
    
    -- 新品材料戻し履歴再作成処理
    pr_regenerate_rebuilt_data( p_ccn );
    
    -- 作業日報ヘッダ反映終了更新処理
    pr_regist_target20( p_ccn );
    
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : 連携フラグを"1"(反映対象)から"2"(反映処理中)に更新する
  名前   : fn_regist_target12
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_rec_num             NUMBER(10);               -- 処理件数格納
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -- 作業日報ヘッダ(円筒・リビルト)の連携フラグ更新
  UPDATE zv_c_u281d SET
      link_flg       = c_edit_target                             -- 連携フラグ
    , lock_date      = TRUNC(SYSDATE)                            -- タイムスタンプ日付
    , lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')              -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                            -- データ更新元プログラム
    , update_id      = c_resource_id                             -- データ更新元リソース
  WHERE
         link_flg = c_link_target  -- 連携フラグ
    AND  ccn      = p_ccn          -- 会社コード
  ;

  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新(1→2)：' || TO_CHAR( v_rec_num) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグの更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END fn_regist_target12;


/* 2015-08-25  FW)YONEYAMA  add-start     V1.002 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報承認へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報承認テーブルへ反映
  名前   : pr_regist_daily_tightened
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_daily_tightened(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql1                VARCHAR2(1000);           -- 動的SQL使用
  v_sql2                VARCHAR2(1000);           -- 動的SQL使用
  v_sql3                VARCHAR2(1000);           -- 動的SQL使用
  v_sql4                VARCHAR2(1000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_daily_tightened';
  
  v_count:= 0;
  
  DELETE
  FROM
    c_e202d  a
  WHERE EXISTS ( SELECT *
                 FROM
                   zv_c_u281d  b     /* [作業日報ヘッダ(円筒・リビルト)] */
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = b.line
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_x107d_code_key1 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.line '                 -- ラインコード
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u281d  b '        /* [作業日報ヘッダ(円筒・リビルト)] */
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = work.line '              -- ラインコード
          || '      AND  a.prod_date       = work.prod_date '         -- 生産日
          || '      AND  a.daily_report_cd = work.daily_report_cd '   -- 日報コード
          || '      AND  a.tightened_class = work.tightened_class '   -- 承認区分
          || '    )'
          || '  WHEN MATCHED THEN'
          || '    UPDATE SET'
          || '        a.appr_cd        = work.appr_cd '                                   -- 承認者
          || '      , a.lock_date      = ''' || TRUNC(SYSDATE) || ''''                    -- タイムスタンプ日付
          || '      , a.lock_time      = ''' || TO_CHAR(SYSDATE , 'HH24MISS') || ''''     -- タイムスタンプ時刻
          || '      , a.update_dtm     = ''' || TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
          || '      , a.update_program = ''' || c_program_name  || ''''                   -- データ更新元プログラム
          || '      , a.update_id      = ''' || c_resource_id || '''';                    -- データ更新元リソース
   v_sql3 := '  WHEN NOT MATCHED THEN'
          || '    INSERT ( '
          || '        a.ccn '                     -- 会社コード
          || '      , a.budget_group '            -- 予算単位コード
          || '      , a.line '                    -- ラインコード
          || '      , a.prod_date '               -- 生産日
          || '      , a.daily_report_cd '         -- 日報コード
          || '      , a.tightened_class '         -- 承認区分
          || '      , a.appr_cd '                 -- 担当者コード
          || '      , a.lock_date '               -- タイムスタンプ日付
          || '      , a.lock_time '               -- タイムスタンプ時刻
          || '      , a.insert_dtm '              -- データ登録日時
          || '      , a.insert_program '          -- データ登録元プログラム
          || '      , a.insert_id '               -- データ登録元リソース
          || '      , a.update_dtm '              -- データ更新日時
          || '      , a.update_program '          -- データ更新元プログラム
          || '      , a.update_id '               -- データ更新元リソース
          || '    ) ';
   v_sql4 := '    VALUES ( '
          || '        work.ccn '                  -- 会社コード
          || '      , work.budget_group '         -- 予算単位コード
          || '      , work.line '                 -- ラインコード
          || '      , work.prod_date '            -- 生産日
          || '      , work.daily_report_cd '      -- 日報コード
          || '      , work.tightened_class '      -- 承認区分
          || '      , work.appr_cd '              -- 担当者コード
          || '      , '''|| TRUNC(SYSDATE) || ''''                               -- タイムスタンプ日付
          || '      , '''|| TO_CHAR(SYSDATE , 'HH24MISS') || ''''                -- タイムスタンプ時刻
          || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ登録日時
          || '      , '''|| c_program_name || ''''                               -- データ登録元プログラム
          || '      , '''|| c_resource_id || ''''                                -- データ登録元リソース
          || '      , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') || ''''   -- データ更新日時
          || '      , '''|| c_program_name || ''''                               -- データ更新元プログラム
          || '      , '''|| c_resource_id || ''''                                -- データ更新元リソース
          || '    ) ';
      
      /*--debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
      --debug*/
      
      EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4;
      
      v_count:=  v_count + SQL%ROWCOUNT ;
      
    END LOOP;

  g_buffer := '日報承認[C_E202D]へ追加・更新：' || v_count || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報承認更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0282, c_message_E0282);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql4 : ' || v_sql4 );

    RAISE;

END pr_regist_daily_tightened;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ追加、更新処理
  概要   : 日報データを日報ヘッダ[C_E201D](正規テーブル)へ反映する
  名前   : pr_regist_dailyrepo
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';


  -- 日報ヘッダ[C_E201D]へ追加または更新
  MERGE INTO c_e201d  a
    USING ( 
      SELECT
          b.ccn               -- 会社コード
        , b.budget_group      -- 予算単位コード
        , b.line          -- ラインコード
        , b.prod_date         -- 生産日
      FROM
        zv_c_u281d  b     /* [作業日報ヘッダ(円筒・リビルト)] */
      WHERE
             b.ccn      = p_ccn                -- 会社コード
        AND  b.link_flg = c_edit_target        -- 連携フラグ
    ) target
    ON ( a.ccn          = target.ccn           -- 会社コード
    AND  a.budget_group = target.budget_group  -- 予算単位コード
    AND  a.line         = target.line      -- ラインコード
    AND  a.prod_date    = target.prod_date     -- 生産日
    )
  WHEN MATCHED THEN
    UPDATE SET
        a.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , a.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , a.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , a.update_program = c_program_name                             -- データ更新元プログラム
      , a.update_id      = c_resource_id                              -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        a.ccn                                      -- 会社コード
      , a.budget_group                             -- 予算単位コード
      , a.line                                     -- ラインコード
      , a.prod_date                                -- 生産日
      , a.lock_date                                -- タイムスタンプ日付
      , a.lock_time                                -- タイムスタンプ時刻
      , a.insert_dtm                               -- データ登録日時
      , a.insert_program                           -- データ登録元プログラム
      , a.insert_id                                -- データ登録元リソース
      , a.update_dtm                               -- データ更新日時
      , a.update_program                           -- データ更新元プログラム
      , a.update_id                                -- データ更新元リソース
    )
    VALUES (
        target.ccn                                 -- 会社コード
      , target.budget_group                        -- 予算単位コード
      , target.line                                -- ラインコード
      , target.prod_date                           -- 生産日
      , TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                             -- データ登録元プログラム
      , c_resource_id                              -- データ登録元リソース
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                             -- データ更新元プログラム
      , c_resource_id                              -- データ更新元リソース
    );

  g_buffer := '日報ヘッダ[C_E201D]へ追加(更新)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報ヘッダの更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_dailyrepo;
/* 2015-08-25  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 新品材料戻し履歴再作成処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、
           [peve入出庫履歴]に新品材料の消費を戻す入出庫履歴)を再作成する。
  名前   : pr_regenerate_rebuilt_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regenerate_rebuilt_data(
    p_ccn             IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_c206d_data        c_c206d%ROWTYPE;          -- peve入出庫履歴レコード
  v_ret_code          NUMBER(3);                -- 処理結果の戻り値
  v_rec_iss_no        c_c206d.rec_iss_no%TYPE;  -- 入出庫履歴No
  v_c206d_cnt         NUMBER(10) := 0;          -- 追加件数
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regenerate_rebuilt_data';
  
  -- peve入出庫履歴削除処理
  pr_delete_c206d( p_ccn );
  
  -- 新品の材料戻しのデータの取得とpeve入出庫履歴のデータ作成
  FOR rec IN cur_peve_add_data (
     p_ccn
  )
  LOOP
    
    -- 入出庫履歴No取得
    C_X9129Q.pr_get_rec_iss_no(   p_ccn
                                , rec.mas_loc
                                , c_num_type1
                                , rec.prod_date
                                , v_ret_code
                                , v_rec_iss_no
                              );
    
    -- 入出庫履歴No取得結果の確認
    IF v_ret_code <> c_ret_code_ok THEN
       g_buffer := 'peve入出庫履歴No　取得失敗';
       C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
       RAISE bat_ret_ng;
    END IF;
    
    -- peve入出庫履歴のレコード作成と追加
    v_c206d_data.ccn               := rec.ccn;                           -- 会社コード
    v_c206d_data.mas_loc           := rec.mas_loc;                       -- マスタLOC
    v_c206d_data.rec_iss_no        := v_rec_iss_no;                      -- 入出庫履歴No
    v_c206d_data.item              := rec.item;                          -- 品番
    v_c206d_data.revision          := rec.revision;                      -- 版数
    v_c206d_data.budget_group      := rec.budget_group;                  -- 予算単位
    v_c206d_data.posting_date      := rec.prod_date;                     -- 入出庫日付
    v_c206d_data.reason            := c_reason_item_return;              -- 理由(材料消費戻し)
    v_c206d_data.in_out_code       := c_in_out_code_in;                  -- 入出庫コード
    v_c206d_data.stock_um          := rec.stock_um;                      -- 在庫単位
    v_c206d_data.stock_qty         := ROUND(   rec.in_out_qty06
                                             * rec.scalar, 4 );          -- 入出庫数（購買単位×換算値 = 在庫単位の入出庫数）
    v_c206d_data.buy_um            := rec.buy_um;                        -- 購買単位
    v_c206d_data.buy_qty           := rec.in_out_qty06;                  -- 購買単位入出庫数
          
    /* デバッグ用項目
    g_buffer := '　　　会社コード：' || v_c206d_data.ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　 　　マスタLOC：' || v_c206d_data.mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　入出庫履歴No：' || v_c206d_data.rec_iss_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　品目：' || v_c206d_data.item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　版数：' || v_c206d_data.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　予算単位コード：' || v_c206d_data.budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　入出庫日付：' || v_c206d_data.posting_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　理由：' || v_c206d_data.reason;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　入出庫コード：' || v_c206d_data.in_out_code;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　在庫単位：' || v_c206d_data.stock_um;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　入出庫数：' || v_c206d_data.stock_qty;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　購買単位：' || v_c206d_data.buy_um;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '購買単位入出庫数：' || v_c206d_data.buy_qty;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    -- */
    
    -- peve入出庫履歴レコード追加
    v_c206d_cnt := v_c206d_cnt + 1;
    pr_add_c206d( v_c206d_data );
  
  END LOOP;
  
  g_buffer := 'peve入出庫履歴[C_C206D]追加件数：' || TO_CHAR(v_c206d_cnt) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
    
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    RAISE;

END pr_regenerate_rebuilt_data;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴削除処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、
           [peve入出庫履歴]の理由が"I106"(材料消費戻し)のレコードを削除する。
  名前   : pr_delete_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_delete_c206d(
    p_ccn             IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_c206d';

  DELETE FROM
    c_c206d  c206d
  WHERE
        (   c206d.ccn
          , c206d.budget_group
          , c206d.posting_date
        ) IN 
        ( SELECT DISTINCT
              head.ccn             -- 会社コード
            , head.budget_group    -- 予算単位コード
            , head.prod_date       -- 生産日
          FROM
            zv_c_u281d  head    /* [作業日報ヘッダ(円筒・リビルト)] */
          WHERE
                head.ccn      = p_ccn 
            AND head.link_flg = c_edit_target
        )                           
    AND c206d.reason IN ( c_reason_item_return )   -- 理由：材料消費戻し
  ;

  g_buffer := 'peve入出庫履歴[C_C206D]削除件数：' || TO_CHAR(SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
    
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- peve入出庫履歴の削除エラー
    g_buffer := 'peve入出庫履歴削除エラー';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴追加処理
  概要   : [peve入出庫履歴]のレコードを追加する。
  名前   : pr_add_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c206d      : [peve入出庫履歴]のレコード
*******************************************************************************/
PROCEDURE pr_add_c206d(
    p_c206d     IN  c_c206d%ROWTYPE
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_c206d';

   -------------------
  -- SQL           --
  -------------------
  INSERT INTO c_c206d
    (   ccn                           -- 会社コード
      , mas_loc                       -- マスタLOC
      , rec_iss_no                    -- 入出庫履歴No
      , item                          -- 品目
      , revision                      -- 版数
      , budget_group                  -- 予算単位コード
      , posting_date                  -- 入出庫日付
      , reason                        -- 理由
      , in_out_code                   -- 入出庫コード
      , stock_um                      -- 在庫単位
      , stock_qty                     -- 入出庫数
      , buy_um                        -- 購買単位
      , buy_qty                       -- 購買単位入出庫数
      , lock_date                     -- タイムスタンプ日付
      , lock_time                     -- タイムスタンプ時刻
      , insert_dtm                    -- データ登録日時
      , insert_program                -- データ登録元プログラム
      , insert_id                     -- データ登録元リソース
      , update_dtm                    -- データ更新日時
      , update_program                -- データ更新元プログラム
      , update_id                     -- データ更新元リソース
    ) VALUES (
        p_c206d.ccn                                    -- 会社コード
      , p_c206d.mas_loc                                -- マスタLOC
      , p_c206d.rec_iss_no                             -- 入出庫履歴No
      , p_c206d.item                                   -- 品目
      , p_c206d.revision                               -- 版数
      , p_c206d.budget_group                           -- 予算単位コード
      , p_c206d.posting_date                           -- 入出庫日付
      , p_c206d.reason                                 -- 理由
      , p_c206d.in_out_code                            -- 入出庫コード
      , p_c206d.stock_um                               -- 在庫単位
      , p_c206d.stock_qty                              -- 入出庫数
      , p_c206d.buy_um                                 -- 購買単位
      , p_c206d.buy_qty                                -- 購買単位入出庫数
      , TRUNC( SYSDATE )                               -- タイムスタンプ日付
      , TO_CHAR( SYSDATE , 'HH24MISS' )                -- タイムスタンプ時刻
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ登録日時
      , c_program_name                                 -- データ登録元プログラム
      , c_resource_id                                  -- データ登録元リソース
      , TO_CHAR( SYSDATE , 'YYYY/MM/DD HH24:MI:SS' )   -- データ更新日時
      , c_program_name                                 -- データ更新元プログラム
      , c_resource_id                                  -- データ更新元リソース
    )
  ;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
    
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- [peve入出庫履歴]追加エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0188, c_message_E0188);
    g_buffer := '　　　会社コード：' || p_c206d.ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　 　　マスタLOC：' || p_c206d.mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　入出庫履歴No：' || p_c206d.rec_iss_no;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　品目：' || p_c206d.item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　版数：' || p_c206d.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　予算単位コード：' || p_c206d.budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　入出庫日付：' || p_c206d.posting_date;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　　　理由：' || p_c206d.reason;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　入出庫コード：' || p_c206d.in_out_code;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　在庫単位：' || p_c206d.stock_um;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　入出庫数：' || p_c206d.stock_qty;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '　　　　購買単位：' || p_c206d.buy_um;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '購買単位入出庫数：' || p_c206d.buy_qty;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_c206d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報ヘッダ反映終了更新処理
  概要   : 連携フラグを"2"(反映処理中)から"0"(反映対象外)に更新する
  名前   : pr_regist_target20
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_target20';

  -- 作業日報ヘッダ(円筒・リビルト)の連携フラグ更新
  UPDATE zv_c_u281d SET
      link_flg       = c_no_link                                  -- 連携フラグ
    , lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
    , lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
    , update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
    , update_program = c_program_name                             -- データ更新元プログラム
    , update_id      = c_resource_id                              -- データ更新元リソース
  WHERE
         ccn      = p_ccn            -- 会社コード
    AND  link_flg = c_edit_target    -- 連携フラグ
    
  ;

  g_buffer := '連携フラグ更新(2→0)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_target20;


END C_E0333Q;
/
