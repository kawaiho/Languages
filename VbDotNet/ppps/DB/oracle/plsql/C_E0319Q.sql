CREATE OR REPLACE PACKAGE GLOVIA.C_E0319Q AS 
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（組立‐A‐1.X）バッチ
  概要   : 
  名前   : C_E0319Q
  履歴   :
    2014-03-04  FW)SAKUMA    新規作成  V1.001
    2015-08-21  FW)YONEYAMA  更新      V1.002
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.003
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0319q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0319Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0319Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0319Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';
  --
  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用
  --
  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

  -- メッセージ一覧のID番号と内容を定義
  c_messageid_E0176         CONSTANT VARCHAR2(10)  := 'E0176';
  c_message_E0176           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0178         CONSTANT VARCHAR2(10)  := 'E0178';
  c_message_E0178           CONSTANT VARCHAR2(100) := '設備稼働実績[C_E203D]の登録でエラーが発生しました。';
  c_messageid_E0179         CONSTANT VARCHAR2(10)  := 'E0179';
  c_message_E0179           CONSTANT VARCHAR2(100) := '勤務時間実績[C_E204D]の登録でエラーが発生しました。';
  c_messageid_E0180         CONSTANT VARCHAR2(10)  := 'E0180';
  c_message_E0180           CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181         CONSTANT VARCHAR2(10)  := 'E0181';
  c_message_E0181           CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  --c_messageid_E0182         CONSTANT VARCHAR2(10)  := 'E0182';  
  --c_message_E0182           CONSTANT VARCHAR2(100) := '生産計画[C_E207D]の登録でエラーが発生しました。';
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */

  -- 定数

  c_glovia_null_string      CONSTANT VARCHAR2(1)  := ' ';      -- 空値

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
  c_x107d_code_key1         CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '10';                            -- 組立A1.Xの日報コード
  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                           -- 汎用マスタ用  ロケーション設定
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */

  c_no_link                 CONSTANT VARCHAR2(1)  := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';      -- 反映処理中
  c_round_digit             CONSTANT NUMBER(1)    := 4;        -- 小数点四捨五入桁数

  -- 良品外小区分 --
  c_good_out_small_class_k_f1    CONSTANT VARCHAR2(4) := '9000';    -- 工程_不良
  c_good_out_small_class_k_f2    CONSTANT VARCHAR2(4) := '9100';    -- 工程_不良

  -- 良品外大区分 --
  c_good_out_large_class_z_f     CONSTANT VARCHAR2(2) := '03';      -- 材料_不良
  c_good_out_large_class_s_f     CONSTANT VARCHAR2(2) := '06';      -- 仕掛_不良

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域
  g_peve_date       DATE;                         -- peve業務日付

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  --カーソル データを取得する。
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
    )
  IS
  SELECT repo.budget_group
    FROM zv_c_u232d repo
    WHERE repo.ccn        = x_ccn
    AND  repo.link_flg    = c_edit_target
    GROUP BY budget_group;

  CURSOR cur_c_x107d_2ndkey(                      -- 対象となるcodekey2のカーソル
      x_ccn         VARCHAR2,
      x_mas_loc     VARCHAR2,
      x_code_key1   VARCHAR2
    )
  IS
  SELECT 
     code_key2,
     characters_short1,
     characters_short2,
     characters_short3,
     characters_short4
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short3 <> c_glovia_null_string
    ORDER  BY code_key2
  ;

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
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
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */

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
  
  -- 作業日報ヘッダ反映開始更新処理
  FUNCTION fn_regist_target12(
      p_ccn         IN  VARCHAR2
    ) RETURN NUMBER;
  
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
  
  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_regist_dailyrepo(
      p_ccn         IN  VARCHAR2
    );
  
  -- 設備稼働実績追加、更新処理
  PROCEDURE pr_regist_equipwork(
      p_ccn         IN  VARCHAR2
    );
  
  -- 勤務時間実績追加、更新処理
  PROCEDURE pr_regist_officework(
      p_ccn         IN  VARCHAR2
    );
  
  -- 生産実績情報追加、更新処理
  PROCEDURE pr_regist_prod(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績(仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );
    
  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
      p_ccn         IN  VARCHAR2
    );
  --    
  -- 不良・ロス実績（工程材料品番紐付けあり・なし）追加、更新処理
  PROCEDURE pr_regist_bad_loss_truefalse(
      p_ccn         IN  VARCHAR2
    );
  
  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn         IN  VARCHAR2
    );
  
  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
      p_ccn         IN  VARCHAR2
    );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(組立‐A‐1.X）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0319q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
******************************************************************************/
FUNCTION fn_E0319q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS
  --
  v_log_file_name     VARCHAR2(512);            -- ログファイル名  
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN
  
  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_E0319q_main';
  --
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
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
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
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    -- ロールバック
    ROLLBACK;
  END IF;
  --
  RETURN v_ret_code;
  --
EXCEPTION             

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_E0319q_main;
  --
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグ：連携対象→反映処理中→（処理）→連携対象外              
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
  v_peve_month        VARCHAR2(6);              -- peve業務年月
  v_year_month        VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_ret               NUMBER(10) := 0;          -- 戻り値 
BEGIN
  
  -- 実行中プロシジャ名を退避、設定      --Exception 起きたときに表示されるように
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';
  
  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN
    
    /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
    
    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );
    
    -- 設備稼働実績追加、更新処理  
    pr_regist_equipwork( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    -- 不良・ロス実績(仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );
    
    -- 不良・ロス実績（材料）追加、更新処理
    pr_regist_bad_loss_material( p_ccn );
    
    -- 不良・ロス実績（工程材料品番紐付けあり・なし）追加、更新処理
    pr_regist_bad_loss_truefalse( p_ccn );
    
    -- 後続バッチ処理の呼び出し処理  
    pr_budget_batchs( p_jobcode 
                    , p_execute_datetime
                    , p_log_directory
                    , p_ccn );
    
    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );
    
  END IF;

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN c_ret_code_ok;

  EXCEPTION

    WHEN OTHERS THEN
      RAISE;

