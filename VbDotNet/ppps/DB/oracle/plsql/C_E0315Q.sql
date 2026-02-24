CREATE OR REPLACE PACKAGE GLOVIA.C_E0315Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（組立‐B‐2.7）処理
  概要   : 日報正規テーブルへの反映を行う。
  名前   : C_E0315Q
  履歴   :
    2014-03-21  FW)SAKAKURA  新規作成  V1.001
    2014-03-21  FW)YONEYAMA  更新      V1.002
         ・不良・ロス実績追加、更新（工程材料品番紐付けあり・なし）処理の
           工程コードを15から25に変更（工程コード16～25の取得を追加)
    2015-08-20  FW)YONEYAMA  更新      V1.003
         ・日報承認テーブルの反映処理を追加
         ・生産実績テーブルの反映処理にタクトと振替数を追加
    2015-09-25  FW)YONEYAMA  更新      V1.004
         ・ログの出力単位を１日単位に変更
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_e0315q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_E0315Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0315Q AS
    
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0315Q';
  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了
  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  -- エラーメッセージ
  c_messageid_E0001         CONSTANT VARCHAR2(5)   := 'E0001';
  c_message_E0001           CONSTANT VARCHAR2(100) := '異常終了しました。';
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
  /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
  c_messageid_E0282         CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282           CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */

  -- 初期値 --
  c_no_link                 CONSTANT VARCHAR2(1)  := '0';      -- 連携対象外
  c_link_target             CONSTANT VARCHAR2(1)  := '1';      -- 連携対象
  c_edit_target             CONSTANT VARCHAR2(1)  := '2';      -- 反映処理中
  c_round_digit             CONSTANT NUMBER(1)    := 4;        -- 小数点四捨五入桁数

  c_mas_loc_all             CONSTANT VARCHAR2(3)  := 'ALL';                           -- MAS_LOC = 'ALL'
  c_x107d_code_key1         CONSTANT VARCHAR2(30) := 'C_U215D_B-2.7_TIME_CLASS';      -- 時間小区分コード
  c_x107d_code_key2         CONSTANT VARCHAR2(30) := 'C_U247D_B-2.7_GOOD_OUT_CLASS';  -- 不良・ロス実績(仕掛品） 良品外区分コード
  c_x107d_code_key3         CONSTANT VARCHAR2(30) := 'C_U244D_B-2.7_GOOD_OUT_CLASS';  -- 不良・ロス実績(材料） 良品外区分コード
  /* 2015-08-20  FW)YONEYAMA  add-start  V1.003 */
  c_x107d_code_key4         CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS';  -- 日報承認コードを取得するためのキー
  c_daily_code              CONSTANT VARCHAR2(2)  := '17';          -- 組立B2.7の日報コード
  /* 2015-08-20  FW)YONEYAMA  add-end    V1.003 */

  -- 良品外小区分 --
  c_good_out_small_class_k_f1    CONSTANT VARCHAR2(4) := '9000';    -- 工程_不良
  c_good_out_small_class_k_f2    CONSTANT VARCHAR2(4) := '9100';    -- 工程_不良
  
  -- 良品外大区分 --
  c_good_out_large_class_z_f     CONSTANT VARCHAR2(2) := '03';      -- 材料_不良
  c_good_out_large_class_s_f     CONSTANT VARCHAR2(2) := '06';      -- 仕掛_不良


  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  --カーソル データを取得する。
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
    )
  IS
    SELECT repo.budget_group
    FROM   zv_c_u215d repo
    WHERE  repo.ccn      = x_ccn
    AND    repo.link_flg = c_edit_target
    GROUP BY budget_group;

  -- 対象となるcodekey2のカーソル
  CURSOR cur_c_x107d_2ndkey(
      x_ccn         VARCHAR2
    , x_mas_loc     VARCHAR2
    , x_code_key1   VARCHAR2
    )
  IS
    SELECT code_key2
         , characters_short1
         , characters_short2
         , characters_short3
         , characters_short4
    FROM   c_x107d 
    WHERE  c_x107d.ccn       = x_ccn
    AND    c_x107d.mas_loc   = x_mas_loc
    AND    c_x107d.code_key1 = x_code_key1
    AND    c_x107d.characters_short3 <> c_glovia_null_string
    ORDER  BY code_key2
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

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);               -- 作業領域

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

  -- 不良・ロス実績(仕掛品)追加、更新処理
  PROCEDURE pr_regist_bad_loss_proc_item(
      p_ccn         IN  VARCHAR2
    );
    
  -- 不良・ロス実績(材料)追加、更新処理
  PROCEDURE pr_regist_bad_loss_material(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績追加、更新（工程材料品番紐付けあり・なし）処理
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
  タイプ : プロシージャ
  機能   : 日報正規テーブル反映（組立‐B‐2.7）処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_e0315q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_e0315q_main(
  p_jobcode           IN  VARCHAR2,
  p_execute_datetime  IN  VARCHAR2,
  p_log_directory     IN  VARCHAR2,
  p_ccn               IN  VARCHAR2
) RETURN NUMBER
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名  
  v_peve_date         DATE;                     -- peve業務日付
  v_ret_code          NUMBER(3);                -- 処理結果コード
BEGIN

  -- 実行中プロシージャ名を設定
  g_active_proc := 'fn_e0315q_main';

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

END fn_e0315q_main;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : [日報ヘッダ][生産実績]へのデータ移送を行う。
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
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
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_ret               NUMBER(10) := 0;          -- 戻り値      
BEGIN

  -- 実行中プロシージャ名を退避、設定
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

    -- 設備稼働実績追加、更新処理
    pr_regist_equipwork( p_ccn );

    -- 勤務時間実績追加、更新処理
    pr_regist_officework( p_ccn );

    -- 生産実績追加、更新処理
    pr_regist_prod( p_ccn );

    -- 不良・ロス実績(仕掛品)追加、更新処理
    pr_regist_bad_loss_proc_item( p_ccn );

    -- 不良・ロス実績(材料)追加、更新処理
    pr_regist_bad_loss_material( p_ccn );

    -- 不良・ロス実績追加、更新（工程材料品番紐付けあり・なし）処理
    pr_regist_bad_loss_truefalse( p_ccn );

    -- 後続バッチ処理の呼び出し処理  
    pr_budget_batchs( p_jobcode 
                    , p_execute_datetime  
                    , p_log_directory
                    , p_ccn );

    -- 正規テーブルへの反映済み更新処理
    pr_regist_target20( p_ccn );

  END IF;

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN c_ret_code_ok;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END fn_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 作業日報ヘッダ反映開始更新処理
  概要   : 連携フラグ=1 を　=2　に変更
  名前   : fn_regist_target12
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
FUNCTION fn_regist_target12(
    p_ccn         IN  VARCHAR2
  ) RETURN NUMBER
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_rec_num             NUMBER(10) := 0;          -- 更新件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'fn_regist_target12';

  -------------------
  -- 更新          --
  -------------------
  UPDATE zv_c_u215d SET
      link_flg       = c_edit_target
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE link_flg = c_link_target
  AND   ccn      = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;

  g_buffer := '連携フラグ更新(1→2)：' || TO_CHAR( v_rec_num ) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_rec_num;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);

    RAISE;

