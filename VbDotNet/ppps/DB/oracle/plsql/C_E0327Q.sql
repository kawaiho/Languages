CREATE OR REPLACE PACKAGE GLOVIA.C_E0327Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（円筒‐単セル）バッチ
  概要   : 
  名前   : C_E0327Q
  履歴   : 
    2014-03-20  FW)SAKUMA     新規作成  V1.001
    2014-12-10  FW)YONEYAMA   新規作成  V1.002
         ・仕様確定に伴う修正
    2015-08-25  FW)YONEYAMA   更新      V1.003
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA   更新      V1.004
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0327q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0327Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0327Q AS

  --------------------------
  -- グローバル定数定義
  --------------------------
  --共通
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0327Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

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
  c_messageid_E0209         CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209           CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */

  c_glovia_null_string      CONSTANT VARCHAR2(1)   := ' ';      -- 空値
  c_no_link                 CONSTANT VARCHAR2(1)   := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)   := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)   := '2';      -- 反映処理中
  c_mas_loc_all             CONSTANT VARCHAR2(3)   := 'ALL';                              -- 汎用マスタMAS_LOC(ALL)
  c_time_code_key1          CONSTANT VARCHAR2(30)  := 'C_U227D_CY-SC_TIME_CLASS';         -- 汎用マスタ取得キー（時間小区分コード）
  /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
  --c_good_code_key1          CONSTANT VARCHAR2(30)  := 'C_U228D_CY-SC_GOOD_OUT_CLASS';
  --c_good2_code_key1         CONSTANT VARCHAR2(30)  := 'C_U259D_CY-SC_GOOD_OUT_CLASS';
  c_good_code_key1          CONSTANT VARCHAR2(30)  := 'C_U268D_CY-SC_M_GOOD_OUT_CLASS';   -- 汎用マスタ取得キー（良品外区分コード_仕掛品）
  c_good2_code_key1         CONSTANT VARCHAR2(30)  := 'C_U268D_CY-SC_C_GOOD_OUT_CLASS';   -- 汎用マスタ取得キー（良品外区分コード_材料_セル）
  c_good3_code_key1         CONSTANT VARCHAR2(30)  := 'C_U259D_CY-SC_GOOD_OUT_CLASS';     -- 汎用マスタ取得キー（良品外区分コード_材料_その他）
  /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */
  /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
  c_codekey1_tightened      CONSTANT VARCHAR2(30)  := 'DAILY_REPORT_TIGHTENED_CLASS';     -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)   := '26';                               -- 円筒-単セルの日報コード
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */

  --------------------------
  -- グローバルカーソル定義
  --------------------------

  -- 予算単位を取得
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
    )
  IS
    SELECT
      repo.budget_group
    FROM
      zv_c_u227d repo
    WHERE
          repo.ccn        = x_ccn
      AND repo.link_flg    = c_edit_target
    GROUP BY
      budget_group
    ;

  -- 対象となるcodekey2のカーソル
  CURSOR cur_c_x107d_2ndkey(
        x_ccn         VARCHAR2
      , x_mas_loc     VARCHAR2
      , x_code_key1   VARCHAR2
    )
  IS
    SELECT 
        x107d.code_key2
      , x107d.characters_short1
      , x107d.characters_short2
      , x107d.characters_short3
      , x107d.characters_short4
      /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
      , x107d.characters_short5
      /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
    FROM   c_x107d x107d
    WHERE
          x107d.ccn       = x_ccn
      AND x107d.mas_loc   = x_mas_loc
      AND x107d.code_key1 = x_code_key1
      AND x107d.characters_short3 <> c_glovia_null_string
    ORDER  BY
      x107d.code_key2
    ;

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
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
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */

  --------------------------
  -- グローバル変数定義
  --------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域

  ------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------          -- 関数定義 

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

  /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */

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

  -- 不良・ロス実績（仕掛品）追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（材料_セル）追加、更新処理
  /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
  --PROCEDURE pr_regist_bad_loss_material(
  --    p_ccn         IN  VARCHAR2
  --  );
  PROCEDURE pr_regist_bad_loss_material_1(
      p_ccn         IN  VARCHAR2
    );
  /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */

  /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_regist_bad_loss_material_2(
      p_ccn         IN  VARCHAR2
    );
  /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */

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
  機能   : 日報正規テーブル反映(円筒‐単セル）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0327q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0327q_main(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS
  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_peve_date         DATE;                     -- peve業務日付
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシジャ名を設定
  g_active_proc := 'fn_E0327q_main';

  -- 開始ログを出力  
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.004 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.004 */

  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, NULL);

  -- peve業務日付ログを出力
  v_peve_date := C_X9101Q.fn_get_peve_date(p_ccn);
  g_buffer := '【処理日】' || TO_CHAR(v_peve_date, 'YYYY-MM-DD');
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

  RETURN v_ret_code;

  EXCEPTION
  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN c_ret_code_error;

END fn_E0327q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 各作業日報テーブルを各日報正規テーブルに反映する。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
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

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_main';

  -- 作業日報ヘッダ反映開始更新処理
  v_ret := fn_regist_target12( p_ccn );
  IF (v_ret > 0) THEN
    
    /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
    
    -- 日報ヘッダ追加、更新処理  
    pr_regist_dailyrepo( p_ccn );
    
    -- 設備稼働実績追加、更新処理  
    pr_regist_equipwork( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );
    
    -- 不良・ロス実績（仕掛品）追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );
    
    -- 不良・ロス実績（材料_セル）追加、更新処理
    /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
    --pr_regist_bad_loss_material( p_ccn );
    pr_regist_bad_loss_material_1( p_ccn );
    /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */
    
    /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
    -- 不良・ロス実績（材料_その他）追加、更新処理
    pr_regist_bad_loss_material_2( p_ccn );
    /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
    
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


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : 連携フラグ = 1(連携対象)のレコードを連携フラグ = 2(反映処理中)に更新する。
  名前   : fn_regist_target12