END fn_main;
--

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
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
  
  -- ループ前処理  =1　→　=2 （c_link_target →  c_edit_target ）
  UPDATE zv_c_u232d SET
    link_flg       = c_edit_target,
    lock_date      = TRUNC(SYSDATE),
    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    update_program = c_program_name,
    update_id      = c_resource_id
  WHERE  link_flg  = c_link_target
    AND       ccn  = p_ccn
  ;
  
  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新=1　→　=2：' || TO_CHAR( v_rec_num) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN v_rec_num;
  
  EXCEPTION

    WHEN OTHERS THEN

      -- 連携フラグ更新エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

      RAISE;

END fn_regist_target12;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   : ループ後処理  =2　→　=0 （c_edit_target →  c_No_link ）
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

  UPDATE zv_c_u232d SET
    link_flg       = c_no_link,
    lock_date      = TRUNC(SYSDATE),
    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
    update_program = c_program_name,
    update_id      = c_resource_id
  WHERE  link_flg  = c_edit_target
    AND  ccn       = p_ccn
  ;
  
  g_buffer := '連携フラグ更新=2　→　=0：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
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


/* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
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
                   zv_c_u232d  b     -- [作業日報ヘッダ(組立・A・1.X)]
                 WHERE  a.ccn          = b.ccn
                   AND  a.budget_group = b.budget_group
                   AND  a.line         = b.rtg_line
                   AND  a.prod_date    = b.prod_date
                   AND  b.ccn          = p_ccn
                   AND  b.link_flg     = c_edit_target
               )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key1 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.rtg_line '             -- ラインコード
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , ''' || c_daily_code || '''           AS daily_report_cd '      -- 日報コード(固定値)
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u232d  b '        -- [作業日報ヘッダ(組立・A・1.X)]
          || '     WHERE '
          || '             b.ccn      = ''' || p_ccn || ''''
          || '        AND  b.link_flg = ''' || c_edit_target || ''''
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '  ) work ';
   v_sql2 := '    ON ( '
          || '           a.ccn             = work.ccn '               -- 会社コード
          || '      AND  a.budget_group    = work.budget_group '      -- 予算単位コード
          || '      AND  a.line            = work.rtg_line '          -- ラインコード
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
          || '      , work.rtg_line '             -- ラインコード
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
/* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報ヘッダ（正規）へ反映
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
  MERGE INTO c_e201d e201
    USING (
      SELECT
        repo.ccn,
        repo.budget_group,
        repo.rtg_line,
        repo.prod_date,
        repo.mach_capa
      FROM zv_c_u232d repo
      WHERE repo.ccn        = p_ccn
      AND  repo.link_flg    = c_edit_target
      ) u232
     ON(e201.ccn          = u232.ccn
    AND e201.budget_group = u232.budget_group
    AND e201.line         = u232.rtg_line
    AND e201.prod_date    = u232.prod_date
     )
  WHEN MATCHED THEN
    UPDATE SET
      e201.mach_capa = u232.mach_capa,  --設備能力（MCT)
      lock_date      = TRUNC(SYSDATE),
      lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
      update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      update_program = c_program_name,
      update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
      ccn,
      budget_group,
      line,
      prod_date,
      mach_capa,
      lock_date,
      lock_time,
      insert_dtm,
      insert_program,
      insert_id,
      update_dtm,
      update_program,
      update_id
      )
    VALUES (
      u232.ccn,
      u232.budget_group,
      u232.rtg_line,    
      u232.prod_date,
      u232.mach_capa,
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );
  
  g_buffer := '日報ヘッダ[C_E201D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

  EXCEPTION
  
    WHEN OTHERS THEN

      -- 日報ヘッダ更新エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

      RAISE;

END pr_regist_dailyrepo;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 設備稼働実績へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、設備稼働実績へ反映
  名前   : pr_regist_equipwork
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_equipwork(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);             -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
    repo.ccn,
    repo.budget_group,
    repo.rtg_line,
    repo.prod_date
  FROM zv_c_u232d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  ;

BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_equipwork');
  debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';
  --

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u232d
                   WHERE  zv_c_u232d.ccn          = c_e203d.ccn
                   AND    zv_c_u232d.budget_group = c_e203d.budget_group
                   AND    zv_c_u232d.rtg_line     = c_e203d.line
                   AND    zv_c_u232d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u232d.ccn          = p_ccn
                   AND    zv_c_u232d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
  -- 
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U232D_A-1.X_TIME_CLASS'; --C_U232D_' || rec.ope_seq || '_TIME_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    debug*/
    --  
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
    --
    -- 設備稼働実績[C_E203D]へ追加または更新
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'equipwork INNER LOOP');
    debug*/
    --
      v_count:=  v_count+1 ;
    --  
      v_sql := 'MERGE INTO c_e203d e203'
             ||'  USING (SELECT repo.ccn,'
             ||'    repo.budget_group,'
             ||'    repo.prod_date,'
             ||'    repo.rtg_line,'
             ||     rec2.characters_short2 || ' as time_value' 
             ||'  FROM '||  rec2.characters_short1 ||' repo'
             ||'  WHERE repo.ccn          = '''|| p_ccn ||''''
             ||'  AND  repo.budget_group  = '''|| rec.budget_group ||''''
             ||'  AND  repo.prod_date     = '''|| rec.prod_date ||''''
             ||'  AND  repo.rtg_line      = '''|| rec.rtg_line ||''''
             ||'  AND  repo.link_flg      = '''|| c_edit_target ||''''
             ||'  ) u232'
             ||'  ON(e203.ccn               = u232.ccn'
             ||'  AND e203.budget_group     = u232.budget_group'
             ||'  AND e203.line             = u232.rtg_line'
             ||'  AND e203.prod_date        = u232.prod_date'
             ||'  AND e203.time_small_class = '''|| rec2.characters_short3 ||'''' 
             ||'  )'
             ||'  WHEN MATCHED THEN'
             ||'    UPDATE SET'
             ||'      e203.time      = e203.time + u232.time_value, '                   --時間（分)
             ||'      lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'      lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'      update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      update_program = '''|| c_program_name  ||''','
             ||'      update_id      = '''|| c_resource_id ||'''';
     v_sql2 :='   WHEN NOT MATCHED THEN'
             ||'    INSERT ('
             ||'      ccn,'
             ||'      budget_group,'
             ||'      line,'
             ||'      prod_date,'
             ||'      time_small_class,'
             ||'      time,'
             ||'      lock_date,'
             ||'      lock_time,'
             ||'      insert_dtm,'
             ||'      insert_program,'
             ||'      insert_id,'
             ||'      update_dtm,'
             ||'      update_program,'
             ||'      update_id'
             ||'     )'
             ||'    VALUES ('
             ||'      u232.ccn,'
             ||'      u232.budget_group,'
             ||'      u232.rtg_line, '    
             ||'      u232.prod_date,'
             ||'      '''|| rec2.characters_short3 ||''','
             ||'      u232.time_value,'
             ||'      '''|| TRUNC(SYSDATE) ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      '''|| c_program_name ||''','
             ||'      '''|| c_resource_id ||''','
             ||'      '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'      '''|| c_program_name ||''','
             ||'      '''|| c_resource_id ||''''
             ||'    )';
             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      debug*/
      execute immediate v_sql || v_sql2;
    --
    END LOOP;
    --
  END LOOP;
  --

  g_buffer := '設備稼働実績[C_E203D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
--
  RETURN;
--
EXCEPTION

  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_equipwork;
--
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 勤務時間実績[C_E204D]へ追加または更新
  概要   : 処理対象取得（勤務時間実績）で取得したデータを、勤務時間実績[C_E204D]へ反映   
  名前   : pr_regist_officework
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_officework(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_officework';

  -- 勤務時間実績[C_E204D]へ追加または更新
  MERGE INTO c_e204d e204
    USING (SELECT repo.ccn,
      repo.budget_group,
      repo.rtg_line,   
      repo.prod_date,
      repo.office_min01,
      repo.office_min02,
      repo.office_min03
    FROM zv_c_u232d repo
    WHERE repo.ccn        = p_ccn
    AND  repo.link_flg    = c_edit_target
    ) u232
     ON(e204.ccn          = u232.ccn
    AND e204.budget_group = u232.budget_group
    AND e204.line         = u232.rtg_line
    AND e204.prod_date    = u232.prod_date
    )
  WHEN MATCHED THEN
    UPDATE SET
      e204.time      = u232.office_min01 + u232.office_min02 + u232.office_min03,  --勤務時間合計
      lock_date      = TRUNC(SYSDATE),
      lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
      update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      update_program = c_program_name,
      update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
      ccn,
      budget_group,
      line,
      prod_date,
      time,
      lock_date,
      lock_time,
      insert_dtm,
      insert_program,
      insert_id,
      update_dtm,
      update_program,
      update_id
    )
    VALUES (
      u232.ccn,
      u232.budget_group,
      u232.rtg_line,     
      u232.prod_date,
      u232.office_min01 + u232.office_min02 + u232.office_min03,                   --勤務時間合計
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );

  g_buffer := '勤務時間実績[C_E204D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

  EXCEPTION

    WHEN OTHERS THEN

      -- 勤務時間実績更新エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0179, c_message_E0179);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

      RAISE;

END pr_regist_officework;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産実績[C_E205D]へ追加または更新
  概要   : 処理対象取得（生産実績）で取得したデータを、生産実績[C_E205D]へ反映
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
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント


  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
    res.ccn,
    res.budget_group,
    res.prod_date,
    res.rtg_line,
    res.item,
    res.revision,
    /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
    repo.mach_capa       -- 設備能力
    /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
  FROM zv_c_u232d repo
  INNER JOIN zv_c_u233d res
  ON  repo.ccn          = res.ccn
  AND repo.budget_group = res.budget_group
  AND repo.zone_cd      = res.zone_cd
  AND repo.rtg_line     = res.rtg_line
  AND repo.hpl          = res.hpl
  AND repo.prod_date    = res.prod_date
  WHERE repo.ccn        = p_ccn
   AND  repo.link_flg    = c_edit_target
  ;

BEGIN

  v_count:=0;
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u232d
                   WHERE  zv_c_u232d.ccn          = c_e205d.ccn
                   AND    zv_c_u232d.budget_group = c_e205d.budget_group
                   AND    zv_c_u232d.rtg_line     = c_e205d.line
                   AND    zv_c_u232d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u232d.ccn          = p_ccn
                   AND    zv_c_u232d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_prod INNER LOOP');
    debug*/

    -- 動的SQL作成
  
      v_sql := 'MERGE INTO c_e205d e205    '
             ||'  USING (SELECT res.ccn,   '
             ||'  res.budget_group,        '
             ||'  res.prod_date,           '
             ||'  res.rtg_line,            '
             ||'  res.item,                '
             ||'  res.revision,            '
             ||'  res.type_memo,           '
             ||'  res.act_qty01,           '
             --||'  ostsum.out_value '
             ||'  NVL( ostsum.out_value, 0) AS out_value , '
             /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
             ||'  res.trans_qty01  AS trans_qty01, '          -- 振替数量01
             ||'  res.trans_qty02  AS trans_qty02, '          -- 振替数量02
             ||'  res.trans_qty03  AS trans_qty03, '          -- 振替数量03
             ||'  res.trans_qty04  AS trans_qty04, '          -- 振替数量04
             ||'  res.trans_qty05  AS trans_qty05, '          -- 振替数量05
             ||'  ' || rec.mach_capa || ' AS mach_capa '      -- タクト
             /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
             ||'FROM zv_c_u233d res                           '
             --||'  INNER JOIN ( ' --c_u236d
             ||'  LEFT OUTER JOIN (                        ' --c_u236d
             ||'    SELECT                        '
             ||'      ost.ccn,                    '
             ||'      ost.ship_date,              '
             ||'      ost.budget_group_from,      '
             ||'      ost.rtg_line_from,          '
             ||'      ost.item,                   '
             ||'      ost.revision,               '
             ||'      SUM(ost.qty) as out_value   '
             ||'    FROM zv_c_u236d ost                       ' --ost; out store 「出庫」
             ;
    v_sql2 :=  '    WHERE  ost.ccn = '''|| p_ccn ||''''
             ||'      AND  ost.budget_group_from = '''|| rec.budget_group ||''''
             ||'      AND  ost.ship_date = '''|| rec.prod_date ||''''
             ||'      AND  ost.rtg_line_from = '''|| rec.rtg_line ||'''' 
             ||'      AND  ost.item = '''|| rec.item ||''''
             ||'      AND  ost.revision = '''|| rec.revision ||''''
             ||'    GROUP BY ost.ccn,'
             ||'      ost.ship_date,'
             ||'      ost.budget_group_from,'
             ||'      ost.rtg_line_from,'
             ||'      ost.item,'
             ||'      ost.revision'
             ||'  ) ostsum' 
             ||'  ON res.ccn            = ostsum.ccn'
             ||'  AND res.budget_group  = ostsum.budget_group_from'
             ||'  AND res.rtg_line      = ostsum.rtg_line_from'
             ||'  AND res.prod_date     = ostsum.ship_date'
             ;             
    v_sql3 :=  '  WHERE res.ccn         = '''|| p_ccn ||''''
             ||'  AND  res.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  res.prod_date    = '''|| rec.prod_date ||''''
             ||'  AND  res.rtg_line     = '''|| rec.rtg_line ||''''
             ||'  AND  res.item         = '''|| rec.item ||''''
             ||'  AND  res.revision     = '''|| rec.revision ||''''
             ||') resostsum'
             ||' ON(e205.ccn            = resostsum.ccn'
             ||'  AND e205.budget_group = resostsum.budget_group'
             ||'  AND e205.line         = resostsum.rtg_line'
             ||'  AND e205.prod_date    = resostsum.prod_date'
             ||'  AND e205.item         = resostsum.item'
             ||'  AND e205.revision     = resostsum.revision'
             ||'   )'
             ;             
    v_sql4 :=  ' WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'    e205.type_memo = resostsum.type_memo, '
             ||'    e205.good_qty     = e205.good_qty     + resostsum.act_qty01, '                  
             ||'    e205.delivery_qty = e205.delivery_qty + resostsum.out_value, '              
             /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
             ||'    e205.trans_qty =   resostsum.trans_qty01  '
             ||'                     + resostsum.trans_qty02  '
             ||'                     + resostsum.trans_qty03  '
             ||'                     + resostsum.trans_qty04  '
             ||'                     + resostsum.trans_qty05, '            -- 振替数
             ||'    e205.tact      = resostsum.mach_capa, '                -- タクト
             /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||''''   
             ||' WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    type_memo,'
             ||'    good_qty,'
             ||'    delivery_qty,'
             /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
             ||'    trans_qty, '                                         -- 振替数
             ||'    tact, '                                              -- タクト
             /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id'
             ||'   )'
             ||'  VALUES ('
             ||'    resostsum.ccn,'
             ||'    resostsum.budget_group,'
             ||'    resostsum.rtg_line, '    
             ||'    resostsum.prod_date,'
             ||'    resostsum.item,'
             ||'    resostsum.revision,'
             ||'    resostsum.type_memo,'         
             ||'    resostsum.act_qty01,'
             ||'    resostsum.out_value,'
             /* 2015-08-21  FW)YONEYAMA  add-start     V1.002 */
             ||'      resostsum.trans_qty01  '
             ||'    + resostsum.trans_qty02  '
             ||'    + resostsum.trans_qty03  '
             ||'    + resostsum.trans_qty04  '
             ||'    + resostsum.trans_qty05, '                           -- 振替数
             ||'    resostsum.mach_capa, '                               -- タクト
             /* 2015-08-21  FW)YONEYAMA  add-end       V1.002 */
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  )'
             ;
    
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    debug*/
    
    -- 動的SQL実行
    execute immediate v_sql || v_sql2 || v_sql3 || v_sql4;
    
    v_count:=  v_count + SQL%ROWCOUNT ;
    
    /*debug 
    g_buffer := 'in_loop生産実績[C_E205D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    debug*/
    
  END LOOP;
  
  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
  
  RETURN;

  EXCEPTION

    WHEN OTHERS THEN

      -- 生産実績更新エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

      RAISE;

