CREATE OR REPLACE PACKAGE GLOVIA.C_E0316Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（組立-集電板）バッチ
  概要   : 
  名前   : C_E0316Q
  履歴   :
    2015-04-14  FW)YONEYAMA  新規作成  V1.001
    2015-05-14  FW)YONEYAMA  新規作成  V1.002
         ・生産実績の送り数を作業日報出庫指示情報の送り数の合計を設定する処理に修正
    2015-08-20  FW)YONEYAMA  更新      V1.003
         ・日報承認テーブルの反映処理を追加
    2015-09-25  FW)YONEYAMA  更新      V1.004
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0316q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0316Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0316Q AS

  ----------------------------
  -- グローバル定数定義
  ---------------------------- 

  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0316Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了


  -- メッセージ一覧のID番号と内容を定義
  c_messageid_E0176         CONSTANT VARCHAR2(10)  := 'E0176';  
  c_message_E0176           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0180         CONSTANT VARCHAR2(10)  := 'E0180';  
  c_message_E0180           CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181         CONSTANT VARCHAR2(10)  := 'E0181';
  c_message_E0181           CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(150) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */

  -- 他の定数
  c_glovia_null_string      CONSTANT VARCHAR2(1)  := ' ';      -- 空値

  c_no_link                 CONSTANT VARCHAR2(1)  := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';      -- 反映処理中

  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                               -- 汎用マスタのマスタロケーションの設定値
  c_x107d_code_key1         CONSTANT VARCHAR2(30) := 'C_U280D_COL_2.2_GOOD_OUT_CLASS';    -- 不良・ロス実績(仕掛品） 良品外小区分コード
  /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
  c_x107d_code_key2         CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';      -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '30';                                -- 組立-集電板の日報コード
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 後続バッチに渡す予算単位コードの取得カーソル
  CURSOR cur_budget_group(
    x_ccn           VARCHAR2
  )
  IS
    SELECT DISTINCT
      a.budget_group
    FROM
      zv_c_u279d  a
    WHERE 
           a.ccn      = x_ccn
      AND  a.link_flg = c_edit_target
    ;

  -- テーブル取得項目の設定値(汎用マスタ)取得カーソル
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
      , characters_short3
      , characters_short4
    FROM
      c_x107d 
    WHERE
           c_x107d.ccn       = x_ccn
      AND  c_x107d.mas_loc   = x_mas_loc
      AND  c_x107d.code_key1 = x_code_key1
      AND  c_x107d.characters_short3 <> c_glovia_null_string
    ORDER BY
      code_key2
  ;

  /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
  -- 日報承認区分の取得カーソル
  CURSOR cur_c_x107d_2ndkey_2(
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
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */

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

  /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  );

  -- 生産実績追加、更新処理
  PROCEDURE pr_regist_prod(
    p_ccn         IN  VARCHAR2
  );

  -- 不良・ロス実績(仕掛品)追加、更新処理
  PROCEDURE pr_regist_bad_loss(
    p_ccn         IN  VARCHAR2
  );

  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  );

  -- 作業日報ヘッダ反映終了更新処理( 連携フラグを2 → 0にする ）
  PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(組立‐集電板）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0316q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0316q_main(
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
  g_active_proc := 'fn_e0316q_main';

  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;
  
  /* 2015-09-25  FW)YONEYAMA  update-start  V1.004 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.004 */
  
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

END fn_e0316q_main;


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
    
    /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
    
    -- 日報ヘッダ追加、更新処理
    pr_regist_dailyrepo( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    -- 不良・ロス実績追加、更新処理
    pr_regist_bad_loss( p_ccn );
    
    -- 後続バッチ処理の呼び出し処理
    pr_budget_batchs( p_jobcode
                    , p_execute_datetime
                    , p_log_directory
                    , p_ccn );
    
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

  -- 作業日報ヘッダ(組立・集電板)の連携フラグ更新
  UPDATE zv_c_u279d SET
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


/* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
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
                   zv_c_u279d  b     -- [作業日報ヘッダ(組立・集電板)]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key2 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u279d  b '        -- [作業日報ヘッダ(組立・集電板)]
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = ''' || c_glovia_null_string || ''' '    -- ラインコード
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
          || '      , work.prod_date '            -- 生産日
          || '      , work.daily_report_cd '      -- 日報コード
          || '      , work.tightened_class '      -- 承認区分
          || '      , work.appr_cd '              -- 担当者コード
          || '      , '''|| TRUNC(SYSDATE) ||''''                                -- タイムスタンプ日付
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
/* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ追加、更新処理
  概要   : 日報データを日報ヘッダの正規テーブルへ反映する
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
        , b.prod_date         -- 生産日
      FROM
        zv_c_u279d  b    /* [作業日報ヘッダ(組立・集電板)] */
      WHERE
             b.ccn      = p_ccn                -- 会社コード
        AND  b.link_flg = c_edit_target        -- 連携フラグ
    ) target
    ON ( a.ccn          = target.ccn           -- 会社コード
    AND  a.budget_group = target.budget_group  -- 予算単位コード
    AND  a.line         = c_glovia_null_string -- ラインコード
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
        a.ccn               -- 会社コード
      , a.budget_group      -- 予算単位コード
      , a.prod_date         -- 生産日
      , a.lock_date         -- タイムスタンプ日付
      , a.lock_time         -- タイムスタンプ時刻
      , a.insert_dtm        -- データ登録日時
      , a.insert_program    -- データ登録元プログラム
      , a.insert_id         -- データ登録元リソース
      , a.update_dtm        -- データ更新日時
      , a.update_program    -- データ更新元プログラム
      , a.update_id         -- データ更新元リソース
    )
    VALUES (
        target.ccn                                 -- 会社コード
      , target.budget_group                        -- 予算単位コード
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


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産実績追加、更新処理
  概要   : 日報データを生産実績[C_E205D](正規テーブル)へ反映する
  名前   : pr_regist_prod
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_prod(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d  a    /* [生産実績] */
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u279d  b    /* [作業日報ヘッダ(組立・集電板)] */
                   WHERE  b.ccn          = a.ccn                    -- 会社コード
                   AND    b.budget_group = a.budget_group           -- 予算単位コード
                   AND    a.line         = c_glovia_null_string     -- ラインコード
                   AND    b.prod_date    = a.prod_date              -- 生産日
                   AND    b.ccn          = p_ccn                    -- 会社コード(パラメタ)
                   AND    b.link_flg     = c_edit_target            -- 反映フラグ
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  -- 生産実績[C_E205D]へ追加または更新
  MERGE INTO c_e205d  c
    USING (
      SELECT
          d.ccn            -- 会社コード
        , d.budget_group   -- 予算単位コード
        , d.prod_date      -- 生産日
        , d.item           -- 品目
        , d.revision       -- 版数
        , d.act_qty01      -- 実績数量01(完成)
        /* 2015-05-14  FW)YONEYAMA  update-start  V1.002 */
        --, d.issue_qty01
        , SUM( f.qty ) AS issue_qty01    -- 送り数
        /* 2015-05-14  FW)YONEYAMA  update-end    V1.002 */
      FROM
        zv_c_u280d  d    /* [作業日報完成実績情報(組立・集電板)] */
        INNER JOIN  zv_c_u279d  e    /* [作業日報ヘッダ(組立・集電板)] */
          ON   e.ccn          = d.ccn                  -- 会社コード
          AND  e.budget_group = d.budget_group         -- 予算単位コード
          AND  e.zone_cd      = d.zone_cd              -- ゾーンコード
          AND  e.prod_date    = d.prod_date            -- 生産日
        /* 2015-05-14  FW)YONEYAMA  add-start     V1.002 */
        LEFT OUTER JOIN  zv_c_u236d  f    /* [作業日報出庫指示情報] */
           ON  f.ccn               = d.ccn             -- 会社コード
          AND  f.budget_group_from = d.budget_group    -- 出庫元予算単位コード
          AND  f.ship_date         = d.prod_date       -- 出庫日
          AND  f.item              = d.item            -- 品目
          AND  f.revision          = d.revision        -- 版数
        /* 2015-05-14  FW)YONEYAMA  add-end       V1.002 */
      WHERE
             e.ccn      = p_ccn                 -- 会社コード
        AND  e.link_flg = c_edit_target         -- 反映フラグ
      /* 2015-05-14  FW)YONEYAMA  add-start     V1.002 */
      GROUP BY
          d.ccn            -- 会社コード
        , d.budget_group   -- 予算単位コード
        , d.prod_date      -- 生産日
        , d.item           -- 品目
        , d.revision       -- 版数
        , d.act_qty01      -- 実績数量01(完成)
      /* 2015-05-14  FW)YONEYAMA  add-end       V1.002 */
    ) target
    ON ( c.ccn          = target.ccn            -- 会社コード
    AND  c.budget_group = target.budget_group   -- 予算単位コード
    AND  c.prod_date    = target.prod_date      -- 生産日
    AND  c.item         = target.item           -- 品目
    AND  c.revision     = target.revision       -- 版数
    )
  WHEN MATCHED THEN
    UPDATE SET
        c.good_qty       = target.act_qty01                           -- 良品生産数(完成)
      , c.delivery_qty   = target.issue_qty01                         -- 送り数
      , c.lock_date      = TRUNC(SYSDATE)                             -- タイムスタンプ日付
      , c.lock_time      = TO_CHAR(SYSDATE, 'HH24MISS')               -- タイムスタンプ時刻
      , c.update_dtm     = TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c.update_program = c_program_name                             -- データ更新元プログラム
      , c.update_id      = c_resource_id                              -- データ更新元リソース
  WHEN NOT MATCHED THEN
    INSERT (
        c.ccn              -- 会社コード
      , c.budget_group     -- 予算単位コード
      , c.prod_date        -- 生産日
      , c.item             -- 品目
      , c.revision         -- 版数
      , c.good_qty         -- 良品生産数
      , c.delivery_qty     -- 引渡し数
      , c.lock_date        -- タイムスタンプ日付
      , c.lock_time        -- タイムスタンプ時刻
      , c.insert_dtm       -- データ登録日時
      , c.insert_program   -- データ登録元プログラム
      , c.insert_id        -- データ登録元リソース
      , c.update_dtm       -- データ更新日時
      , c.update_program   -- データ更新元プログラム
      , c.update_id        -- データ更新元リソース
      )
    VALUES (
        target.ccn                                -- 会社コード
      , target.budget_group                       -- 予算単位コード
      , target.prod_date                          -- 生産日
      , target.item                               -- 品目
      , target.revision                           -- 版数
      , target.act_qty01                          -- 良品生産数(完成)
      , target.issue_qty01                        -- 引渡し数
      , TRUNC(SYSDATE)                            -- タイムスタンプ日付
      , TO_CHAR(SYSDATE, 'HH24MISS')              -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ登録日時
      , c_program_name                            -- データ登録元プログラム
      , c_resource_id                             -- データ登録元リソース
      , TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
      , c_program_name                            -- データ更新元プログラム
      , c_resource_id                             -- データ更新元リソース
    );

  g_buffer := '生産実績[C_E205D]へ追加(更新)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績の登録(更新)エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_prod;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績(仕掛品）追加、更新処理
  概要   : 日報データを[不良ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
  v_sql1                VARCHAR2(2000);           -- 動的SQL用の変数1
  v_sql2                VARCHAR2(2000);           -- 動的SQL用の変数2
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT  *
                     FROM  zv_c_u279d    /* [作業日報ヘッダ(組立・集電板)] */
                    WHERE  zv_c_u279d.ccn          = c_e206d.ccn              -- 会社コード
                      AND  zv_c_u279d.budget_group = c_e206d.budget_group     -- 予算単位コード
                      AND  c_e206d.line            = c_glovia_null_string     -- ラインコード
                      AND  zv_c_u279d.prod_date    = c_e206d.prod_date        -- 生産日
                      AND  zv_c_u279d.ccn          = p_ccn                    -- パラメタの会社コード
                      AND  zv_c_u279d.link_flg     = c_edit_target            -- 連携フラグ
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key1
  )
  LOOP

    v_sql1 := '  MERGE INTO c_e206d  c '    /* [不良・ロス実績] */
           || '    USING  '
           || '      ( SELECT '
           || '            b.ccn '                                                    -- 会社コード
           || '          , b.budget_group '                                           -- 予算単位コード
           || '          , b.prod_date '                                              -- 生産日
           || '          , b.item '                                                   -- 品目
           || '          , b.revision '                                               -- 版数
           || '          , ''' || rec.characters_short3 || ''' AS small_value '         -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''' AS large_value '         -- 良品外大区分
           || '          , SUM( b.' || rec.characters_short2 || ') AS out_value '     -- 不良ロス数
           || '        FROM '
           || '          zv_c_u279d  a '    /* [作業日報ヘッダ(組立・集電板)] */
           || '          INNER JOIN ' || rec.characters_short1 || ' b '
           || '            ON ( a.ccn          = b.ccn '           -- 会社コード
           || '            AND  a.budget_group = b.budget_group '  -- 予算単位コード
           || '            AND  a.zone_cd      = b.zone_cd '       -- ゾーンコード
           || '            AND  a.prod_date    = b.prod_date '     -- 生産日
           || '          ) '
           || '        WHERE  a.ccn      = ''' || p_ccn || ''''            -- 会社コード
           || '        AND    a.link_flg = ''' || c_edit_target || ''''    -- 連携フラグ
           || '        GROUP BY '
           || '            b.ccn '                                 -- 会社コード
           || '          , b.budget_group '                        -- 予算単位コード
           || '          , b.prod_date '                           -- 生産日
           || '          , b.item '                                -- 品目
           || '          , b.revision '                            -- 版数
           || '          , ''' || rec.characters_short3 || ''''     -- 良品外小区分
           || '          , ''' || rec.characters_short4 || ''''     -- 良品外大区分
           || '      ) target '
           || '      ON ( c.ccn                  = target.ccn '
           || '      AND  c.budget_group         = target.budget_group '
           || '      AND  c.prod_date            = target.prod_date '
           || '      AND  c.item                 = target.item '
           || '      AND  c.revision             = target.revision '
           || '      AND  c.good_out_small_class = target.small_value ' 
           || '      ) ';
    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
           || '        c.good_out_large_class = target.large_value '                                      -- 良品外大区分
           || '      , c.loss_defect_qty      = c.loss_defect_qty + target.out_value '                    -- 不良ロス数
           || '      , c.lock_date            = ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '      , c.lock_time            = ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '      , c.update_dtm           = ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '      , c.update_program       = ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '      , c.update_id            = ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      (   c.ccn '                          -- 会社コード
           || '        , c.budget_group '                 -- 予算単位コード
           || '        , c.prod_date '                    -- 生産日
           || '        , c.item '                         -- 品目
           || '        , c.revision '                     -- 版数
           || '        , c.good_out_small_class '         -- 良品外小区分
           || '        , c.good_out_large_class '         -- 良品外大区分
           || '        , c.loss_defect_qty '              -- 不良ロス数
           || '        , c.lock_date '                    -- タイムスタンプ日付
           || '        , c.lock_time '                    -- タイムスタンプ時刻
           || '        , c.insert_dtm '                   -- データ登録日時
           || '        , c.insert_program '               -- データ登録元プログラム
           || '        , c.insert_id '                    -- データ登録元リソース
           || '        , c.update_dtm '                   -- データ更新日時
           || '        , c.update_program '               -- データ更新元プログラム
           || '        , c.update_id '                    -- データ更新元リソース
           || '      ) VALUES '
           || '      (   target.ccn '                                            -- 会社コード
           || '        , target.budget_group '                                   -- 予算単位コード
           || '        , target.prod_date '                                      -- 生産日
           || '        , target.item '                                           -- 品目
           || '        , target.revision '                                       -- 版数
           || '        , target.small_value '                                    -- 良品外小区分
           || '        , target.large_value '                                    -- 良品外大区分
           || '        , target.out_value '                                      -- 不良ロス数
           || '        , ''' || TRUNC(SYSDATE) || ''''                             -- タイムスタンプ日付
           || '        , ''' || TO_CHAR(SYSDATE, 'HH24MISS') || ''''               -- タイムスタンプ時刻
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ登録日時
           || '        , ''' || c_program_name || ''''                             -- データ登録元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ登録元リソース
           || '        , ''' || TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS') || ''''  -- データ更新日時
           || '        , ''' || c_program_name || ''''                             -- データ更新元プログラム
           || '        , ''' || c_resource_id || ''''                              -- データ更新元リソース
           || '      )  ';

    /* SQLデバッグ用
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
    */

    EXECUTE IMMEDIATE v_sql1 || v_sql2;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良ロス実績[C_E206D]追加(更新)：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得し、後続バッチを実行する
  名前   : pr_budget_batchs
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
PROCEDURE pr_budget_batchs(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_sel_count         NUMBER(10) := 0;          -- 処理件数
  v_ret               NUMBER(3);                -- 処理結果コード
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budget_batchs';

  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group ( p_ccn )
  LOOP
    -- 処理件数
    v_sel_count := v_sel_count + 1;
    
    -- 材料消費を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0332Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 出庫指示を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0331Q.fn_main( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（材料）を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0506Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
    -- 収支表テーブル作成（仕掛品）を実行
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）の実行【予算単位】:' || rec.budget_group );
    v_ret:= C_E0507Q.fn_main(p_ccn, p_execute_datetime, rec.budget_group); 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;
    
  END LOOP;

    g_buffer := '予算単位コード処理件数：' || TO_CHAR( v_sel_count) || '件';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 実行中プロシジャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- バッチ呼び出しエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_budget_batchs;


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

  -- 作業日報ヘッダ(組立・集電板)の連携フラグ更新
  UPDATE zv_c_u279d SET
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


END C_E0316Q;
/