------------------------------------------------------------------------------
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

  UPDATE zv_c_u227d SET
      link_flg       = c_edit_target
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE
        link_flg  = c_link_target
    AND ccn = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新=1　→　=2：' || TO_CHAR( v_rec_num) || '件';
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


/* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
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
                   zv_c_u227d  b     -- [作業日報ヘッダ（円筒：単セル機）]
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

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_codekey1_tightened )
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
          || '        zv_c_u227d  b '        -- [作業日報ヘッダ（円筒：単セル機）]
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
/* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報ヘッダ（正規）へ反映
  名前   : pr_regist_dailyrepo
------------------------------------------------------------------------------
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
        repo.line,
        repo.prod_date,
        --,repo.mach_capa
        repo.mach_capa01      --設備能力（MCT)
      FROM zv_c_u227d repo
      WHERE repo.ccn      = p_ccn
      AND  repo.link_flg  = c_edit_target
      ) u227
     ON(e201.ccn          = u227.ccn
    AND e201.budget_group = u227.budget_group
    AND e201.line         = u227.line
    AND e201.prod_date    = u227.prod_date
     )
  WHEN MATCHED THEN
    UPDATE SET
      --e201.mach_capa = u227.mach_capa,  --設備能力（MCT)
      e201.mach_capa = u227.mach_capa01,  --設備能力（MCT)
      lock_date      = TRUNC(SYSDATE),
      lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
      update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      update_program = c_program_name,
      update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
      ccn,
      budget_group,
      prod_date,
      line,
      mach_capa,
      lock_date,
      lock_time,
      update_dtm,
      update_program,
      update_id,
      insert_dtm,
      insert_program,
      insert_id
      )
    VALUES (
      u227.ccn,
      u227.budget_group,
      u227.prod_date,
      u227.line,
      u227.mach_capa01,
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );

  g_buffer := '日報ヘッダ[C_E201D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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
------------------------------------------------------------------------------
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
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';

  -------------------
  -- SQL 削除      --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u227d
                   WHERE  zv_c_u227d.ccn          = c_e203d.ccn
                   AND    zv_c_u227d.budget_group = c_e203d.budget_group
                   AND    c_e203d.line            = zv_c_u227d.line
                   AND    zv_c_u227d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u227d.ccn          = p_ccn
                   AND    zv_c_u227d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL 追加・更新--
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_time_code_key1 )
  LOOP
    
    -- 設備稼働実績[C_E203D]へ追加または更新
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'equipwork INNER LOOP');
    --debug*/
    
      v_sql := 'MERGE INTO c_e203d e203'
             ||'  USING (SELECT repo.ccn,'
             ||'    repo.budget_group,'
             ||'    repo.line,'
             ||'    repo.prod_date,'
             ||     rec2.characters_short2 || ' as time_value' 
             ||'  FROM '||  rec2.characters_short1 ||' repo'
             ||'  WHERE repo.ccn          = '''|| p_ccn ||''''
             ||'  AND  repo.link_flg      = '''|| c_edit_target ||''''
             ||'  ) u227'
             ||'  ON(e203.ccn               = u227.ccn'
             ||'  AND e203.budget_group     = u227.budget_group'
             ||'  AND e203.line             = u227.line'
             ||'  AND e203.prod_date        = u227.prod_date'
             ||'  AND e203.time_small_class = '''|| rec2.characters_short3 ||'''' 
             ||'  )'
             ||'  WHEN MATCHED THEN'
             ||'    UPDATE SET'
             ||'      e203.time      = e203.time + u227.time_value, '                   --時間（分)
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
             ||'      update_dtm,'
             ||'      update_program,'
             ||'      update_id,'
             ||'      insert_dtm,'
             ||'      insert_program,'
             ||'      insert_id'
             ||'     )'
             ||'    VALUES ('
             ||'      u227.ccn,'
             ||'      u227.budget_group,'
             ||'      u227.line,'
             ||'      u227.prod_date,'
             ||'      '''|| rec2.characters_short3 ||''','
             ||'      u227.time_value,'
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
      --debug*/
      EXECUTE IMMEDIATE v_sql || v_sql2;

      v_count:=  v_count+SQL%ROWCOUNT ;
    
    
    END LOOP;
    
  g_buffer := '設備稼働実績[C_E203D]へ追加または更新：' || TO_CHAR( v_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

  EXCEPTION
  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_regist_equipwork;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 勤務時間実績[C_E204D]へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、勤務時間実績[C_E204D]へ反映
  名前   : pr_regist_officework
------------------------------------------------------------------------------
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
      repo.line,
      repo.prod_date,
      repo.ope_hrs1,
      repo.ope_hrs2,
      repo.ope_hrs3,
      repo.ope_hrs4,
      repo.ope_hrs5,
      repo.over_hrs1,
      repo.over_hrs2,
      repo.over_hrs3,
      repo.over_hrs4,
      repo.over_hrs5
    FROM zv_c_u227d repo
    WHERE repo.ccn        = p_ccn
    AND  repo.link_flg    = c_edit_target
    ) u227
     ON(e204.ccn          = u227.ccn
    AND e204.budget_group = u227.budget_group
    AND e204.prod_date    = u227.prod_date
    AND e204.line         = u227.line
    )
  WHEN MATCHED THEN
    UPDATE SET       --操業時間残業時間合計
      e204.time      = u227.ope_hrs1 + u227.ope_hrs2 + u227.ope_hrs3 + u227.ope_hrs4 + u227.ope_hrs5
                     + u227.over_hrs1 + u227.over_hrs2 + u227.over_hrs3 + u227.over_hrs4 + u227.over_hrs5,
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
      update_dtm,
      update_program,
      update_id,
      insert_dtm,
      insert_program,
      insert_id
      )
    VALUES (
      u227.ccn,
      u227.budget_group,
      u227.line,
      u227.prod_date,
      u227.ope_hrs1 + u227.ope_hrs2 + u227.ope_hrs3 + u227.ope_hrs4 + u227.ope_hrs5
      + u227.over_hrs1 + u227.over_hrs2 + u227.over_hrs3 + u227.over_hrs4 + u227.over_hrs5,
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );

  g_buffer := '勤務時間実績[C_E204D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[生産実績]に追加、更新する。
  名前   : pr_regist_prod
------------------------------------------------------------------------------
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
  -- SQL 削除      --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u227d
                   WHERE  zv_c_u227d.ccn          = c_e205d.ccn
                   AND    zv_c_u227d.budget_group = c_e205d.budget_group
                   AND    zv_c_u227d.prod_date    = c_e205d.prod_date
                   AND    c_e205d.line            = zv_c_u227d.line
                   AND    zv_c_u227d.ccn          = p_ccn
                   AND    zv_c_u227d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -------------------
  -- SQL 追加・更新--
  -------------------
  -- 生産実績[C_E205D]へ追加または更新
  /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
  --MERGE INTO c_e205d e205
  --  USING (SELECT res.ccn,
  --           res.budget_group,
  --           res.prod_date,
  --           res.item,
  --           res.revision,
  --           res.sum_act_qty,
  --           item_cata.description as type_memo
  --         FROM ((zv_c_u227d repo
  --         LEFT JOIN (
  --           SELECT u228.ccn,
  --             u228.budget_group,
  --             u228.prod_date,
  --             u228.item,
  --             u228.revision,
  --             SUM(u228.act_qty) AS sum_act_qty
  --           FROM zv_c_u228d u228
  --           GROUP BY u228.ccn,
  --             u228.budget_group,
  --             u228.prod_date,
  --             u228.item,
  --             u228.revision
  --         ) res
  --         ON  repo.ccn          = res.ccn
  --         AND repo.budget_group = res.budget_group
  --         AND repo.prod_date    = res.prod_date)
  --         LEFT JOIN item item_cata
  --         ON res.item = item_cata.item
  --         AND res.revision = item_cata.revision)
  --         WHERE repo.ccn        = p_ccn
  --         AND  repo.link_flg    = c_edit_target
  --         ) u227228
  --   ON(e205.ccn          = u227228.ccn
  --  AND e205.budget_group = u227228.budget_group
  --  AND e205.line         = c_glovia_null_string
  --  AND e205.prod_date    = u227228.prod_date
  --  AND e205.item         = u227228.item
  --  AND e205.revision     = u227228.revision 
  --  )
  --WHEN MATCHED THEN
  --  UPDATE SET
  --    type_memo      = u227228.type_memo,
  --    good_qty       = u227228.sum_act_qty,
  --    lock_date      = TRUNC(SYSDATE),
  --   lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
  --    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --    update_program = c_program_name,
  --    update_id      = c_resource_id
  --WHEN NOT MATCHED THEN
  --  INSERT (
  --    ccn,
  --    budget_group, 
  --    line,
  --    prod_date,
  --    item,
  --    revision ,
  --    type_memo,
  --    good_qty,
  --    lock_date,
  --    lock_time,
  --    insert_dtm,
  --    insert_program,
  --    insert_id
  --    )
  --  VALUES (
  --    u227228.ccn,
  --    u227228.budget_group,
  --    c_glovia_null_string,
  --    u227228.prod_date,
  --    u227228.item,
  --    u227228.revision ,
  --    u227228.type_memo ,
  --    u227228.sum_act_qty,
  --    TRUNC(SYSDATE),
  --    TO_CHAR(SYSDATE , 'HH24MISS'),
  --    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --   c_program_name,
  --    c_resource_id
  --  );
  MERGE INTO c_e205d  e205
    USING (
      SELECT
          act.ccn                            -- 会社コード
        , act.budget_group                   -- 予算単位コード
        , act.line                           -- ラインコード
        , act.prod_date                      -- 生産日
        , act.m_item                         -- モジュール品目
        , act.m_revision                     -- モジュール版数
        , SUM( act.m_act_qty ) AS act_qty    -- 実績数量（モジュール）
        , NVL( deli.qty, 0 )   AS qty        -- 送り数
        /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
        , SUM( act.trans_qty ) AS trans_qty  -- 振替数
        , ROUND( head.mach_capa01 / 6 , 4) AS tact     -- タクト
        /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
      FROM
        zv_c_u228d  act     -- <作業日報完成実績情報（円筒：単セル機）>
        INNER JOIN
          zv_c_u227d  head     -- <作業日報ヘッダ（円筒：単セル機）>
        ON
              head.ccn          = act.ccn
          AND head.budget_group = act.budget_group
          AND head.line         = act.line
          AND head.prod_date    = act.prod_date
        LEFT OUTER JOIN
          ( SELECT
                u236d.ccn
              , u236d.ship_date
              , u236d.budget_group_from
              , u236d.rtg_line_from
              , u236d.item
              , u236d.revision
              , SUM( u236d.qty ) AS qty
            FROM
              zv_c_u236d  u236d     -- <作業日報出庫指示情報>
              INNER JOIN
                zv_c_u227d  head
                ON
                      head.ccn          = u236d.ccn
                  AND head.budget_group = u236d.budget_group_from
                  AND head.line         = u236d.rtg_line_from
                  AND head.prod_date    = u236d.ship_date
            WHERE
                  head.ccn      = p_ccn
              AND head.link_flg = c_edit_target
            GROUP BY
                u236d.ccn
              , u236d.ship_date
              , u236d.budget_group_from
              , u236d.rtg_line_from
              , u236d.item
              , u236d.revision
        ) deli
        ON
              deli.ccn       = act.ccn
          AND deli.ship_date = act.prod_date
          AND deli.budget_group_from = act.budget_group
          AND deli.rtg_line_from     = act.line
          AND deli.item      = act.m_item
          AND deli.revision  = act.m_revision
      WHERE
            head.ccn      = p_ccn
        AND head.link_flg = c_edit_target
      GROUP BY
          act.ccn                  -- 会社コード
        , act.budget_group         -- 予算単位コード
        , act.line                 -- ラインコード
        , act.prod_date            -- 生産日
        , act.m_item               -- モジュール品目
        , act.m_revision           -- モジュール版数
        , NVL( deli.qty, 0 )       -- 送り数
        /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
        , head.mach_capa01         -- タクト
        /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
    ) result_data
    ON (
          e205.ccn          = result_data.ccn
      AND e205.budget_group = result_data.budget_group
      AND e205.prod_date    = result_data.prod_date
      AND e205.line         = result_data.line
      AND e205.item         = result_data.m_item
      AND e205.revision     = result_data.m_revision
    )
  WHEN MATCHED THEN
    UPDATE SET
        good_qty       = result_data.act_qty
      , delivery_qty   = result_data.qty
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
      , trans_qty      = result_data.trans_qty                   -- 振替数
      , tact           = result_data.tact                        -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
      , lock_date      = TRUNC(SYSDATE)
      , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
      , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , update_program = c_program_name
      , update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                   -- 会社コード
      , budget_group          -- 予算単位コード
      , line                  -- ラインコード
      , prod_date             -- 生産日
      , item                  -- 品目
      , revision              -- 版数
      , item_type             -- 品種タイプ
      , cus_buy_loc           -- 顧客品目番号
      , cus_rev               -- 顧客品目版数
      , car                   -- 車種コード
      , bind_qty              -- 拘束数
      , type_memo             -- 通称
      , good_qty              -- 良品生産数
      , delivery_qty          -- 引渡し数
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
      , trans_qty             -- 振替数
      , tact                  -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
      , user_alpha1           -- ユーザ英字１
      , user_alpha2           -- ユーザ英字２
      , user_alpha3           -- ユーザ英字３
      , user_num1             -- ユーザ数字１
      , user_num2             -- ユーザ数字２
      , user_num3             -- ユーザ数字３
      , user_date             -- ユーザ日付
      , user_time             -- ユーザ時間
      , lock_date             -- タイムスタンプ日付
      , lock_time             -- タイムスタンプ時刻
      , insert_dtm            -- データ登録日時
      , insert_program        -- データ登録元プログラム
      , insert_id             -- データ登録元リソース
      , update_dtm            -- データ更新日時
      , update_program        -- データ更新元プログラム
      , update_id             -- データ更新元リソース
    )
    VALUES (
        result_data.ccn                 -- 会社コード
      , result_data.budget_group        -- 予算単位コード
      , result_data.line                -- ラインコード
      , result_data.prod_date           -- 生産日
      , result_data.m_item              -- 品目
      , result_data.m_revision          -- 版数
      , c_glovia_null_string            -- 品種タイプ
      , c_glovia_null_string            -- 顧客品目番号
      , c_glovia_null_string            -- 顧客品目版数
      , c_glovia_null_string            -- 車種コード
      , 0                               -- 拘束数
      , c_glovia_null_string            -- 通称
      , result_data.act_qty             -- 良品生産数
      , result_data.qty                 -- 引渡し数
      /* 2015-08-25  FW)YONEYAMA  add-start     V1.003 */
      , result_data.trans_qty           -- 振替数
      , result_data.tact                -- タクト
      /* 2015-08-25  FW)YONEYAMA  add-end       V1.003 */
      , c_glovia_null_string            -- ユーザ英字１
      , c_glovia_null_string            -- ユーザ英字２
      , c_glovia_null_string            -- ユーザ英字３
      , 0                               -- ユーザ数字１
      , 0                               -- ユーザ数字２
      , 0                               -- ユーザ数字３
      , NULL                            -- ユーザ日付
      , c_glovia_null_string            -- ユーザ時間
      , TRUNC(SYSDATE)                  -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')   -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , c_program_name                  -- データ登録元プログラム
      , c_resource_id                   -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ更新日時
      , c_program_name                  -- データ更新元プログラム
      , c_resource_id                   -- データ更新元リソース
    );
  /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */

  g_buffer := '生産実績[C_E205D]へ追加または更新：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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
  機能   : 不良ロス実績へ追加または更新(仕掛品)
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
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
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL 削除      --       -- 仕掛、材料分をまとめて削除
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u227d
                   WHERE  zv_c_u227d.ccn          = c_e206d.ccn
                   AND    zv_c_u227d.budget_group = c_e206d.budget_group
                   AND    zv_c_u227d.prod_date    = c_e206d.prod_date
                   AND    c_e206d.line            = zv_c_u227d.line
                   AND    zv_c_u227d.ccn          = p_ccn
                   AND    zv_c_u227d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL 追加・更新--
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_good_code_key1 )
  LOOP
    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (  '
           ||'    SELECT '
           ||'        t1.ccn '
           ||'      , t1.budget_group '
           ||'      , t1.line '
           ||'      , t1.prod_date '
           ||'      , t1.item '
           ||'      , t1.revision '
           ||'      , SUM( t1.out_value ) AS out_value_sum '
           ||'      , t1.small_value '
           ||'      , t1.large_value '
           ||'    FROM ( ';
    v_sql1 := '     SELECT '
           ||'          res.ccn '
           ||'        , res.budget_group '
           ||'        , res.line '
           ||'        , res.prod_date '
           ||'        , res.item '
           ||'        , res.revision '
           ||'        , res.' || rec2.characters_short2 || ' AS out_value '
           ||'        , '''|| rec2.characters_short3 || '''  AS small_value '
           ||'        , '''|| rec2.characters_short4 || '''  AS large_value '
           ||'      FROM '
           ||'        zv_c_u227d  repo '
           ||'        INNER JOIN '||  rec2.characters_short1 ||' res'
           ||'          ON    repo.ccn           = res.ccn'
           ||'            AND repo.budget_group  = res.budget_group'
           ||'            AND repo.line          = res.line'
           ||'            AND repo.prod_date     = res.prod_date'
           ||'      WHERE  repo.ccn       = '''|| p_ccn ||''''
           ||'        AND  repo.link_flg  = '''|| c_edit_target ||''''
           /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
           ||'        AND  res.bound_unit = '''|| rec2.characters_short5 ||'''';          -- 拘束単位
           /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
   v_sql2 := '    )t1 '
           ||'    GROUP BY '
           ||'        t1.ccn '
           ||'      , t1.budget_group '
           ||'      , t1.line '
           ||'      , t1.prod_date '
           ||'      , t1.item '
           ||'      , t1.revision '
           ||'      , t1.small_value '
           ||'      , t1.large_value '
           ||'  ) result_data '
           ||'    ON ( '
           ||'          e206.ccn                  = result_data.ccn'
           ||'      AND e206.budget_group         = result_data.budget_group'
           ||'      AND e206.line                 = result_data.line'
           ||'      AND e206.prod_date            = result_data.prod_date'
           ||'      AND e206.item                 = result_data.item'
           ||'      AND e206.revision             = result_data.revision'
           ||'      AND e206.good_out_small_class = result_data.small_value' 
           ||'  )'
           ||'WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'      e206.good_out_large_class = result_data.large_value '
           ||'    , e206.loss_defect_qty      = e206.loss_defect_qty + result_data.out_value_sum '  --不良数
           ||'    , e206.lock_date      = '''|| TRUNC(SYSDATE) ||''''
           ||'    , e206.lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''
           ||'    , e206.update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''
           ||'    , e206.update_program = '''|| c_program_name  ||''''
           ||'    , e206.update_id      = '''|| c_resource_id ||'''';
   v_sql3 := 'WHEN NOT MATCHED THEN'
           ||'  INSERT ('
           ||'      ccn '                    -- 会社コード
           ||'    , budget_group '           -- 予算単位コード
           ||'    , line '                   -- ラインコード
           ||'    , prod_date '              -- 生産日
           ||'    , item '                   -- 品目
           ||'    , revision '               -- 版数
           /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
           ||'    , cus_buy_loc '            -- 顧客品目番号
           ||'    , cus_rev '                -- 顧客品目版数
           ||'    , car '                    -- 車種コード
           ||'    , bind_qty '               -- 拘束数
           ||'    , total_key01 '            -- 集計キー01
           ||'    , total_key02 '            -- 集計キー02
           ||'    , total_key03 '            -- 集計キー03
           /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
           ||'    , good_out_small_class '   -- 良品外小区分
           ||'    , good_out_large_class '   -- 良品外大区分
           ||'    , loss_defect_qty '        -- 不良ロス数
           /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
           ||'    , total_class01 '          -- 集計区分01
           ||'    , total_class02 '          -- 集計区分02
           ||'    , total_class03 '          -- 集計区分03
           /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
           ||'    , user_alpha1 '            -- ユーザ英字１
           ||'    , user_alpha2 '            -- ユーザ英字２
           ||'    , user_alpha3 '            -- ユーザ英字３
           ||'    , user_num1 '              -- ユーザ数字１
           ||'    , user_num2 '              -- ユーザ数字２
           ||'    , user_num3 '              -- ユーザ数字３
           ||'    , user_date '              -- ユーザ日付
           ||'    , user_time '              -- ユーザ時間
           ||'    , lock_date '              -- タイムスタンプ日付
           ||'    , lock_time '              -- タイムスタンプ時刻
           ||'    , insert_dtm '             -- データ登録日時
           ||'    , insert_program '         -- データ登録元プログラム
           ||'    , insert_id '              -- データ登録元リソース
           ||'    , update_dtm '             -- データ更新日時
           ||'    , update_program '         -- データ更新元プログラム
           ||'    , update_id '              -- データ更新元リソース
           ||'  )';
   v_sql4 := '  VALUES ('
           ||'      result_data.ccn '                  -- 会社コード
           ||'    , result_data.budget_group '         -- 予算単位コード
           ||'    , result_data.line '                 -- ラインコード
           ||'    , result_data.prod_date '            -- 生産日
           ||'    , result_data.item '                 -- 品目
           ||'    , result_data.revision '             -- 版数
           /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目番号
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目版数
           ||'    , '''|| c_glovia_null_string ||''''  -- 車種コード
           ||'    , '  || 0                            -- 拘束数
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー01
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー03
           /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
           ||'    , result_data.small_value '          -- 良品外小区分
           ||'    , result_data.large_value '          -- 良品外大区分
           ||'    , result_data.out_value_sum '        -- 不良ロス数
           /* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分01
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分03
           /* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字１
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字２
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字３
           ||'    , '  || 0                            -- ユーザ数字１
           ||'    , '  || 0                            -- ユーザ数字２
           ||'    , '  || 0                            -- ユーザ数字３
           ||'    , NULL '                             -- ユーザ日付
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ時間
           ||'    , '''|| TRUNC(SYSDATE) ||''''                                 -- タイムスタンプ日付
           ||'    , '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''                  -- タイムスタンプ時刻
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ登録日時
           ||'    , '''|| c_program_name ||''''                                 -- データ登録元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ登録元リソース
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ更新日時
           ||'    , '''|| c_program_name ||''''                                 -- データ更新元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ更新元リソース
           ||'  ) ';
           
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql  : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    -- debug*/
    
    -- 動的SQL実行
    EXECUTE IMMEDIATE v_sql  || v_sql1 || v_sql2 || v_sql3 || v_sql4;
    v_count:=  v_count + SQL%ROWCOUNT ;
    
  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新(仕掛品)：' || TO_CHAR( v_count) || '件';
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


/* 2014-12-10  FW)YONEYAMA  add-start     V1.002 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新(材料_セル)
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_material_1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_material_1(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material_1';

  -------------------
  -- SQL 追加・更新--
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_good2_code_key1 )
  LOOP
    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (  '
           ||'    SELECT '
           ||'        t1.ccn '
           ||'      , t1.budget_group '
           ||'      , t1.line '
           ||'      , t1.prod_date '
           ||'      , t1.item '
           ||'      , t1.revision '
           ||'      , SUM( t1.out_value ) AS out_value_sum '
           ||'      , t1.small_value '
           ||'      , t1.large_value '
           ||'    FROM ( ';
    v_sql1 := '     SELECT '
           ||'          res.ccn '
           ||'        , res.budget_group '
           ||'        , res.line '
           ||'        , res.prod_date '
           ||'        , res.item '
           ||'        , res.revision '
           ||'        , res.' || rec2.characters_short2 || ' AS out_value '
           ||'        , '''|| rec2.characters_short3 || '''  AS small_value '
           ||'        , '''|| rec2.characters_short4 || '''  AS large_value '
           ||'      FROM '
           ||'        zv_c_u227d  repo '
           ||'        INNER JOIN '||  rec2.characters_short1 ||' res'
           ||'          ON    repo.ccn           = res.ccn'
           ||'            AND repo.budget_group  = res.budget_group'
           ||'            AND repo.line          = res.line'
           ||'            AND repo.prod_date     = res.prod_date'
           ||'      WHERE  repo.ccn       = '''|| p_ccn ||''''
           ||'        AND  repo.link_flg  = '''|| c_edit_target ||''''
           ||'        AND  res.bound_unit = '''|| rec2.characters_short5 ||'''';          -- 拘束単位
   v_sql2 := '    )t1 '
           ||'    GROUP BY '
           ||'        t1.ccn '
           ||'      , t1.budget_group '
           ||'      , t1.line '
           ||'      , t1.prod_date '
           ||'      , t1.item '
           ||'      , t1.revision '
           ||'      , t1.small_value '
           ||'      , t1.large_value '
           ||'  ) result_data '
           ||'    ON ( '
           ||'          e206.ccn                  = result_data.ccn'
           ||'      AND e206.budget_group         = result_data.budget_group'
           ||'      AND e206.line                 = result_data.line'
           ||'      AND e206.prod_date            = result_data.prod_date'
           ||'      AND e206.item                 = result_data.item'
           ||'      AND e206.revision             = result_data.revision'
           ||'      AND e206.good_out_small_class = result_data.small_value' 
           ||'  )'
           ||'WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'      e206.good_out_large_class = result_data.large_value '
           ||'    , e206.loss_defect_qty      = e206.loss_defect_qty + result_data.out_value_sum '  --不良数
           ||'    , e206.lock_date      = '''|| TRUNC(SYSDATE) ||''''
           ||'    , e206.lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''
           ||'    , e206.update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''
           ||'    , e206.update_program = '''|| c_program_name  ||''''
           ||'    , e206.update_id      = '''|| c_resource_id ||'''';
   v_sql3 := 'WHEN NOT MATCHED THEN'
           ||'  INSERT ('
           ||'      ccn '                    -- 会社コード
           ||'    , budget_group '           -- 予算単位コード
           ||'    , line '                   -- ラインコード
           ||'    , prod_date '              -- 生産日
           ||'    , item '                   -- 品目
           ||'    , revision '               -- 版数
           ||'    , cus_buy_loc '            -- 顧客品目番号
           ||'    , cus_rev '                -- 顧客品目版数
           ||'    , car '                    -- 車種コード
           ||'    , bind_qty '               -- 拘束数
           ||'    , total_key01 '            -- 集計キー01
           ||'    , total_key02 '            -- 集計キー02
           ||'    , total_key03 '            -- 集計キー03
           ||'    , good_out_small_class '   -- 良品外小区分
           ||'    , good_out_large_class '   -- 良品外大区分
           ||'    , loss_defect_qty '        -- 不良ロス数
           ||'    , total_class01 '          -- 集計区分01
           ||'    , total_class02 '          -- 集計区分02
           ||'    , total_class03 '          -- 集計区分03
           ||'    , user_alpha1 '            -- ユーザ英字１
           ||'    , user_alpha2 '            -- ユーザ英字２
           ||'    , user_alpha3 '            -- ユーザ英字３
           ||'    , user_num1 '              -- ユーザ数字１
           ||'    , user_num2 '              -- ユーザ数字２
           ||'    , user_num3 '              -- ユーザ数字３
           ||'    , user_date '              -- ユーザ日付
           ||'    , user_time '              -- ユーザ時間
           ||'    , lock_date '              -- タイムスタンプ日付
           ||'    , lock_time '              -- タイムスタンプ時刻
           ||'    , insert_dtm '             -- データ登録日時
           ||'    , insert_program '         -- データ登録元プログラム
           ||'    , insert_id '              -- データ登録元リソース
           ||'    , update_dtm '             -- データ更新日時
           ||'    , update_program '         -- データ更新元プログラム
           ||'    , update_id '              -- データ更新元リソース
           ||'  )';
   v_sql4 := '  VALUES ('
           ||'      result_data.ccn '                  -- 会社コード
           ||'    , result_data.budget_group '         -- 予算単位コード
           ||'    , result_data.line '                 -- ラインコード
           ||'    , result_data.prod_date '            -- 生産日
           ||'    , result_data.item '                 -- 品目
           ||'    , result_data.revision '             -- 版数
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目番号
           ||'    , '''|| c_glovia_null_string ||''''  -- 顧客品目版数
           ||'    , '''|| c_glovia_null_string ||''''  -- 車種コード
           ||'    , '  || 0                            -- 拘束数
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー01
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計キー03
           ||'    , result_data.small_value '          -- 良品外小区分
           ||'    , result_data.large_value '          -- 良品外大区分
           ||'    , result_data.out_value_sum '        -- 不良ロス数
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分01
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分02
           ||'    , '''|| c_glovia_null_string ||''''  -- 集計区分03
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字１
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字２
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ英字３
           ||'    , '  || 0                            -- ユーザ数字１
           ||'    , '  || 0                            -- ユーザ数字２
           ||'    , '  || 0                            -- ユーザ数字３
           ||'    , NULL '                             -- ユーザ日付
           ||'    , '''|| c_glovia_null_string ||''''  -- ユーザ時間
           ||'    , '''|| TRUNC(SYSDATE) ||''''                                 -- タイムスタンプ日付
           ||'    , '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''''                  -- タイムスタンプ時刻
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ登録日時
           ||'    , '''|| c_program_name ||''''                                 -- データ登録元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ登録元リソース
           ||'    , '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''''     -- データ更新日時
           ||'    , '''|| c_program_name ||''''                                 -- データ更新元プログラム
           ||'    , '''|| c_resource_id ||''''                                  -- データ更新元リソース
           ||'  ) ';
    
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql  : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql4 : ' || v_sql4 );
    -- debug*/
    
    -- 動的SQL実行
    EXECUTE IMMEDIATE v_sql  || v_sql1 || v_sql2 || v_sql3 || v_sql4;
    v_count:=  v_count + SQL%ROWCOUNT ;
    
  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新(材料_セル)：' || TO_CHAR( v_count) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);
    g_buffer := '会社コード：' || p_ccn;

    RAISE;

END pr_regist_bad_loss_material_1;
/* 2014-12-10  FW)YONEYAMA  add-end       V1.002 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新(材料_その他)
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_material_2
------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
/* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
--PROCEDURE pr_regist_bad_loss_material(
PROCEDURE pr_regist_bad_loss_material_2(
/* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
  --g_active_proc := 'pr_regist_bad_loss_material';
  g_active_proc := 'pr_regist_bad_loss_material_2';
  /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */

  /* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
  --FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_good2_code_key1 )
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_good3_code_key1 )
  /* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */
  LOOP
    
    -- 不良ロス実績[C_E206D]へ追加または更新
    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (SELECT t1.ccn, '
           ||'    t1.budget_group,'
           ||'    t1.line,'
           ||'    t1.prod_date,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    SUM(t1.out_value) AS out_value_sum,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  FROM ('
           ;
   v_sql1 := '  SELECT res.ccn,'
           ||'    res.budget_group,'
           ||'    res.line,'
           ||'    res.prod_date,'
           ||'    res.item,'
           ||'    res.revision,'
           ||'    ' || rec2.characters_short2 || ' AS out_value,' 
           ||'   '''|| rec2.characters_short3 || ''' AS small_value,' 
           ||'   '''|| rec2.characters_short4 || ''' AS large_value ' 
           ||'  FROM zv_c_u227d repo'
           ||'  INNER JOIN '||  rec2.characters_short1 ||' res'
           ||'   ON repo.ccn           = res.ccn'
           ||'  AND repo.budget_group  = res.budget_group'
           ||'  AND repo.line          = res.line'
           ||'  AND repo.prod_date     = res.prod_date'
           ||'  WHERE repo.ccn         = '''|| p_ccn ||''''
           ||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
   v_sql2 := ' )t1 GROUP BY t1.ccn,'
           ||'    t1.budget_group,'
           ||'    t1.line,'
           ||'    t1.prod_date,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  ) u227259 '
           ||'   ON(e206.ccn                  = u227259.ccn'
           ||'  AND e206.budget_group         = u227259.budget_group'
           ||'  AND e206.line                 = u227259.line'
           ||'  AND e206.prod_date            = u227259.prod_date'
           ||'  AND e206.item                 = u227259.item'
           ||'  AND e206.revision             = u227259.revision'
           ||'  AND e206.good_out_small_class = u227259.small_value' 
           ||'   )'
           ||'      WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'    e206.good_out_large_class  = u227259.large_value,'
           ||'    e206.loss_defect_qty  = e206.loss_defect_qty + u227259.out_value_sum, '                   --不良数
           ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
           ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    update_program = '''|| c_program_name  ||''','
           ||'    update_id      = '''|| c_resource_id ||''''  
           ||'  WHERE u227259.out_value_sum IS NOT NULL ';
    v_sql3 :='WHEN NOT MATCHED THEN'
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
           ||'    update_dtm,'
           ||'    update_program,'
           ||'    update_id,'
           ||'    insert_dtm,'
           ||'    insert_program,'
           ||'    insert_id'
           ||'   )'
           ||'  VALUES ('
           ||'    u227259.ccn,'
           ||'    u227259.budget_group,'
           ||'    u227259.line,'
           ||'    u227259.prod_date,'
           ||'    u227259.item,'
           ||'    u227259.revision,'
           ||'    u227259.small_value,'
           ||'    u227259.large_value,'
           ||'    u227259.out_value_sum,'
           ||'    '''|| TRUNC(SYSDATE) ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''''
           ||'  )'
           ||'  WHERE u227259.out_value_sum IS NOT NULL ';
    
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql1 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql2 );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql3 );
    --debug*/
    
    -- 動的SQL実行
    EXECUTE IMMEDIATE v_sql ||v_sql1 || v_sql2 || v_sql3;
    v_count:=  v_count + SQL%ROWCOUNT ;
    
  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加または更新(材料_その他)：' || TO_CHAR( v_count) || '件';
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

/* 2014-12-10  FW)YONEYAMA  update-start  V1.002 */
--END pr_regist_bad_loss_material;
END pr_regist_bad_loss_material_2;
/* 2014-12-10  FW)YONEYAMA  update-end    V1.002 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードを集約取得検索して、後続バッチ呼び出し
  名前   : pr_budget_batchs
------------------------------------------------------------------------------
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


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   :  連携フラグ = 2(反映処理中)のレコードを連携フラグ = 0(連携対象外)に更新する。
  名前   : pr_regist_target20
------------------------------------------------------------------------------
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

  UPDATE zv_c_u227d SET
      link_flg       = c_no_link
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE
        link_flg  = c_edit_target
    AND ccn       = p_ccn
  ;

  g_buffer := '連携フラグ更新=2　→　=0：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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


END C_E0327Q;
/