END pr_regist_prod;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータと作業日報完成実績情報とリンクし、不良ロス実績へ反映
  名前   : pr_regist_bad_loss_proc_item
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_proc_item(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント

  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
   repo.ccn,
   repo.budget_group,
   repo.rtg_line,
   repo.prod_date
  FROM zv_c_u232d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  ;

--
BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_proc_item');
  debug*/
  v_count:=0;
  
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';
  
  -------------------
  -- SQL           --       -- ここで仕掛、材料、工程材料品番紐付け分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u232d
                   WHERE  zv_c_u232d.ccn          = c_e206d.ccn
                   AND    zv_c_u232d.budget_group = c_e206d.budget_group
                   AND    zv_c_u232d.rtg_line     = c_e206d.line
                   AND    zv_c_u232d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u232d.ccn          = p_ccn
                   AND    zv_c_u232d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
    
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U233D_A-1.X_GOOD_OUT_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    debug*/
    
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
      
      -- 不良ロス実績[C_E206D]へ追加または更新
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
      debug*/
      
      v_sql := 'MERGE INTO c_e206d e206'
             ||'  USING (SELECT t1.ccn, '
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.rtg_line,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    SUM(t1.out_value) as out_value_sum,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  FROM (';
      v_sql1 := '  SELECT res.ccn,'
             ||'    res.budget_group,'
             ||'    res.prod_date,'
             ||'    res.rtg_line,'
             ||'    res.item,'
             ||'    res.revision,'
             ||'    ' || rec2.characters_short2 || ' as out_value,'
             ||'   '''|| rec2.characters_short3 || ''' as small_value,'
             ||'   '''|| rec2.characters_short4 || ''' as large_value'
             ||'  FROM zv_c_u232d repo'
             ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
             ||'   ON repo.ccn           = res.ccn'
             ||'  AND repo.budget_group  = res.budget_group'
             ||'  AND repo.zone_cd       = res.zone_cd'
             ||'  AND repo.rtg_line      = res.rtg_line'
             ||'  AND repo.hpl           = res.hpl'
             ||'  AND repo.prod_date     = res.prod_date'
             ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
             ||'  AND  repo.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  repo.prod_date    = '''|| rec.prod_date ||''''
             ||'  AND  repo.rtg_line     = '''|| rec.rtg_line ||''''
             ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
     v_sql2 := ' )t1 GROUP BY t1.ccn,'
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.rtg_line,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  ) u232233 '
             ||'   ON(e206.ccn                  = u232233.ccn'
             ||'  AND e206.budget_group         = u232233.budget_group'
             ||'  AND e206.line                 = u232233.rtg_line'
             ||'  AND e206.prod_date            = u232233.prod_date'
             ||'  AND e206.item                 = u232233.item'
             ||'  AND e206.revision             = u232233.revision'
             ||'  AND e206.good_out_small_class = u232233.small_value' 
             ||'   )'
             ||'      WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'     e206.good_out_large_class  = u232233.large_value,'
             ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u232233.out_value_sum, '                   --不良数
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||''''  
             ||'  WHERE u232233.out_value_sum IS NOT NULL ';
     v_sql3 := 'WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    good_out_small_class,'
             ||'    good_out_large_class,'
             ||'    loss_defect_qty,'
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id'
             ||'   )'
             ||'  VALUES ('
             ||'    u232233.ccn,'
             ||'    u232233.budget_group,'
             ||'    u232233.rtg_line, '    
             ||'    u232233.prod_date,'
             ||'    u232233.item,'
             ||'    u232233.revision,'
             ||'    u232233.small_value,'
             ||'    u232233.large_value,'
             ||'    u232233.out_value_sum,'
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  ) WHERE u232233.out_value_sum IS NOT NULL';
             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      debug*/
     
      
      -- 動的SQL実行
      execute immediate v_sql  || v_sql1 || v_sql2 || v_sql3;
      /*debug 
      g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      debug*/
      v_count:=  v_count + SQL%ROWCOUNT ;
      
    END LOOP;
    
  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

  EXCEPTION

    WHEN OTHERS THEN

      -- 不良ロス実績更新エラー
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
      g_buffer := '会社コード：' || p_ccn;
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

      RAISE;

END pr_regist_bad_loss_proc_item;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 処理対象取得（不良・ロス実績_材料）とリンクし、不良ロス実績へ反映
  名前   : pr_regist_bad_loss_material
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_material(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_mas_loc             CHAR(3);                  -- マスタロケーション
  v_code_key1           VARCHAR2(30);              -- コードキー１
  v_count               NUMBER(10);               -- 件数カウント
  
  CURSOR cur_repo_target(                         -- 対象となる日報のカーソル
      x_ccn         VARCHAR2
    )
  IS
  SELECT
   repo.ccn,
   repo.budget_group,
   repo.prod_date,
   repo.rtg_line
  FROM zv_c_u232d repo
  WHERE repo.ccn        = p_ccn
  AND   repo.link_flg   = c_edit_target
  ;
  
BEGIN
  
  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_regist_bad_loss_material');
  debug*/
  v_count:=0;
  
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';
 
  FOR rec IN cur_repo_target ( p_ccn )
  LOOP
    
    v_mas_loc := 'ALL'; 
    v_code_key1  := 'C_U244D_A-1.X_GOOD_OUT_CLASS';
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg,
      'v_code_key1 : ' || v_code_key1 ||':' || p_ccn ||':' || v_mas_loc );
    debug*/
    
    FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
    LOOP
      
      -- 不良ロス実績[C_E206D]へ追加または更新
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
      debug*/
      
      v_sql := 'MERGE INTO c_e206d e206'
             ||'  USING (SELECT t1.ccn, '
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.rtg_line,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    SUM(t1.out_value) as out_value_sum,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  FROM (';
      v_sql1 := '  SELECT res.ccn,'
             ||'    res.budget_group,'
             ||'    res.prod_date,'
             ||'    res.rtg_line,'
             ||'    res.item,'
             ||'    res.revision,'
             ||'    ' || rec2.characters_short2 || ' as out_value,'
             ||'   '''|| rec2.characters_short3 || ''' as small_value,'
             ||'   '''|| rec2.characters_short4 || ''' as large_value'
             ||'  FROM zv_c_u232d repo'
             ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
             ||'   ON repo.ccn           = res.ccn'
             ||'  AND repo.budget_group  = res.budget_group'
             ||'  AND repo.rtg_line      = res.rtg_line'
             ||'  AND repo.prod_date     = res.prod_date'
             ||'  AND repo.zone_cd       = res.zone_cd  '   
             ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
             ||'  AND  repo.budget_group = '''|| rec.budget_group ||''''
             ||'  AND  repo.prod_date    = '''|| rec.prod_date ||''''
             ||'  AND  repo.rtg_line     = '''|| rec.rtg_line ||''''
             ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
     v_sql2 := ' )t1 GROUP BY t1.ccn,'
             ||'    t1.budget_group,'
             ||'    t1.prod_date,'
             ||'    t1.rtg_line,'
             ||'    t1.item,'
             ||'    t1.revision,'
             ||'    t1.small_value,'
             ||'    t1.large_value'
             ||'  ) u232244 '
             ||'   ON(e206.ccn                  = u232244.ccn'
             ||'  AND e206.budget_group         = u232244.budget_group'
             ||'  AND e206.line                 = u232244.rtg_line'
             ||'  AND e206.prod_date            = u232244.prod_date'
             ||'  AND e206.item                 = u232244.item'
             ||'  AND e206.revision             = u232244.revision'
             ||'  AND e206.good_out_small_class = u232244.small_value' 
             ||'   )'
             ||'      WHEN MATCHED THEN'
             ||'  UPDATE SET'
             ||'     e206.good_out_large_class  = u232244.large_value,'
             ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u232244.out_value_sum, '                   --不良数
             ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
             ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    update_program = '''|| c_program_name  ||''','
             ||'    update_id      = '''|| c_resource_id ||''''  
             ||'  WHERE u232244.out_value_sum IS NOT NULL ';

     v_sql3 :='      WHEN NOT MATCHED THEN'
             ||'  INSERT ('
             ||'    ccn,'
             ||'    budget_group,'
             ||'    line,'
             ||'    prod_date,'
             ||'    item,'
             ||'    revision,'
             ||'    good_out_small_class,'
             ||'    good_out_large_class,'
             ||'    loss_defect_qty,'
             ||'    lock_date,'
             ||'    lock_time,'
             ||'    insert_dtm,'
             ||'    insert_program,'
             ||'    insert_id,'
             ||'    update_dtm,'
             ||'    update_program,'
             ||'    update_id'
             ||'   )'
             ||'  VALUES ('
             ||'    u232244.ccn,'
             ||'    u232244.budget_group,'
             ||'    u232244.rtg_line, '   
             ||'    u232244.prod_date,'
             ||'    u232244.item,'
             ||'    u232244.revision,'
             ||'    u232244.small_value,'
             ||'    u232244.large_value,'
             ||'    u232244.out_value_sum,'
             ||'    '''|| TRUNC(SYSDATE) ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''','
             ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
             ||'    '''|| c_program_name ||''','
             ||'    '''|| c_resource_id ||''''
             ||'  )'
             ||'  WHERE u232244.out_value_sum IS NOT NULL ';

             
      /*debug 
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
      debug*/
      
      -- 動的SQL実行
      execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3;
      /*debug 
      g_buffer := 'in_loop不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件処理しました';
      C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      debug*/
      v_count:=  v_count + SQL%ROWCOUNT ;

    END LOOP;

  END LOOP;


  g_buffer := '不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_bad_loss_material;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 処理対象取得（工程材料品番紐付けあり・なし）とリンクし、不良ロス実績へ反映
  名前   : pr_regist_bad_loss_truefalse
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_truefalse(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_truefalse';
 
  MERGE INTO c_e206d e206                               -- [不良・ロス実績]
    USING  
      ( SELECT t01.ccn
             , t01.budget_group
             , t01.rtg_line
             , t01.prod_date
             , t01.function_            -- 工程コード
             , ( CASE WHEN e211.ccn IS NULL THEN u208.item     ELSE e211.item     END ) AS item
             , ( CASE WHEN e211.ccn IS NULL THEN u208.revision ELSE e211.revision END ) AS revision
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f2 ELSE c_good_out_small_class_k_f1 END ) AS small_value
             , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_f  ELSE c_good_out_large_class_z_f  END ) AS large_value
             , ROUND( SUM( CASE WHEN e211.ccn IS NULL THEN t01.function_defect_qty ELSE t01.function_defect_qty * e211.comp_qty END ), c_round_digit) AS function_defect_qty
             , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um          -- 在庫単位→購買単位の換算値
                   THEN
                     NULL
                   ELSE
                     CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                       THEN    -- [品目単位換算マスタ]が取得できなかった
                         NVL( to_buy_um_gen.um_scalar, 0 )
                       ELSE    -- [品目単位換算マスタ]が取得できた
                         to_buy_um_itm.um_itm_scalar
                     END
                 END
               ) AS to_buy_scalar
        FROM ( 
                      SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function01 AS function_ , function_defect_qty01 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function02 AS function_ , function_defect_qty02 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function03 AS function_ , function_defect_qty03 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function04 AS function_ , function_defect_qty04 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function05 AS function_ , function_defect_qty05 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function06 AS function_ , function_defect_qty06 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function07 AS function_ , function_defect_qty07 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function08 AS function_ , function_defect_qty08 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function09 AS function_ , function_defect_qty09 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function10 AS function_ , function_defect_qty10 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function11 AS function_ , function_defect_qty11 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function12 AS function_ , function_defect_qty12 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function13 AS function_ , function_defect_qty13 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function14 AS function_ , function_defect_qty14 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
               UNION  SELECT ccn, budget_group, zone_cd, rtg_line, hpl, prod_date, function15 AS function_ , function_defect_qty15 AS function_defect_qty FROM zv_c_u232d WHERE zv_c_u232d.ccn = p_ccn AND zv_c_u232d.link_flg = c_edit_target
             ) t01
          INNER JOIN ( SELECT a01.ccn
                            , a01.budget_group
                            , a01.zone_cd
                            , a01.rtg_line
                            , a01.hpl
                            , a01.prod_date
                            , a01.item_type_seq
                            , a01.item
                            , a01.revision
                       FROM  zv_c_u233d a01
                       WHERE a01.item_type_seq = ( SELECT MIN(s01.item_type_seq)
                                                   FROM   zv_c_u233d s01
                                                   WHERE  a01.ccn          = s01.ccn
                                                   AND    a01.budget_group = s01.budget_group
                                                   AND    a01.zone_cd      = s01.zone_cd
                                                   AND    a01.rtg_line     = s01.rtg_line
                                                   AND    a01.hpl          = s01.hpl
                                                   AND    a01.prod_date    = s01.prod_date
                                                 )
                     ) u208
            ON (
                   t01.ccn          = u208.ccn
              AND  t01.budget_group = u208.budget_group
              AND  t01.zone_cd      = u208.zone_cd
              AND  t01.rtg_line     = u208.rtg_line
              AND  t01.hpl          = u208.hpl
              AND  t01.prod_date    = u208.prod_date
          )
          LEFT OUTER JOIN ( SELECT
                                ccn
                              , budget_group
                              , zone_cd
                              , hpl
                              , function_
                              , proc_item
                              , proc_revision
                              , item
                              , revision
                              , SUM(comp_qty) AS comp_qty
                             FROM
                               c_e211d
                             GROUP BY
                                 ccn
                               , budget_group
                               , zone_cd
                               , hpl
                               , function_
                               , proc_item
                               , proc_revision
                               , item
                               , revision
                           ) e211
            ON (
                   t01.ccn          = e211.ccn
              AND  t01.budget_group = e211.budget_group
              AND  t01.zone_cd      = e211.zone_cd
              --AND  t01.hpl          = e211.hpl
              --AND  TO_CHAR( u208.item_type_seq ) = e211.hpl       -- 品種順序（工程材料品番紐付け情報はHPLに品種順序が入る）
              AND  t01.function_    = e211.function_
              AND  u208.item        = e211.proc_item              -- 仕掛品目
              AND  u208.revision    = e211.proc_revision          -- 仕掛版数
          )
          LEFT OUTER JOIN item_ccn                                     -- [品目マスタ]
            ON (
                   item_ccn.ccn             = e211.ccn
              AND  item_ccn.item            = e211.item
              AND  item_ccn.revision        = e211.revision
          )
          LEFT OUTER JOIN um_itm_s  to_buy_um_itm                 -- [品目単位換算マスタ](購買単位変換）
            ON (
                   to_buy_um_itm.item       = item_ccn.item
              AND  to_buy_um_itm.revision   = item_ccn.revision
              AND  to_buy_um_itm.um_itm_in  = item_ccn.stock_um
              AND  to_buy_um_itm.um_itm_out = item_ccn.buy_um
          )
          LEFT OUTER JOIN um_gen_s  to_buy_um_gen                 -- [一般単位換算マスタ](購買単位変換）
            ON (
                   to_buy_um_gen.um_in      = item_ccn.stock_um
              AND  to_buy_um_gen.um_out     = item_ccn.buy_um
          )
        WHERE
          NVL( t01.function_ , c_glovia_null_string ) <> c_glovia_null_string
        GROUP BY
            t01.ccn
          , t01.budget_group
          , t01.rtg_line
          , t01.prod_date
          , t01.function_
          , ( CASE WHEN e211.ccn IS NULL THEN u208.item     ELSE e211.item     END )
          , ( CASE WHEN e211.ccn IS NULL THEN u208.revision ELSE e211.revision END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_small_class_k_f2 ELSE c_good_out_small_class_k_f1 END )
          , ( CASE WHEN e211.ccn IS NULL THEN c_good_out_large_class_s_f  ELSE c_good_out_large_class_z_f  END )
          , ( CASE WHEN e211.ccn IS NULL OR item_ccn.stock_um = item_ccn.buy_um
                THEN
                  NULL
                ELSE
                  CASE WHEN to_buy_um_itm.um_itm_scalar IS NULL
                    THEN
                      NVL( to_buy_um_gen.um_scalar, 0 )
                    ELSE
                      to_buy_um_itm.um_itm_scalar
                  END
              END
            )
    ) main
    ON ( 
           e206.ccn                  = main.ccn
      AND  e206.budget_group         = main.budget_group
      AND  e206.line                 = main.rtg_line
      AND  e206.prod_date            = main.prod_date
      AND  e206.item                 = main.item
      AND  e206.revision             = main.revision
      AND  e206.total_key01          = main.function_     -- 集計キー01（工程コード）
      AND  e206.good_out_small_class = main.small_value
    ) 

  WHEN MATCHED THEN
    UPDATE SET
        e206.good_out_large_class = main.large_value                             -- 良品外大区分
      , e206.loss_defect_qty      =  CASE WHEN main.to_buy_scalar IS NULL        -- 不良ロス数
                                       THEN
                                         e206.loss_defect_qty + main.function_defect_qty
                                       ELSE
                                         e206.loss_defect_qty + ( main.function_defect_qty * main.to_buy_scalar )
                                     END
      , e206.lock_date            = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e206.lock_time            = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e206.update_dtm           = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e206.update_program       = c_program_name                               -- データ登録元プログラム
      , e206.update_id            = c_resource_id                                -- データ登録元リソース

  WHEN NOT MATCHED THEN 
    INSERT 
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , total_key01                                 -- 集計区分01
      , total_key02                                 -- 集計区分02
      , total_key03                                 -- 集計区分03
      , good_out_small_class                        -- 良品外小区分
      , good_out_large_class                        -- 良品外大区分
      , loss_defect_qty                             -- 不良ロス数
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES ( 
        main.ccn                                    -- 会社コード
      , main.budget_group                           -- 予算単位コード
      , main.rtg_line                               -- ラインコード
      , main.prod_date                              -- 生産日
      , main.item                                   -- 品目
      , main.revision                               -- 版数
      , main.function_                              -- 集計区分01(工程コード)
      , c_glovia_null_string                        -- 集計区分02(未設定)
      , c_glovia_null_string                        -- 集計区分03(未設定)
      , main.small_value                            -- 良品外小区分
      , main.large_value                            -- 良品外大区分
      , CASE WHEN main.to_buy_scalar IS NULL        -- 不良ロス数
          THEN
            main.function_defect_qty
          ELSE
            main.function_defect_qty * main.to_buy_scalar
        END
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
      )
  ;
  
  v_count:= SQL%ROWCOUNT ;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新：' || TO_CHAR( v_count) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_bad_loss_truefalse;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索して、後続バッチ呼び出し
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

    -- 材料消費を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示を呼ぶ 
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（材料）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）を呼ぶ');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

  END LOOP;

    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件処理しました';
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


END C_E0319Q;
/