END fn_regist_target12;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 正規テーブルへの反映済み更新処理
  概要   : 連携フラグを"2"（反映処理中）から"0"（連携対象外）に更新する。
  名前   : pr_regist_target20
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_target20(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_rec_num             NUMBER(10) := 0;          -- 更新件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_target20';

  UPDATE zv_c_u215d SET
      link_flg       = c_no_link
    , lock_date      = TRUNC(SYSDATE)
    , lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , update_program = c_program_name
    , update_id      = c_resource_id
  WHERE  link_flg = c_edit_target
    AND  ccn      = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;

  g_buffer := '連携フラグ更新(2→0)：' || TO_CHAR( v_rec_num ) || '件処理しました';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 連携フラグ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0209, c_message_E0209);

    RAISE;

END pr_regist_target20;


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
                   zv_c_u215d  b     -- [作業日報ヘッダ(組立・B・2.7)]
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

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_x107d_code_key4 )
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
          || '        zv_c_u215d  b '        -- [作業日報ヘッダ(組立・B・2.7)]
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
/* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 日報ヘッダ追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[日報ヘッダ]に追加、更新する。
  名前   : pr_regist_dailyrepo
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_dailyrepo(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_dailyrepo';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e201d e201                              -- [日報ヘッダ]
    USING 
      ( SELECT zv_c_u215d.ccn
             , zv_c_u215d.budget_group
             , zv_c_u215d.rtg_line
             , zv_c_u215d.prod_date
             , zv_c_u215d.mach_capa
        FROM   zv_c_u215d                                 -- [作業日報ヘッダ（組立・B・2.7）]
        WHERE  zv_c_u215d.ccn      = p_ccn
        AND    zv_c_u215d.link_flg = c_edit_target
      ) u215
      ON ( e201.ccn          = u215.ccn
      AND  e201.budget_group = u215.budget_group
      AND  e201.line         = u215.rtg_line
      AND  e201.prod_date    = u215.prod_date
         )
  WHEN MATCHED THEN
    UPDATE SET
        e201.mach_capa      = u215.mach_capa                               -- 設備能力
      , e201.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e201.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e201.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e201.update_program = c_program_name                               -- データ登録元プログラム
      , e201.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , mach_capa                                   -- 設備能力
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u215.ccn                                    -- 会社コード
      , u215.budget_group                           -- 予算単位コード
      , u215.rtg_line                               -- ラインコード
      , u215.prod_date                              -- 生産日
      , u215.mach_capa                              -- 設備能力
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    );

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '日報ヘッダ[C_E201D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 日報ヘッダ更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0176, c_message_E0176);

    RAISE;

END pr_regist_dailyrepo;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 設備稼働実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[設備稼働実績]に追加、更新する。
  名前   : pr_regist_equipwork
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_equipwork(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u215d.ccn%type;
  v_bind_link_flg           c_u215d.link_flg%type;

  v_bind_lock_date          c_e203d.lock_date%type;
  v_bind_lock_time          c_e203d.lock_time%type;
  v_bind_insert_dtm         c_e203d.insert_dtm%type;
  v_bind_insert_program     c_e203d.insert_program%type;
  v_bind_insert_id          c_e203d.insert_id%type;
  v_bind_update_dtm         c_e203d.update_dtm%type;
  v_bind_update_program     c_e203d.update_program%type;
  v_bind_update_id          c_e203d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_equipwork';


  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u215d
                   WHERE  zv_c_u215d.ccn          = c_e203d.ccn
                   AND    zv_c_u215d.budget_group = c_e203d.budget_group
                   AND    zv_c_u215d.rtg_line     = c_e203d.line
                   AND    zv_c_u215d.prod_date    = c_e203d.prod_date
                   AND    zv_c_u215d.ccn          = p_ccn
                   AND    zv_c_u215d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_x107d_code_key1 )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_lock_date      := TRUNC(SYSDATE);
    v_bind_lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');
    v_bind_insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_insert_program := c_program_name;
    v_bind_insert_id      := c_resource_id;
    v_bind_update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_update_program := c_program_name;
    v_bind_update_id      := c_resource_id;

    v_bind_characters_short3 := rec2.characters_short3;
    v_bind_characters_short4 := rec2.characters_short4;

    -- SQL --
    v_sql1 := ' MERGE INTO c_e203d e203 '                              -- [設備稼働実績]
           || '   USING  '
           || '     ( SELECT c_u215d.ccn '
           || '            , c_u215d.budget_group '
           || '            , c_u215d.rtg_line '
           || '            , c_u215d.prod_date '
           || '            , :v_bind_pos01001 AS time_small_class '
           || '            , ' || rec2.characters_short2 || ' AS time '
           || '       FROM   ' || rec2.characters_short1 || ' c_u215d '
           || '       WHERE c_u215d.ccn      = :v_bind_pos01002 '
           || '       AND   c_u215d.link_flg = :v_bind_pos01003 '
           || '     ) u215 '
           || '   ON ( e203.ccn              = u215.ccn '
           || '   AND  e203.budget_group     = u215.budget_group '
           || '   AND  e203.line             = u215.rtg_line ' 
           || '   AND  e203.prod_date        = u215.prod_date '
           || '   AND  e203.time_small_class = u215.time_small_class ' 
           || '       ) ';
    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e203.time_small_class = u215.time_small_class '   -- 時間小区分。主キーのため更新不要。
           || '        e203.time             = e203.time + u215.time '   -- 時間。加算する。
           || '      , e203.lock_date        = :v_bind_pos02001 '        -- タイムスタンプ日付
           || '      , e203.lock_time        = :v_bind_pos02002 '        -- タイムスタンプ時刻
           || '      , e203.update_dtm       = :v_bind_pos02003 '        -- データ登録日時
           || '      , e203.update_program   = :v_bind_pos02004 '        -- データ登録元プログラム
           || '      , e203.update_id        = :v_bind_pos02005 ';       -- データ登録元リソース

    v_sql3 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                                         -- 会社コード
           || '      , budget_group '                                -- 予算単位コード
           || '      , line '                                        -- ラインコード
           || '      , prod_date '                                   -- 生産日
           || '      , time_small_class '                            -- 時間小区分
           || '      , time '                                        -- 時間
           || '      , lock_date '                                   -- タイムスタンプ日付
           || '      , lock_time '                                   -- タイムスタンプ時刻
           || '      , insert_dtm '                                  -- データ登録日時
           || '      , insert_program '                              -- データ登録元プログラム
           || '      , insert_id '                                   -- データ登録元リソース
           || '      , update_dtm '                                  -- データ更新日時
           || '      , update_program '                              -- データ更新元プログラム
           || '      , update_id '                                   -- データ更新元リソース
           || '      ) VALUES ( '
           || '        u215.ccn '                                    -- 会社コード
           || '      , u215.budget_group '                           -- 予算単位コード
           || '      , u215.rtg_line '                               -- ラインコード
           || '      , u215.prod_date '                              -- 生産日
           || '      , u215.time_small_class '                       -- 時間小区分
           || '      , u215.time '                                   -- 時間
           || '      , :v_bind_pos03001 '                            -- タイムスタンプ日付
           || '      , :v_bind_pos03002 '                            -- タイムスタンプ時刻
           || '      , :v_bind_pos03003 '                            -- データ登録日時
           || '      , :v_bind_pos03004 '                            -- データ登録元プログラム
           || '      , :v_bind_pos03005 '                            -- データ登録元リソース
           || '      , :v_bind_pos03006 '                            -- データ更新日時
           || '      , :v_bind_pos03007 '                            -- データ更新元プログラム
           || '      , :v_bind_pos03008 '                            -- データ更新元リソース
           || '    ) ';

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
--     , v_bind_characters_short4
       , v_bind_ccn
       , v_bind_link_flg

         -- 02XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 03XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_insert_dtm
       , v_bind_insert_program
       , v_bind_insert_id
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 設備稼働実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0178, c_message_E0178);

    RAISE;

END pr_regist_equipwork;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 勤務時間実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[勤務時間実績]に追加、更新する。
  名前   : pr_regist_officework
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_officework(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_officework';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e204d e204                              -- [勤務時間実績]
    USING 
      ( SELECT zv_c_u215d.ccn
             , zv_c_u215d.budget_group
             , zv_c_u215d.rtg_line
             , zv_c_u215d.prod_date
             , zv_c_u215d.office_min01
             + zv_c_u215d.office_min02
             + zv_c_u215d.office_min03 AS office_min
        FROM   zv_c_u215d                                 -- [作業日報ヘッダ（組立・B・2.7）]
        WHERE  zv_c_u215d.ccn      = p_ccn
        AND    zv_c_u215d.link_flg = c_edit_target
      ) u215
      ON ( e204.ccn          = u215.ccn
      AND  e204.budget_group = u215.budget_group
      AND  e204.line         = u215.rtg_line
      AND  e204.prod_date    = u215.prod_date
         )
  WHEN MATCHED THEN
    UPDATE SET
        e204.time           = u215.office_min                              -- 時間
      , e204.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e204.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e204.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e204.update_program = c_program_name                               -- データ登録元プログラム
      , e204.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , time                                        -- 時間
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u215.ccn                                    -- 会社コード
      , u215.budget_group                           -- 予算単位コード
      , u215.rtg_line                               -- ラインコード
      , u215.prod_date                              -- 生産日
      , u215.office_min                             -- 時間
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    );

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '勤務時間実績[C_E204D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 勤務時間実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0179, c_message_E0179);

    RAISE;

END pr_regist_officework;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 生産実績追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[生産実績]に追加、更新する。
  名前   : pr_regist_prod
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_prod(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_prod';

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u215d
                   WHERE  zv_c_u215d.ccn          = c_e205d.ccn
                   AND    zv_c_u215d.budget_group = c_e205d.budget_group
                   AND    zv_c_u215d.rtg_line     = c_e205d.line
                   AND    zv_c_u215d.prod_date    = c_e205d.prod_date
                   AND    zv_c_u215d.ccn          = p_ccn
                   AND    zv_c_u215d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e205d e205                              -- [生産実績]
    USING 
      ( SELECT zv_c_u247d.ccn
             , zv_c_u247d.budget_group
             , zv_c_u247d.rtg_line
             , zv_c_u247d.prod_date
             , zv_c_u247d.type_memo
             , zv_c_u247d.act_qty02
             , zv_c_u247d.item
             , zv_c_u247d.revision
             --, c_u236d.qty
             , NVL( zv_c_u236d.qty, 0) AS qty
             /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
             , zv_c_u247d.trans_qty01       -- 振替数量01
             , zv_c_u247d.trans_qty02       -- 振替数量02
             , zv_c_u247d.trans_qty03       -- 振替数量03
             , zv_c_u247d.trans_qty04       -- 振替数量04
             , zv_c_u247d.trans_qty05       -- 振替数量05
             , zv_c_u215d.mach_capa         -- タクト
             /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
        FROM   zv_c_u215d                                  -- [作業日報ヘッダ（組立・B・2.7）]
          INNER JOIN 
            ( SELECT ccn
                   , budget_group
                   , zone_cd
                   , rtg_line
                   , hpl
                   , prod_date
                   , item
                   , revision
                   , type_memo
                   , SUM(act_qty02) AS act_qty02
                   /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
                   , SUM(trans_qty01) AS trans_qty01      -- 振替数量01
                   , SUM(trans_qty02) AS trans_qty02      -- 振替数量02
                   , SUM(trans_qty03) AS trans_qty03      -- 振替数量03
                   , SUM(trans_qty04) AS trans_qty04      -- 振替数量04
                   , SUM(trans_qty05) AS trans_qty05      -- 振替数量05
                   /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
              FROM zv_c_u247d                             -- [作業日報完成実績情報（組立・B・2.7）]
              GROUP BY ccn
                     , budget_group
                     , zone_cd
                     , rtg_line
                     , hpl
                     , prod_date
                     , item
                     , revision
                     , type_memo
            ) zv_c_u247d
            ON ( zv_c_u215d.ccn          = zv_c_u247d.ccn
            AND  zv_c_u215d.budget_group = zv_c_u247d.budget_group
            AND  zv_c_u215d.zone_cd      = zv_c_u247d.zone_cd
            AND  zv_c_u215d.rtg_line     = zv_c_u247d.rtg_line
            AND  zv_c_u215d.hpl          = zv_c_u247d.hpl
            AND  zv_c_u215d.prod_date    = zv_c_u247d.prod_date
               )
          --INNER JOIN
          LEFT OUTER JOIN
            ( SELECT ccn
                   , ship_date
                   , budget_group_from
                   , rtg_line_from
                   , operation_from
                   , machine_num
                   , item
                   , revision
                   , SUM(qty) AS qty
              FROM zv_c_u236d                            -- [作業日報出庫指示情報]
              GROUP BY ccn
                     , ship_date
                     , budget_group_from
                     , rtg_line_from
                     , operation_from
                     , machine_num
                     , item
                     , revision
            ) zv_c_u236d
            ON ( zv_c_u247d.ccn          = zv_c_u236d.ccn
            AND  zv_c_u247d.budget_group = zv_c_u236d.budget_group_from
            AND  zv_c_u247d.rtg_line     = zv_c_u236d.rtg_line_from
            AND  zv_c_u247d.prod_date    = zv_c_u236d.ship_date
            AND  zv_c_u247d.item         = zv_c_u236d.item
            AND  zv_c_u247d.revision     = zv_c_u236d.revision
               )
        WHERE  zv_c_u215d.ccn      = p_ccn
        AND    zv_c_u215d.link_flg = c_edit_target
        GROUP BY  zv_c_u247d.ccn
                , zv_c_u247d.budget_group
                , zv_c_u247d.rtg_line
                , zv_c_u247d.prod_date
                , zv_c_u247d.type_memo
                , zv_c_u247d.act_qty02
                , zv_c_u247d.item
                , zv_c_u247d.revision
                , zv_c_u236d.qty
                /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
                , zv_c_u247d.trans_qty01       -- 振替数量01
                , zv_c_u247d.trans_qty02       -- 振替数量02
                , zv_c_u247d.trans_qty03       -- 振替数量03
                , zv_c_u247d.trans_qty04       -- 振替数量04
                , zv_c_u247d.trans_qty05       -- 振替数量05
                , zv_c_u215d.mach_capa         -- タクト
                /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
                
      ) u215
      ON ( e205.ccn          = u215.ccn
      AND  e205.budget_group = u215.budget_group
      AND  e205.line         = u215.rtg_line
      AND  e205.prod_date    = u215.prod_date
      AND  e205.item         = u215.item
      AND  e205.revision     = u215.revision
         )
  WHEN MATCHED THEN
    UPDATE SET
        e205.type_memo      = u215.type_memo                               -- 通称
      , e205.good_qty       = u215.act_qty02                               -- 良品生産数
      , e205.delivery_qty   = u215.qty                                     -- 引渡し数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
      , e205.trans_qty      =   u215.trans_qty01
                              + u215.trans_qty02
                              + u215.trans_qty03
                              + u215.trans_qty04
                              + u215.trans_qty05                           -- 振替数
      , e205.tact           = u215.mach_capa                               -- タクト
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
      , e205.lock_date      = TRUNC(SYSDATE)                               -- タイムスタンプ日付
      , e205.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                -- タイムスタンプ時刻
      , e205.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')   -- データ登録日時
      , e205.update_program = c_program_name                               -- データ登録元プログラム
      , e205.update_id      = c_resource_id                                -- データ登録元リソース
  WHEN NOT MATCHED THEN
    INSERT
      ( ccn                                         -- 会社コード
      , budget_group                                -- 予算単位コード
      , line                                        -- ラインコード
      , prod_date                                   -- 生産日
      , item                                        -- 品目
      , revision                                    -- 版数
      , type_memo                                   -- 通称
      , good_qty                                    -- 良品生産数
      , delivery_qty                                -- 引渡し数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
      , trans_qty                                   -- 振替数
      , tact                                        -- タクト
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
      , lock_date                                   -- タイムスタンプ日付
      , lock_time                                   -- タイムスタンプ時刻
      , insert_dtm                                  -- データ登録日時
      , insert_program                              -- データ登録元プログラム
      , insert_id                                   -- データ登録元リソース
      , update_dtm                                  -- データ更新日時
      , update_program                              -- データ更新元プログラム
      , update_id                                   -- データ更新元リソース
      ) VALUES (
        u215.ccn                                    -- 会社コード
      , u215.budget_group                           -- 予算単位コード
      , u215.rtg_line                               -- ラインコード
      , u215.prod_date                              -- 生産日
      , u215.item                                   -- 品目
      , u215.revision                               -- 版数
      , u215.type_memo                              -- 通称
      , u215.act_qty02                              -- 良品生産数
      , u215.qty                                    -- 引渡し数
      /* 2015-08-20  FW)YONEYAMA  add-start     V1.003 */
      ,   u215.trans_qty01
        + u215.trans_qty02
        + u215.trans_qty03
        + u215.trans_qty04
        + u215.trans_qty05                          -- 振替数
      , u215.mach_capa                              -- タクト
      /* 2015-08-20  FW)YONEYAMA  add-end       V1.003 */
      , TRUNC(SYSDATE)                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
      , c_program_name                              -- データ登録元プログラム
      , c_resource_id                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
      , c_program_name                              -- データ更新元プログラム
      , c_resource_id                               -- データ更新元リソース
    );

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 生産実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0180, c_message_E0180);

    RAISE;

END pr_regist_prod;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績(仕掛品）追加、更新処理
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
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u215d.ccn%type;
  v_bind_link_flg           c_u215d.link_flg%type;

  v_bind_lock_date          c_e206d.lock_date%type;
  v_bind_lock_time          c_e206d.lock_time%type;
  v_bind_insert_dtm         c_e206d.insert_dtm%type;
  v_bind_insert_program     c_e206d.insert_program%type;
  v_bind_insert_id          c_e206d.insert_id%type;
  v_bind_update_dtm         c_e206d.update_dtm%type;
  v_bind_update_program     c_e206d.update_program%type;
  v_bind_update_id          c_e206d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_proc_item';

  -------------------
  -- SQL           --       -- ここで仕掛、材料、工程材料品番紐付け分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u215d
                   WHERE  zv_c_u215d.ccn          = c_e206d.ccn
                   AND    zv_c_u215d.budget_group = c_e206d.budget_group
                   AND    zv_c_u215d.rtg_line     = c_e206d.line
                   AND    zv_c_u215d.prod_date    = c_e206d.prod_date
                   AND    zv_c_u215d.ccn          = p_ccn
                   AND    zv_c_u215d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_x107d_code_key2 )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_lock_date      := TRUNC(SYSDATE);
    v_bind_lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');
    v_bind_insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_insert_program := c_program_name;
    v_bind_insert_id      := c_resource_id;
    v_bind_update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_update_program := c_program_name;
    v_bind_update_id      := c_resource_id;

    v_bind_characters_short3 := rec2.characters_short3;
    v_bind_characters_short4 := rec2.characters_short4;

    -- SQL --
    v_sql1 := ' MERGE INTO c_e206d e206 '                              -- [不良・ロス実績]
           || '   USING  '
           || '     ( SELECT t01.ccn '
           || '            , t01.budget_group '
           || '            , t01.rtg_line '
           || '            , t01.prod_date '
           || '            , t01.item '
           || '            , t01.revision '
           || '            , :v_bind_pos01001 AS small_value '
           || '            , :v_bind_pos01002 AS large_value '
           || '            , SUM(' || rec2.characters_short2 || ') AS out_value '
           || '       FROM   zv_c_u215d '                                  -- [作業日報ヘッダ（組立・B・2.7）]
           || '         INNER JOIN ' || rec2.characters_short1 || ' t01 '
           || '           ON ( zv_c_u215d.ccn          = t01.ccn '
           || '           AND  zv_c_u215d.budget_group = t01.budget_group '
           || '           AND  zv_c_u215d.zone_cd      = t01.zone_cd '
           || '           AND  zv_c_u215d.rtg_line     = t01.rtg_line '
           || '           AND  zv_c_u215d.hpl          = t01.hpl '
           || '           AND  zv_c_u215d.prod_date    = t01.prod_date '
           || '              ) '
           || '        WHERE  zv_c_u215d.ccn      = :v_bind_pos01003 '
           || '        AND    zv_c_u215d.link_flg = :v_bind_pos01004 '

           || '       GROUP BY t01.ccn '
           || '              , t01.budget_group '
           || '              , t01.rtg_line '
           || '              , t01.prod_date '
           || '              , t01.item '
           || '              , t01.revision '
           || '              , :v_bind_pos01005 '
           || '              , :v_bind_pos01006 '

           || '      ) u215 '
           || '      ON ( e206.ccn                  = u215.ccn '
           || '      AND  e206.budget_group         = u215.budget_group '
           || '      AND  e206.line                 = u215.rtg_line '
           || '      AND  e206.prod_date            = u215.prod_date '
           || '      AND  e206.item                 = u215.item '
           || '      AND  e206.revision             = u215.revision '
           || '      AND  e206.good_out_small_class = u215.small_value ' 
           || '         ) ';

    v_sql2 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e206.good_out_small_class = u215.small_value '        -- 良品外小区分。主キーのため更新不要。
           || '        e206.good_out_large_class = u215.large_value '        -- 良品外大区分
           || '      , e206.loss_defect_qty      = e206.loss_defect_qty + u215.out_value '          -- 不良ロス数
           || '      , e206.lock_date            = :v_bind_pos02001 '        -- タイムスタンプ日付
           || '      , e206.lock_time            = :v_bind_pos02002 '        -- タイムスタンプ時刻
           || '      , e206.update_dtm           = :v_bind_pos02003 '        -- データ登録日時
           || '      , e206.update_program       = :v_bind_pos02004 '        -- データ登録元プログラム
           || '      , e206.update_id            = :v_bind_pos02005 ';       -- データ登録元リソース

    v_sql3 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                          -- 会社コード
           || '      , budget_group '                 -- 予算単位コード
           || '      , line '                         -- ラインコード
           || '      , prod_date '                    -- 生産日
           || '      , item '                         -- 品目
           || '      , revision '                     -- 版数
           || '      , good_out_small_class '         -- 良品外小区分
           || '      , good_out_large_class '         -- 良品外大区分
           || '      , loss_defect_qty '              -- 不良ロス数
           || '      , lock_date '                    -- タイムスタンプ日付
           || '      , lock_time '                    -- タイムスタンプ時刻
           || '      , insert_dtm '                   -- データ登録日時
           || '      , insert_program '               -- データ登録元プログラム
           || '      , insert_id '                    -- データ登録元リソース
           || '      , update_dtm '                   -- データ更新日時
           || '      , update_program '               -- データ更新元プログラム
           || '      , update_id '                    -- データ更新元リソース
           || '      ) VALUES ( '
           || '        u215.ccn '                     -- 会社コード
           || '      , u215.budget_group '            -- 予算単位コード
           || '      , u215.rtg_line '                -- ラインコード
           || '      , u215.prod_date '               -- 生産日
           || '      , u215.item '                    -- 品目
           || '      , u215.revision '                -- 版数
           || '      , u215.small_value '             -- 良品外小区分
           || '      , u215.large_value '             -- 良品外大区分
           || '      , u215.out_value '               -- 不良ロス数
           || '      , :v_bind_pos03001 '             -- タイムスタンプ日付
           || '      , :v_bind_pos03002 '             -- タイムスタンプ時刻
           || '      , :v_bind_pos03003 '             -- データ登録日時
           || '      , :v_bind_pos03004 '             -- データ登録元プログラム
           || '      , :v_bind_pos03005 '             -- データ登録元リソース
           || '      , :v_bind_pos03006 '             -- データ更新日時
           || '      , :v_bind_pos03007 '             -- データ更新元プログラム
           || '      , :v_bind_pos03008 '             -- データ更新元リソース
           || '      ) ';

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
       , v_bind_characters_short4
       , v_bind_ccn
       , v_bind_link_flg
       , v_bind_characters_short3
       , v_bind_characters_short4

         -- 02XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 03XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_insert_dtm
       , v_bind_insert_program
       , v_bind_insert_id
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(仕掛品)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_proc_item;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績（材料）追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_material
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_material(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数

  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  v_sql4                VARCHAR2(2000);           -- 動的SQL使用
  v_sql5                VARCHAR2(2000);           -- 動的SQL使用
  v_sql6                VARCHAR2(2000);           -- 動的SQL使用

  v_bind_ccn                c_u215d.ccn%type;
  v_bind_link_flg           c_u215d.link_flg%type;

  v_bind_lock_date          c_e206d.lock_date%type;
  v_bind_lock_time          c_e206d.lock_time%type;
  v_bind_insert_dtm         c_e206d.insert_dtm%type;
  v_bind_insert_program     c_e206d.insert_program%type;
  v_bind_insert_id          c_e206d.insert_id%type;
  v_bind_update_dtm         c_e206d.update_dtm%type;
  v_bind_update_program     c_e206d.update_program%type;
  v_bind_update_id          c_e206d.update_id%type;

  v_bind_characters_short3  c_x107d.characters_short3%type;
  v_bind_characters_short4  c_x107d.characters_short4%type;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_material';

  -------------------
  -- SQL           --
  -------------------
  FOR rec2 IN cur_c_x107d_2ndkey (
      p_ccn
    , c_mas_loc_all
    , c_x107d_code_key3
  )
  LOOP
    -- 初期設定 --
    v_bind_ccn            := p_ccn;
    v_bind_link_flg       := c_edit_target;

    v_bind_lock_date      := TRUNC(SYSDATE);
    v_bind_lock_time      := TO_CHAR(SYSDATE , 'HH24MISS');
    v_bind_insert_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_insert_program := c_program_name;
    v_bind_insert_id      := c_resource_id;
    v_bind_update_dtm     := TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS');
    v_bind_update_program := c_program_name;
    v_bind_update_id      := c_resource_id;

    v_bind_characters_short3 := rec2.characters_short3;
    v_bind_characters_short4 := rec2.characters_short4;

    -- SQL --
    v_sql1 := ' MERGE INTO c_e206d e206 '                              -- [不良・ロス実績]
           || '   USING  '
           || '     ( SELECT t01.ccn '
           || '            , t01.budget_group '
           || '            , t01.rtg_line '
           || '            , t01.prod_date '
           || '            , t01.item '
           || '            , t01.revision '
           || '            , :v_bind_pos01001 AS small_value '
           || '            , :v_bind_pos01002 AS large_value '
           || '            , SUM( ' || rec2.characters_short2 || ' ) AS out_value '
           || '       FROM   zv_c_u215d '                                  -- [作業日報ヘッダ（組立・B・2.7）]
           || '         INNER JOIN ' || rec2.characters_short1 || ' t01 '
           || '           ON ( zv_c_u215d.ccn          = t01.ccn '
           || '           AND  zv_c_u215d.budget_group = t01.budget_group '
           || '           AND  zv_c_u215d.zone_cd      = t01.zone_cd '
           || '           AND  zv_c_u215d.rtg_line     = t01.rtg_line '
           || '           AND  zv_c_u215d.prod_date    = t01.prod_date '
           || '              ) '
           || '        WHERE  zv_c_u215d.ccn      = :v_bind_pos01003 '
           || '        AND    zv_c_u215d.link_flg = :v_bind_pos01004 ';
    v_sql2 := '        GROUP BY t01.ccn '
           || '               , t01.budget_group '
           || '               , t01.rtg_line '
           || '               , t01.prod_date '
           || '               , t01.item '
           || '               , t01.revision '
           || '               , :v_bind_pos02001 '
           || '               , :v_bind_pos02002 '
           || '     ) u215 ';

    v_sql3 := '      ON ( e206.ccn                  = u215.ccn '
           || '      AND  e206.budget_group         = u215.budget_group '
           || '      AND  e206.line                 = u215.rtg_line '
           || '      AND  e206.prod_date            = u215.prod_date '
           || '      AND  e206.item                 = u215.item '
           || '      AND  e206.revision             = u215.revision '
           || '      AND  e206.good_out_small_class = u215.small_value ' 
           || '         ) ';

    v_sql4 := '  WHEN MATCHED THEN '
           || '    UPDATE SET '
--         || '        e206.good_out_small_class = u215.small_value '        -- 良品外小区分。主キーのため更新不要。
           || '        e206.good_out_large_class = u215.large_value '        -- 良品外大区分
           || '      , e206.loss_defect_qty      = e206.loss_defect_qty + u215.out_value '          -- 不良ロス数
           || '      , e206.lock_date            = :v_bind_pos03001 '        -- タイムスタンプ日付
           || '      , e206.lock_time            = :v_bind_pos03002 '        -- タイムスタンプ時刻
           || '      , e206.update_dtm           = :v_bind_pos03003 '        -- データ登録日時
           || '      , e206.update_program       = :v_bind_pos03004 '        -- データ登録元プログラム
           || '      , e206.update_id            = :v_bind_pos03005 ';       -- データ登録元リソース

    v_sql5 := '  WHEN NOT MATCHED THEN '
           || '    INSERT '
           || '      ( ccn '                          -- 会社コード
           || '      , budget_group '                 -- 予算単位コード
           || '      , line '                         -- ラインコード
           || '      , prod_date '                    -- 生産日
           || '      , item '                         -- 品目
           || '      , revision '                     -- 版数
           || '      , good_out_small_class '         -- 良品外小区分
           || '      , good_out_large_class '         -- 良品外大区分
           || '      , loss_defect_qty '              -- 不良ロス数
           || '      , lock_date '                    -- タイムスタンプ日付
           || '      , lock_time '                    -- タイムスタンプ時刻
           || '      , insert_dtm '                   -- データ登録日時
           || '      , insert_program '               -- データ登録元プログラム
           || '      , insert_id '                    -- データ登録元リソース
           || '      , update_dtm '                   -- データ更新日時
           || '      , update_program '               -- データ更新元プログラム
           || '      , update_id ';                   -- データ更新元リソース
    v_sql6 := '      ) VALUES ( '
           || '        u215.ccn '                     -- 会社コード
           || '      , u215.budget_group '            -- 予算単位コード
           || '      , u215.rtg_line '                -- ラインコード
           || '      , u215.prod_date '               -- 生産日
           || '      , u215.item '                    -- 品目
           || '      , u215.revision '                -- 版数
           || '      , u215.small_value '             -- 良品外小区分
           || '      , u215.large_value '             -- 良品外大区分
           || '      , u215.out_value '               -- 不良ロス数
           || '      , :v_bind_pos06001 '             -- タイムスタンプ日付
           || '      , :v_bind_pos06002 '             -- タイムスタンプ時刻
           || '      , :v_bind_pos06003 '             -- データ登録日時
           || '      , :v_bind_pos06004 '             -- データ登録元プログラム
           || '      , :v_bind_pos06005 '             -- データ登録元リソース
           || '      , :v_bind_pos06006 '             -- データ更新日時
           || '      , :v_bind_pos06007 '             -- データ更新元プログラム
           || '      , :v_bind_pos06008 '             -- データ更新元リソース
           || '      ) ';

/*
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql1);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql2);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql3);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql4);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql5);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, v_sql6);
*/

    EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5 || v_sql6
      USING 
         -- 01XXXグループ
         v_bind_characters_short3
       , v_bind_characters_short4
       , v_bind_ccn
       , v_bind_link_flg

         -- 02XXXグループ
       , v_bind_characters_short3
       , v_bind_characters_short4

         -- 03XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id

         -- 06XXXグループ
       , v_bind_lock_date
       , v_bind_lock_time
       , v_bind_insert_dtm
       , v_bind_insert_program
       , v_bind_insert_id
       , v_bind_update_dtm
       , v_bind_update_program
       , v_bind_update_id
       ;

    v_add_count:=  v_add_count + SQL%ROWCOUNT;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(材料)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_material;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 不良・ロス実績追加、更新（工程材料品番紐付けあり・なし）処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[不良・ロス実績]に追加、更新する。
  名前   : pr_regist_bad_loss_truefalse
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_regist_bad_loss_truefalse(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_add_count           NUMBER(10) := 0;          -- 追加件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_bad_loss_truefalse';

  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e206d e206                               -- [不良・ロス実績]
    USING  
      ( SELECT t01.ccn
             , t01.budget_group
             , t01.rtg_line
             , t01.prod_date
             --, MIN( t01.item_type_seq ) -- 品種順序（品種毎の合計は行わない / 工程材料品番紐付け情報と結合して取得する為に取得）
             , t01.function_            -- 工程コード
             , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END ) AS item
             , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END ) AS revision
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
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function01 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty01) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function02 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty02) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function03 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty03) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function04 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty04) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function05 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty05) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function06 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty06) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function07 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty07) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function08 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty08) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function09 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty09) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function10 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty10) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function11 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty11) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function12 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty12) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function13 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty13) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function14 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty14) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
               
               UNION
               
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function15 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty15) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             /* >> 2014-11-14  FW)YONEYAMA  mod-start     V1.002 */
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function16 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty16) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function17 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty17) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function18 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty18) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function19 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty19) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function20 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty20) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function21 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty21) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function22 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty22) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function23 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty23) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function24 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty24) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             
             UNION
             
                      SELECT u215d.ccn, u215d.budget_group, u215d.zone_cd, u215d.rtg_line, u215d.hpl, u215d.prod_date, u247d.item_type_seq, u247d.item, u247d.revision, u215d.function25 AS function_ , u247d.function_defect_qty
                        FROM zv_c_u215d u215d
                          INNER JOIN (
                            SELECT 
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                              , SUM(zv_c_u247d.function_defect_qty25) AS function_defect_qty
                            FROM
                              zv_c_u247d 
                            GROUP BY
                                zv_c_u247d.ccn
                              , zv_c_u247d.budget_group
                              , zv_c_u247d.zone_cd
                              , zv_c_u247d.rtg_line
                              , zv_c_u247d.hpl
                              , zv_c_u247d.prod_date
                              , zv_c_u247d.item_type_seq
                              , zv_c_u247d.item
                              , zv_c_u247d.revision
                          ) u247d 
                          ON (
                                u215d.ccn          = u247d.ccn
                            AND u215d.budget_group = u247d.budget_group
                            AND u215d.zone_cd      = u247d.zone_cd
                            AND u215d.rtg_line     = u247d.rtg_line
                            AND u215d.hpl          = u247d.hpl
                            AND u215d.prod_date    = u247d.prod_date
                          )
                        WHERE
                              u215d.ccn      = p_ccn
                          AND u215d.link_flg = c_edit_target
             /* << 2014-11-14  FW)YONEYAMA  mod-end       V1.002 */
             
             ) t01  -- 工程コード別不良数量の取得結果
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
                               FROM c_e211d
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
               --AND  TO_CHAR( t01.item_type_seq ) = e211.hpl     -- 品種順序（工程材料品番紐付け情報はHPLに品種順序が入る)
               AND  t01.function_    = e211.function_
               AND  t01.item         = e211.proc_item
               AND  t01.revision     = e211.proc_revision
             )
             LEFT OUTER JOIN item_ccn                                -- [品目マスタ]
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
          , ( CASE WHEN e211.ccn IS NULL THEN t01.item     ELSE e211.item     END )
          , ( CASE WHEN e211.ccn IS NULL THEN t01.revision ELSE e211.revision END )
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
      --e206.good_out_small_class = main.small_value                             -- 良品外小区分。主キーのため更新不要。
        e206.good_out_large_class = main.large_value                             -- 良品外大区分
      --, e206.loss_defect_qty      = main.function_defect_qty                     -- 不良ロス数
      , e206.loss_defect_qty      = CASE WHEN main.to_buy_scalar IS NULL         -- 不良ロス数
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
      --, main.function_defect_qty                    -- 不良ロス数
      , CASE WHEN main.to_buy_scalar IS NULL         -- 不良ロス数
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

  v_add_count := SQL%ROWCOUNT;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績(工程材料品番紐付けあり・なし)[C_E206D]追加・更新：' || TO_CHAR( v_add_count ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 不良・ロス実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0181, c_message_E0181);

    RAISE;

END pr_regist_bad_loss_truefalse;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 後続バッチ処理の呼び出し処理
  概要   : 反映処理中（連携フラグ＝"2"）の予算単位コードをパラメタとして、後続バッチを呼び出す。
  名前   : pr_budget_batchs
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_budget_batchs(
    p_jobcode           IN  VARCHAR2
  , p_execute_datetime  IN  VARCHAR2
  , p_log_directory     IN  VARCHAR2
  , p_ccn               IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシージャ名
  v_sel_count         NUMBER(10) := 0;          -- 処理件数
  v_ret               NUMBER(3);                -- 処理結果コード
  bat_ret_ng          EXCEPTION;                -- ユーザ定義例外
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_budget_batchs';


  -- 予算単位コード集約してループ
  FOR rec IN cur_budget_group ( p_ccn )
  LOOP
  
    -- 処理件数
    v_sel_count := v_sel_count + 1;

    -- 材料消費
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '材料消費を呼ぶ');
    v_ret:= C_E0332Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_execute_datetime, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 出庫指示
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '出庫指示を呼ぶ');
    v_ret:= C_E0331Q.FN_MAIN( p_ccn, p_execute_datetime, rec.budget_group);  --p_jobcode, p_log_directory,
    IF v_ret = c_ret_code_error THEN
      RAISE  bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（材料）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（材料）を呼ぶ');
    v_ret:= C_E0506Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

    -- 収支表テーブル作成（仕掛品）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品）を呼ぶ');
    v_ret:= C_E0507Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group); --p_jobcode, p_execute_datetime, p_log_directory, 
    IF v_ret = c_ret_code_error THEN
      RAISE bat_ret_ng;
    END IF;

  END LOOP;
  
    g_buffer := '予算単位コード：' || TO_CHAR( v_sel_count) || '件処理しました';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    -- 実行中プロシージャ名を復元
    g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- バッチ呼び出しエラー
    g_buffer := 'エラーレコード：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
 --   g_buffer := '会社コード：' || rec.budget_group;
 --   C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_budget_batchs;


END C_E0315Q;
/
