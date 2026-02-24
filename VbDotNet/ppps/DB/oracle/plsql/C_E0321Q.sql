CREATE OR REPLACE PACKAGE GLOVIA.C_E0321Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 日報テーブル反映（充放電・C・2.7）バッチ
  概要   : 
  名前   : C_E0321Q
  履歴   :
    2014-03-25  FW)SAKUMA    新規作成  V1.001
    2014-11-25  FW)YONEYAMA  更新      V1.002
         ・仕様確定に伴う修正
    2015-02-02  FW)YONEYAMA  更新      V1.003
         ・不要になった工程コードを削除
         ・ラインコードを正規テーブルに登録する処理を追加（暫定）
    2015-03-16  FW)YONEYAMA  更新      V1.004
         ・８セル間溶接【ｾﾙ】・１２セル間溶接【ｾﾙ】の場合、
           充放電工程別生産実績の良品生産数を0にする処理に修正
    2015-04-08  FW)YONEYAMA  更新      V1.005
         ・作業日報ヘッダの複数品種対応（重複レコードを除く処理に変更 / 暫定対応）
         ・設備稼働実績・勤務時間実績をライン毎で合計する処理に変更
    2015-04-21  FW)YONEYAMA  更新      V1.006
         ・作業日報ヘッダ(充放電・2.7)と作業日報完成実績情報(充放電・2.7)の
           結合条件に品種タイプを追加
    2015-05-22  FW)YONEYAMA  更新      V1.007
         ・作業日報不良材料情報（充放電・2.7）に品種タイプが追加された為、
           不良・ロス実績（材料）追加、更新処理の日報ヘッダとの結合条件を修正
    2015-08-21  FW)YONEYAMA  更新      V1.008
         ・日報承認テーブルの反映処理を追加
         ・充放電生産実績テーブルの反映処理にタクトを追加
    2015-09-25  FW)YONEYAMA  更新      V1.009
         ・ログの出力単位を１日単位に変更
    2015-10-21  FW)YONEYAMA  更新      V1.010
         ・設備稼働実績追加、更新処理と生産実績と不良ロス実績(仕掛品)追加、更新処理
           のSQLチューニング
*******************************************************************************/

  -- 日報テーブル反映処理
  FUNCTION fn_E0321q_main(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
  ) RETURN NUMBER;

  -- 実行中プロシジャ名
  g_active_proc         CHAR(30);

END C_E0321Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0321Q AS


  ----------------------------
  -- グローバル定数定義
  ----------------------------
  --共通
  c_program_name             CONSTANT VARCHAR2(8) := 'C_E0321Q';
  c_resource_id              CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                  CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start          CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end     CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end      CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr         CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg        CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  c_ret_code_ok              CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error           CONSTANT NUMBER(3)   := 100;      -- 異常終了

  -- メッセージ一覧のID番号と内容
  c_messageid_E0176          CONSTANT VARCHAR2(10)  := 'E0176';  
  c_message_E0176            CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の登録でエラーが発生しました。';
  c_messageid_E0178          CONSTANT VARCHAR2(10)  := 'E0178';  
  c_message_E0178            CONSTANT VARCHAR2(100) := '設備稼働実績[C_E203D]の登録でエラーが発生しました。';
  c_messageid_E0179          CONSTANT VARCHAR2(10)  := 'E0179';  
  c_message_E0179            CONSTANT VARCHAR2(100) := '勤務時間実績[C_E204D]の登録でエラーが発生しました。';
  c_messageid_E0180          CONSTANT VARCHAR2(10)  := 'E0180';  
  c_message_E0180            CONSTANT VARCHAR2(100) := '生産実績[C_E205D]の登録でエラーが発生しました。';
  c_messageid_E0181          CONSTANT VARCHAR2(10)  := 'E0181';  
  c_message_E0181            CONSTANT VARCHAR2(100) := '不良・ロス実績[C_E206D]の登録でエラーが発生しました。';
  c_messageid_E0184          CONSTANT VARCHAR2(10)  := 'E0184';  
  c_message_E0184            CONSTANT VARCHAR2(100) := '充放電工程別生産実績[C_E225D]の登録でエラーが発生しました。';
  c_messageid_E0209          CONSTANT VARCHAR2(10)  := 'E0209';  
  c_message_E0209            CONSTANT VARCHAR2(100) := '日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。';
  /* 2014-11-25  FW)YONEYAMA  add-start     V1.002 */
  c_messageid_E0188          CONSTANT VARCHAR2(5)   := 'E0188';
  c_message_E0188            CONSTANT VARCHAR2(100) := 'peve入出庫履歴[C_C206D]の登録でエラーが発生しました。';
  /* 2014-11-25  FW)YONEYAMA  add-end       V1.002 */
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
  c_messageid_E0282          CONSTANT VARCHAR2(10)  := 'E0282';  
  c_message_E0282            CONSTANT VARCHAR2(100) := '日報承認[C_E202D]の登録でエラーが発生しました。';
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */

  c_glovia_null_string       CONSTANT VARCHAR2(1) := ' ';              -- 空値
  c_glovia_null_number       CONSTANT NUMBER(1)   := 0;

  c_no_link                  CONSTANT VARCHAR2(1) := '0';              -- 連携対象外
  c_link_target              CONSTANT VARCHAR2(1) := '1';              -- 連携対象
  c_edit_target              CONSTANT VARCHAR2(1) := '2';              -- 反映処理中

  /* 2014-11-25  FW)YONEYAMA  del-start     V1.002 */
  --c_8tape                    CONSTANT VARCHAR2(4) := '8TPA';
  --c_12tape                   CONSTANT VARCHAR2(4) := '12TA';
  /* 2014-11-25  FW)YONEYAMA  del-end       V1.002 */
  /* 2014-11-25  FW)YONEYAMA  add-start     V1.002 */
  -- 工程コード
  c_fnc_code1                CONSTANT VARCHAR2(4)  := 'TPEP';          -- 工程コード：テープ貼り
  /* 2015-02-02  FW)YONEYAMA  del-start     V1.003 */
  --c_fnc_code2                CONSTANT VARCHAR2(4)  := 'SWLD';          -- 工程コード：セル間溶接 
  /* 2015-02-02  FW)YONEYAMA  del-end       V1.003 */
  c_fnc_code3                CONSTANT VARCHAR2(4)  := 'BSTK';          -- 工程コード：造り溜め在庫
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
  c_fnc_code4                CONSTANT VARCHAR2(4)  := 'LCHG';          -- 工程コード：コバルト
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
  
  -- 内部工程コード
  c_in_fnc_code1             CONSTANT VARCHAR2(4)  := '8WDM';          -- 内部工程コード：8ｾﾙ間【M】
  c_in_fnc_code2             CONSTANT VARCHAR2(4)  := '12WM';          -- 内部工程コード：12ｾﾙ間【M】
  c_in_fnc_code3             CONSTANT VARCHAR2(4)  := '8WLD';          -- 内部工程コード：8ｾﾙ間【ｾﾙ】
  c_in_fnc_code4             CONSTANT VARCHAR2(4)  := '12WD';          -- 内部工程コード：12ｾﾙ間【ｾﾙ】
  c_in_fnc_code5             CONSTANT VARCHAR2(4)  := '8TPA';          -- 内部工程コード：NP27 8テープ(+)
  c_in_fnc_code6             CONSTANT VARCHAR2(4)  := '8TPB';          -- 内部工程コード：NP27 8テープ(-)
  
  -- 汎用マスタの固定値
  c_mas_loc_all              CONSTANT VARCHAR2(3)  := 'ALL';           -- 汎用マスタのマスタロケーション指定用
  c_code_key1                CONSTANT VARCHAR2(30) := 'C_U250D_D-2.7_TIME_CLASS';     -- 充放電Ｃ2.7 時間小区分コード取得用
  c_code_key2                CONSTANT VARCHAR2(30) := 'C_U258D_D-2.7_GOOD_OUT_CLASS'; -- 充放電Ｃ2.7 良品外区分コード（材料）取得用
  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
  c_code_key3                CONSTANT VARCHAR2(30) := 'DAILY_REPORT_TIGHTENED_CLASS'; -- 日報承認コードを取得するためのキー
  c_zone_num_change_code     CONSTANT VARCHAR2(6)  := 'U01001';                       -- 日報コードの取得キー
  c_codekey1_zone_c          CONSTANT VARCHAR2(30) := 'ZONE_C';                       -- 汎用マスタ用  コードキー１(Ｃゾーン)
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
  
  -- 理由コード
  c_reason_item_in           CONSTANT VARCHAR2(4)  := 'I104';          -- 品番振替(入庫)
  c_reason_item_out          CONSTANT VARCHAR2(4)  := 'I204';          -- 品番振替(出庫)
  
  -- 入出庫コード
  c_in_out_code_in           CONSTANT VARCHAR2(4)  := '1';             -- 入庫
  c_in_out_code_out          CONSTANT VARCHAR2(4)  := '4';             -- 出庫
  
  -- その他固定値
  c_flg_y                    CONSTANT VARCHAR2(1)  := 'Y';             -- 固定値："Y"
  c_good_out_small_fnc_make  CONSTANT VARCHAR2(4)  := '9100';          -- 良品外小区分：工程_不良(仕掛品)
  c_good_out_small_fnc_mate  CONSTANT VARCHAR2(4)  := '9000';          -- 良品外小区分：工程_不良(材料)
  c_good_out_small_fnc_make2 CONSTANT VARCHAR2(4)  := '9150';          -- 良品外小区分：工程_品質確認ロス(仕掛品)
  c_good_out_small_fnc_mate2 CONSTANT VARCHAR2(4)  := '9050';          -- 良品外小区分：工程_品質確認ロス(材料)
  c_good_out_large_mate2     CONSTANT VARCHAR2(2)  := '01';            -- 良品外大区分：材料_工程抜取ロス
  c_good_out_large_mate      CONSTANT VARCHAR2(2)  := '03';            -- 良品外大区分：材料_不良
  c_good_out_large_make2     CONSTANT VARCHAR2(2)  := '04';            -- 良品外大区分：仕掛_品質確認ロス
  c_good_out_large_make      CONSTANT VARCHAR2(2)  := '06';            -- 良品外大区分：仕掛_不良
  c_num_type1                CONSTANT VARCHAR2(7)  := 'E_ISSUE';       -- 番号種別：品番振替（出庫）peve入出庫履歴No取得用
  c_num_type2                CONSTANT VARCHAR2(9)  := 'E_RECEIPT';     -- 番号種別：品番振替（入庫）peve入出庫履歴No取得用
  /* 2014-11-25  FW)YONEYAMA  add-end       V1.002 */
  /* 2015-02-02  FW)YONEYAMA  add-start     V1.003 */
  c_line                     CONSTANT VARCHAR2(3)  := '011';           -- Ｃゾーンのラインコード（暫定対応用)
  /* 2015-02-02  FW)YONEYAMA  add-end       V1.003 */

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 日報反映処理中になっている予算単位コードを取得するカーソル
  CURSOR cur_budget_group(
      x_ccn         VARCHAR2
  )
  IS
    SELECT
      repo.budget_group
    FROM
      zv_c_u250d repo
    WHERE
          repo.ccn        = x_ccn
      AND repo.link_flg   = c_edit_target
    GROUP BY
      repo.budget_group
    ;

  -- 汎用マスタの設定値を取得するカーソル（時間小区分・良品外小区分)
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
      c_x107d x107d
    WHERE
          x107d.ccn       = x_ccn
      AND x107d.mas_loc   = x_mas_loc
      AND x107d.code_key1 = x_code_key1
      AND x107d.characters_short3 <> c_glovia_null_string
    ORDER BY
      code_key2
    ;

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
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
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */

  /* 2014-11-26  FW)YONEYAMA  add-start     V1.002 */
  -- 2.7Lに転用したデータの取得するカーソル(peve入出庫履歴作成用)
  CURSOR cur_peve_add_data(
      x_ccn         VARCHAR2
  )
  IS
     SELECT
          res.ccn           -- 会社コード
        , res.budget_group  -- 予算単位コード
        , res.prod_date     -- 生産日
        , res.item_type     -- 品目種別
        , res.item          -- 品目
        , res.revision      -- 版数
        , res.in_out_qty09  -- 入出庫数09(転用数)
        , x113d.mas_loc     -- マスタLOC
        , item_c.stock_um         AS stock_um      -- 在庫単位
        , item_c.buy_um           AS buy_um        -- 購買単位
        , CASE WHEN item_c.stock_um = item_c.buy_um
            THEN
              1
            ELSE
              CASE WHEN um_itm.um_itm_scalar IS NULL
                THEN
                  NVL( um_gen.um_scalar, 0 )       -- [品目単位換算マスタ]が取得できなかった
                ELSE
                  um_itm.um_itm_scalar             -- [品目単位換算マスタ]が取得できた
              END
          END AS scalar     -- 単位換算値
      FROM
        zv_c_u251d res
        /* 2015-04-21  FW)YONEYAMA  update-start  V1.006 */
        --INNER JOIN zv_c_u250d repo
        --   ON repo.ccn          = res.ccn
        --  AND repo.budget_group = res.budget_group
        --  AND repo.prod_date    = res.prod_date
        INNER JOIN
          ( SELECT DISTINCT
                a.ccn
              , a.budget_group
              , a.prod_date
            FROM
              zv_c_u250d a
            WHERE
                  a.ccn      = x_ccn
              AND a.link_flg = c_edit_target
        ) repo
           ON repo.ccn          = res.ccn
          AND repo.budget_group = res.budget_group
          AND repo.prod_date    = res.prod_date
        /* 2015-04-21  FW)YONEYAMA  update-end    V1.006 */
        INNER JOIN c_x113d x113d                       -- [予算単位マスタ]
           ON x113d.ccn          = res.ccn
          AND x113d.budget_group = res.budget_group
        LEFT OUTER JOIN item_ccn item_c                -- [品目マスタ]
           ON item_c.ccn        = res.ccn
          AND item_c.item       = res.item
          AND item_c.revision   = res.revision
        LEFT OUTER JOIN um_itm_s um_itm                -- [品目単位換算マスタ]
           ON um_itm.item       = item_c.item
          AND um_itm.revision   = item_c.revision
          AND um_itm.um_itm_in  = item_c.buy_um
          AND um_itm.um_itm_out = item_c.stock_um
        LEFT OUTER JOIN um_gen_s um_gen                -- [一般単位換算マスタ]
           ON um_gen.um_in      = item_c.buy_um
          AND um_gen.um_out     = item_c.stock_um
      WHERE
        /* 2015-04-21  FW)YONEYAMA  update-start  V1.006 */
        --    repo.ccn       = x_ccn 
        --AND repo.link_flg  = c_edit_target
        --AND res.in_out_qty09 <> 0
          res.in_out_qty09 <> 0
        /* 2015-04-21  FW)YONEYAMA  update-end    V1.006 */
      ;
  /* 2014-11-26  FW)YONEYAMA  add-end       V1.002 */

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_buffer          VARCHAR2(1024);          -- 作業領域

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

  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
  -- 日報承認追加、更新処理
  PROCEDURE pr_regist_daily_tightened(
      p_ccn         IN  VARCHAR2
    );
  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */

  -- 日報ヘッダ追加、更新処理
  PROCEDURE pr_add_e201d(
      p_ccn         IN  VARCHAR2
    );

  -- 設備稼働実績追加、更新処理
  PROCEDURE pr_add_e203d(
      p_ccn         IN  VARCHAR2
    );

  -- 勤務時間実績追加、更新処理
  PROCEDURE pr_add_e204d(
      p_ccn         IN  VARCHAR2
    );    

  -- 生産実績情報追加、更新処理
  PROCEDURE pr_add_e205d(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（仕掛品）追加、更新処理
  PROCEDURE pr_add_e206d_type1(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・ロス実績（材料）追加、更新処理
  PROCEDURE pr_add_e206d_type2(
      p_ccn         IN  VARCHAR2
    );

  -- 不良・生産実績（充放電）追加、更新処理
  PROCEDURE pr_add_e225d(
      p_ccn         IN  VARCHAR2
    );

  /* 2014-11-21  FW)YONEYAMA  add-start     V1.002 */
  -- 2.7L転用履歴作成処理
  PROCEDURE pr_add_divert_data(
      p_ccn         IN  VARCHAR2
    );
  
  -- peve入出庫履歴削除処理
  PROCEDURE pr_delete_c206d(
      p_ccn         IN  VARCHAR2
    );

  -- peve入出庫履歴追加処理
  PROCEDURE pr_regist_c206d(
      p_c206d       IN  c_c206d%ROWTYPE
    );
  /* 2014-11-21  FW)YONEYAMA  add-end       V1.002 */

  -- 後続バッチ処理の呼び出し処理
  PROCEDURE pr_budget_batchs(
      p_jobcode           IN  VARCHAR2
    , p_execute_datetime  IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    );

  -- 正規テーブルへの反映済み更新処理
  PROCEDURE pr_regist_target20(
      p_ccn         IN  VARCHAR2
    );


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報正規テーブル反映(組立‐B‐1.X）
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : fn_E0321q_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  実行日時 (YYYYMMDDHH24MISS)
    p_log_directory    : IN  ログディレクトリ
    p_ccn              : IN  会社コード
*******************************************************************************/
FUNCTION fn_E0321q_main(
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
  g_active_proc := 'fn_E0321q_main';
  
  -- 開始ログを出力
  v_log_file_name := p_execute_datetime || '_' || c_program_name || '_' || p_jobcode || c_log_ext;

  /* 2015-09-25  FW)YONEYAMA  update-start  V1.009 */
  --C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
  /* 2015-09-25  FW)YONEYAMA  update-end    V1.009 */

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
    -- 正常終了（ログ出力・コミット）
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
    COMMIT;
  ELSE
    -- 異常終了（ログ出力・ロールバック）
    c_x9141q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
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

END fn_E0321q_main;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 主処理
  概要   : 連携フラグ：連携対象→反映処理中→（処理）→連携対象外 
  名前   : fn_main
  戻り値 : 処理結果コード（正常時: 0、異常時: 100）
--------------------------------------------------------------------------------
  パラメタ一覧
    p_jobcode          : IN  ジョブコード
    p_execute_datetime : IN  バッチ起動年月日
    p_log_directory    : IN  ログファイルディレクトリ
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
    
    /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
    -- 日報承認追加、更新処理
    pr_regist_daily_tightened( p_ccn );
    /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
    
    -- 日報ヘッダ追加、更新処理
    pr_add_e201d( p_ccn );
    
    -- 設備稼働実績追加、更新処理
    pr_add_e203d( p_ccn );
    
    -- 勤務時間実績追加、更新処理
    pr_add_e204d( p_ccn );
    
    -- 生産実績追加、更新処理
    pr_add_e205d( p_ccn );
    
    -- 不良・ロス実績(仕掛品）追加、更新処理
    pr_add_e206d_type1( p_ccn );
    
    -- 不良・ロス実績（材料）追加、更新処理
    pr_add_e206d_type2( p_ccn );
    
    -- 不良・生産実績（充放電）追加、更新処理
    pr_add_e225d( p_ccn );
    
    -- 2.7L転用履歴作成処理
    pr_add_divert_data( p_ccn );
    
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
  概要   : 日報ヘッダの連携フラグを 連携対象から反映中に更新（c_link_target →  c_edit_target ）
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
  g_active_proc      := 'fn_regist_target12';

  -- 日報反映フラグ更新（ 連携対象 → 反映中 )
  UPDATE
    zv_c_u250d head
  SET
      head.link_flg       = c_edit_target
    , head.lock_date      = TRUNC(SYSDATE)
    , head.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , head.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , head.update_program = c_program_name
    , head.update_id      = c_resource_id
  WHERE
        head.link_flg = c_link_target
    AND head.ccn      = p_ccn
  ;

  v_rec_num := SQL%ROWCOUNT;
  g_buffer := '連携フラグ更新(1 → 2)：' || TO_CHAR( v_rec_num) || '件';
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


/* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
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
  v_sql5                VARCHAR2(1000);           -- 動的SQL使用
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_daily_tightened';
  
  v_count:= 0;
  
  DELETE
  FROM
    c_e202d  a
  WHERE
    (   a.ccn
      , a.budget_group
      , a.prod_date
    ) IN
    ( SELECT DISTINCT
          b.ccn
        , b.budget_group
        , b.prod_date
      FROM
        zv_c_u250d  b      -- [作業日報ヘッダ(充放電・2.7)]
      WHERE
           b.ccn      = p_ccn
       AND b.link_flg = c_edit_target
    )
  ;

  -- 処理結果ログ出力
  g_buffer := '日報承認[C_E202D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  FOR rec IN cur_c_x107d_2ndkey_2 ( p_ccn, c_mas_loc_all, c_code_key3 )
  LOOP
    v_sql1:= 'MERGE INTO c_e202d  a'
          || '  USING '
          || '    ( SELECT '
          || '          b.ccn '                  -- 会社コード
          || '        , b.budget_group '         -- 予算単位コード
          || '        , b.prod_date '            -- 生産日
          || '        , b.' || rec.characters_short1 || '    AS appr_cd '              -- 承認者
          || '        , NVL( c.div_dtl_no, ''' || c_glovia_null_string || ''' )    AS daily_report_cd '  -- 日報コード
          || '        , ''' || rec.characters_short2 ||  ''' AS tightened_class '      -- 承認区分
          || '      FROM '
          || '        zv_c_u250d  b '        -- [作業日報ヘッダ(充放電・2.7)]
          ||  '        LEFT OUTER JOIN '
          || '          c_a120d  c '         -- [区分明細マスタ]
          || '          ON '
          || '                c.ccn         = b.ccn '                                   -- 会社コード
          || '            AND c.div_no      = ''' || c_zone_num_change_code || ''''     -- 区分コード
          || '            AND c.free_alpha8 = b.item_type ';                            -- 自由英字8(品種タイプ)
   v_sql2:= '      WHERE '
          || '          (    b.ccn '
          || '             , b.budget_group '
          || '             , b.prod_date '
          || '          ) IN '
          || '         ( SELECT DISTINCT '
          || '               c.ccn '
          || '             , c.budget_group '
          || '             , c.prod_date '
          || '           FROM '
          || '             zv_c_u250d  c '    -- [作業日報ヘッダ(充放電・2.7)]
          || '           WHERE '
          || '                c.ccn      = ''' || p_ccn || ''''
          || '            AND c.link_flg = ''' || c_edit_target || ''''
          || '         ) '
          || '        AND  NVL( b.' || rec.characters_short1 || ' , ''' || c_glovia_null_string || ''' ) <> ''' || c_glovia_null_string || ''''  -- 承認者が空白のレコードは取得しない
          || '        AND  c.free_alpha2 = ( SELECT  code_key2 '                     -- 自由英字2(ゾーンコード)
          || '                                 FROM  c_x107d '
          || '                                WHERE  ccn       = ''' || p_ccn || ''''
          || '                                  AND  mas_loc   = ''' || c_mas_loc_all || ''''
          || '                                  AND  code_key1 = ''' || c_codekey1_zone_c || ''''
          || '                             ) '
          || '  ) work ';
   v_sql3 := '    ON ( '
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
   v_sql4 := '  WHEN NOT MATCHED THEN'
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
   v_sql5 := '    VALUES ( '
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
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql5 : ' || v_sql5 );
      --debug*/
      
      EXECUTE IMMEDIATE v_sql1 || v_sql2 || v_sql3 || v_sql4 || v_sql5;
      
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
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'sql5 : ' || v_sql5 );

    RAISE;

END pr_regist_daily_tightened;
/* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 日報ヘッダ（正規）へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、日報ヘッダ（正規）へ反映
  名前   : pr_add_e201d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e201d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_e201d';

  -- 日報ヘッダ[C_E201D]へ追加または更新
  MERGE INTO c_e201d e201
    USING (
      /* 2015-04-08  FW)YONEYAMA  update-start  V1.005 */
      -- SELECT
      SELECT DISTINCT             -- 会社コード・予算単位コード・生産日以外は転送しない為、複数品種で入力された場合は重複を除く処理としている
      /* 2015-04-08  FW)YONEYAMA  update-end    V1.005 */
          repo.ccn
        , repo.budget_group
        , repo.prod_date
      FROM
        zv_c_u250d repo
      WHERE
            repo.ccn      = p_ccn
        AND repo.link_flg = c_edit_target
    ) u250
    ON (
          e201.ccn          = u250.ccn
      AND e201.budget_group = u250.budget_group
      AND e201.prod_date    = u250.prod_date
      /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
      --AND e201.line         = c_glovia_null_string
      AND e201.line         = c_line
      /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
    )
  WHEN MATCHED THEN
    UPDATE SET
        e201.lock_date      = TRUNC(SYSDATE)
      , e201.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
      , e201.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , e201.update_program = c_program_name
      , e201.update_id      = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
        e201.ccn
      , e201.budget_group
      , e201.line
      , e201.prod_date
      , e201.lock_date
      , e201.lock_time
      , e201.update_dtm
      , e201.update_program
      , e201.update_id
      , e201.insert_dtm
      , e201.insert_program
      , e201.insert_id
      )
    VALUES (
        u250.ccn
      , u250.budget_group
      /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
      --, c_glovia_null_string
      , c_line
      /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
      , u250.prod_date
      , TRUNC(SYSDATE)
      , TO_CHAR(SYSDATE , 'HH24MISS')
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , c_program_name
      , c_resource_id
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , c_program_name
      , c_resource_id
    );

  g_buffer := '日報ヘッダ[C_E201D]へ追加(更新)件数：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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

END pr_add_e201d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 設備稼働実績へ追加または更新
  概要   : 処理対象取得（ヘッダ）で取得したデータを、設備稼働実績へ反映
  名前   : pr_add_e203d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e203d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql               VARCHAR2(2000);           -- 動的SQL使用
  v_sql2              VARCHAR2(2000);           -- 動的SQL使用
  /* 2014-11-21  FW)YONEYAMA  del-start     V1.002 */
  --v_mas_loc           CHAR(3);                  -- マスタロケーション
  --v_code_key1         VARCHAR2(30);              -- コードキー１
  /* 2014-11-21  FW)YONEYAMA  del-end       V1.002 */
  v_count             NUMBER(10);               -- 件数カウント
BEGIN

  /*debug 
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'pr_add_e203d');
  --   debug*/
  v_count:=0;
   
  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e203d';
  

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e203d
  /* 2015-10-23  FW)YONEYAMA  update-start  V1.010 */
  -- WHERE  EXISTS ( SELECT *
  --                   FROM zv_c_u250d
  --                  WHERE zv_c_u250d.ccn          = c_e203d.ccn
  --                    AND zv_c_u250d.budget_group = c_e203d.budget_group
  --                    AND zv_c_u250d.prod_date    = c_e203d.prod_date
  --                    AND zv_c_u250d.ccn          = p_ccn
  --                    AND zv_c_u250d.link_flg     = c_edit_target
  --                    /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
  --                    --AND c_e203d.line            = c_glovia_null_string
  --                    AND c_e203d.line            = c_line
  --                    /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
  --               )
   WHERE  (   ccn
            , budget_group
            , prod_date
          ) IN
          ( SELECT
              ccn
            , budget_group
            , prod_date
            FROM
              zv_c_u250d
         WHERE
               ccn      = p_ccn
           AND link_flg = c_edit_target
       )
   AND line = c_line
  /* 2015-10-23  FW)YONEYAMA  update-end    V1.010 */
  ;

  -- 処理結果ログ出力
  g_buffer := '設備稼働実績[C_E203D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  /* 2014-11-21  FW)YONEYAMA  del-start     V1.002 */
  --v_mas_loc := 'ALL'; 
  --v_code_key1  := 'C_U250D_D-2.7_TIME_CLASS';  
  /* 2014-11-21  FW)YONEYAMA  del-end       V1.002 */

  /* 2014-11-21  FW)YONEYAMA  update-start  V1.002 */
  --FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_code_key1 )
  /* 2014-11-21  FW)YONEYAMA  update-start  V1.002 */
  LOOP
    
    -- 設備稼働実績[C_E203D]へ追加または更新
    /*debug 
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'equipwork INNER LOOP');
    --    debug*/
    
    v_count:=  v_count+1 ;
    
    v_sql := 'MERGE INTO c_e203d e203'
           ||'  USING (SELECT repo.ccn,'
           ||'    repo.budget_group,'
           ||'    repo.prod_date,'
           /* 2015-04-08  FW)YONEYAMA  update-start  V1.005 */
           --||     rec2.characters_short2 || ' as time_value' 
           ||'    SUM( repo.' || rec2.characters_short2 || ' ) AS time_value' 
           /* 2015-04-08  FW)YONEYAMA  update-end    V1.005 */
           ||'  FROM '||  rec2.characters_short1 ||' repo '
           /* 2015-04-08  FW)YONEYAMA  update-start  V1.005 */
           --||'  WHERE repo.ccn          = '''|| p_ccn ||''''
           --||'  AND  repo.link_flg      = '''|| c_edit_target ||''''
           ||'  WHERE '
           ||'    ( repo.ccn, '
           ||'      repo.budget_group, '
           ||'      repo.prod_date '
           ||'    ) '
           ||'     IN '
           ||'    ( SELECT '
           ||'        repo_work.ccn, '
           ||'        repo_work.budget_group, '
           ||'        repo_work.prod_date '
           ||'      FROM '
           ||'        zv_c_u250d repo_work '
           ||'      WHERE repo_work.ccn        = '''|| p_ccn ||''''
           ||'      AND   repo_work.link_flg   = '''|| c_edit_target ||''''
           ||'    ) '
           ||'  GROUP BY '
           ||'    repo.ccn,'
           ||'    repo.budget_group,'
           ||'    repo.prod_date '
           /* 2015-04-08  FW)YONEYAMA  update-end    V1.005 */
           ||'  ) u250'
           ||'  ON(e203.ccn               = u250.ccn'
           ||'  AND e203.budget_group     = u250.budget_group'
           /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
           --||'  AND e203.line             = '''|| c_glovia_null_string ||''''
           ||'  AND e203.line             = '''|| c_line ||''''
           /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
           ||'  AND e203.prod_date        = u250.prod_date'
           ||'  AND e203.time_small_class = '''|| rec2.characters_short3 ||'''' 
           ||'  )'
           ||'  WHEN MATCHED THEN'
           ||'    UPDATE SET'
           ||'      e203.time      = e203.time + u250.time_value, '                   --時間（分)
           ||'      lock_date      = '''|| TRUNC(SYSDATE) ||''','
           ||'      lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'      update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'      update_program = '''|| c_program_name  ||''','
           ||'      update_id      = '''|| c_resource_id ||'''';
    v_sql2 :='  WHEN NOT MATCHED THEN'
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
           ||'      u250.ccn,'
           ||'      u250.budget_group,'
           /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
           --||'      '''|| c_glovia_null_string ||''','    
           ||'      '''|| c_line ||''',' 
           /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
           ||'      u250.prod_date,'
           ||'      '''|| rec2.characters_short3 ||''','
           ||'      u250.time_value,'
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
    --    debug*/
    execute immediate v_sql || v_sql2;
    
  END LOOP;

  g_buffer := '設備稼働実績[C_E203D]へ追加(更新)件数：' || TO_CHAR( v_count) || '件';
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

END pr_add_e203d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 勤務時間実績[C_E204D]へ追加または更新
  概要   : 処理対象取得（勤務時間実績）で取得したデータを、勤務時間実績[C_E204D]へ反映
  名前   : pr_add_e204d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e204d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_e204d';

  -- 勤務時間実績[C_E204D]へ追加または更新
  MERGE INTO c_e204d e204
    USING (SELECT repo.ccn,
      repo.budget_group,
      repo.prod_date,
      /* 2015-04-08  FW)YONEYAMA  update-start  V1.005 */
      --repo.ope_hrs1+ repo.ope_hrs2+ repo.ope_hrs3+ repo.ope_hrs4 as sum_ope_hrs
        SUM( repo.ope_hrs1 )
      + SUM( repo.ope_hrs2 )
      + SUM( repo.ope_hrs3 )
      + SUM( repo.ope_hrs4 ) AS sum_ope_hrs    --勤務時間合計
      /* 2015-04-08  FW)YONEYAMA  update-end    V1.005 */
    FROM zv_c_u250d repo
    /* 2015-04-08  FW)YONEYAMA  update-start  V1.005 */
    --WHERE repo.ccn        = p_ccn
    --AND   repo.link_flg   = c_edit_target
    WHERE
      ( repo.ccn,
        repo.budget_group,
        repo.prod_date
      )
      IN
      ( SELECT 
          repo_work.ccn,
          repo_work.budget_group,
          repo_work.prod_date
        FROM
          zv_c_u250d repo_work
        WHERE repo_work.ccn        = p_ccn
        AND   repo_work.link_flg   = c_edit_target
      )
    GROUP BY
      repo.ccn,
      repo.budget_group,
      repo.prod_date
    /* 2015-04-08  FW)YONEYAMA  update-end    V1.005 */
    ) u250
     ON(e204.ccn          = u250.ccn
    AND e204.budget_group = u250.budget_group
    /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
    --AND e204.line         = c_glovia_null_string
    AND e204.line         = c_line
    /* 2015-01-12  FW)YONEYAMA  update-end  V1.003 */
    AND e204.prod_date    = u250.prod_date
    )
  WHEN MATCHED THEN
    UPDATE SET
      e204.time      = u250.sum_ope_hrs,  --勤務時間合計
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
      u250.ccn,
      u250.budget_group,
      /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
      --c_glovia_null_string,
      c_line,
      /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
      u250.prod_date,
      u250.sum_ope_hrs,                   --勤務時間合計
      TRUNC(SYSDATE),
      TO_CHAR(SYSDATE , 'HH24MISS'),
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id,
      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
      c_program_name,
      c_resource_id
    );

  g_buffer := '勤務時間実績[C_E204D]へ追加(更新)件数：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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

END pr_add_e204d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 生産実績[C_E205D]へ追加または更新
  概要   : 処理対象取得（生産実績）で取得したデータを、生産実績[C_E205D]へ反映
  名前   : pr_add_e205d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e205d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_e205d';

  -- debug 
  --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_active_proc || ' START');
  -- debug

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e205d
  /* 2015-10-23  FW)YONEYAMA  update-start   V1.010 */
  -- WHERE EXISTS ( SELECT *
  --                  FROM zv_c_u250d
  --                 WHERE zv_c_u250d.ccn          = c_e205d.ccn
  --                   AND zv_c_u250d.budget_group = c_e205d.budget_group
  --                   AND zv_c_u250d.item_type    = c_e205d.item_type
  --                   AND zv_c_u250d.prod_date    = c_e205d.prod_date
  --                   AND zv_c_u250d.ccn          = p_ccn
  --                   AND zv_c_u250d.link_flg     = c_edit_target
  --                   /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
  --                   --AND c_e205d.line            = c_glovia_null_string
  --                   AND c_e205d.line            = c_line
  --                   /* 2015-01-12  FW)YONEYAMA  update-end    V1.003 */
  --               )
   WHERE (   ccn
           , budget_group
           , item_type
           , prod_date
           , line
         ) IN
         ( SELECT
              ccn
           , budget_group
           , item_type
           , prod_date
           , c_line
           FROM
             zv_c_u250d
           WHERE
                 ccn      = p_ccn
             AND link_flg = c_edit_target
         )
  /* 2015-10-23  FW)YONEYAMA  update-end    V1.010 */
  ;

  -- 処理結果ログ出力
  g_buffer := '生産実績[C_E205D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  MERGE INTO c_e205d e205
    USING (
      SELECT
          res.ccn           -- 会社コード
        , res.budget_group  -- 予算単位コード
        , res.prod_date     -- 生産日
        , res.item_type     -- 品目種別
        , res.item          -- 品目
        , res.revision      -- 版数
        /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
        --, SUM(res.act_qty08) as good_qty
        --, SUM(res.act_qty01) as delivery_qty
        , res.function_     -- 工程コード
        , SUM( res.in_out_qty05 ) AS in_out_qty05     -- 入出庫数05 (保留)
        , SUM( res.in_out_qty07 ) AS in_out_qty07     -- 入出庫数07 (品質抜取)
        , SUM( res.act_qty01 )    AS act_qty01        -- 実績数量01 (良品)
        , SUM( res.issue_qty01 )  AS issue_qty01      -- 出庫数量01 (引渡し数1)
        , SUM( res.issue_qty02 )  AS issue_qty02      -- 出庫数量02 (引渡し数2)
        , SUM( res.issue_qty03 )  AS issue_qty03      -- 出庫数量03 (引渡し数3)
        , SUM( res.issue_qty04 )  AS issue_qty04      -- 出庫数量04 (引渡し数4)
        , SUM( res.issue_qty05 )  AS issue_qty05      -- 出庫数量05 (引渡し数5)
        , NVL( qty_data.qty, 0 )  AS qty              -- 送り数
        /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */
      FROM
        zv_c_u250d repo                -- [作業日報ヘッダ(充放電・2.7)]
        INNER JOIN
           zv_c_u251d res              -- [作業日報完成実績情報(充放電・2.7)]
           ON    repo.ccn          = res.ccn
             AND repo.budget_group = res.budget_group
             /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
             AND repo.item_type    = res.item_type
             /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
             AND repo.prod_date    = res.prod_date
        /* 2014-11-25  FW)YONEYAMA  add-start     V1.002 */
        LEFT OUTER JOIN
          ( SELECT
                u236d.ccn
              , u236d.ship_date
              , u236d.budget_group_from
              , u236d.type_
              , u236d.item
              , u236d.revision
              , SUM( u236d.qty ) AS qty
            FROM
              zv_c_u236d  u236d         -- [作業日報出庫指示情報]
              INNER JOIN
                zv_c_u250d  head        -- [作業日報ヘッダ(充放電・2.7)]
                ON
                      head.ccn          = u236d.ccn
                  AND head.budget_group = u236d.budget_group_from
                  /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                  AND head.item_type    = u236d.type_
                  /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                  AND head.prod_date    = u236d.ship_date
            WHERE
                  head.ccn      = p_ccn
              AND head.link_flg = c_edit_target
            GROUP BY
                u236d.ccn
              , u236d.ship_date
              , u236d.budget_group_from
              , u236d.type_
              , u236d.item
              , u236d.revision
        ) qty_data
        ON 
               qty_data.ccn       = res.ccn
          AND  qty_data.ship_date = res.prod_date
          AND  qty_data.budget_group_from     = res.budget_group
          AND  qty_data.type_     = res.item_type
          AND  qty_data.item      = res.item
          AND  qty_data.revision  = res.revision
        /* 2014-11-25  FW)YONEYAMA  add-end       V1.002 */
      WHERE
            repo.ccn       = p_ccn 
        AND repo.link_flg  = c_edit_target
        /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
        --AND res.function_ IN (c_8tape, c_12tape)
        AND ( res.function_ IN ( c_fnc_code1 )                        -- 工程コード：テープ貼り
              OR
              res.in_function_ IN ( c_in_fnc_code1, c_in_fnc_code2 )  -- 内部工程コード：8ｾﾙ間【M】または 12ｾﾙ間【M】
            )
        /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */
      GROUP BY
          res.ccn
        , res.budget_group
        , res.prod_date
        , res.item_type
        , res.item
        , res.revision
        /* 2014-11-25  FW)YONEYAMA  add-start     V1.002 */
        , res.function_
        , NVL( qty_data.qty, 0 )
        /* 2014-11-25  FW)YONEYAMA  add-end       V1.002 */
    ) repores
      ON (
            e205.ccn          = repores.ccn
        AND e205.budget_group = repores.budget_group
        /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
        --AND e205.line         = c_glovia_null_string
        AND e205.line         = c_line
        /* 2015-02-02  FW)YONEYAMA  update-end    V1.003 */
        AND e205.item_type    = repores.item_type
        AND e205.prod_date    = repores.prod_date
        AND e205.item         = repores.item
        AND e205.revision     = repores.revision
    )
  WHEN MATCHED THEN
    UPDATE SET
        e205.type_memo    = repores.item_type          -- 通称
      /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
      --, e205.good_qty     = repores.good_qty
      --, e205.delivery_qty = repores.delivery_qty
      , e205.good_qty     = repores.in_out_qty05 + repores.act_qty01 + repores.in_out_qty07  -- 良品生産数(良品 + 保留 + 振替抜取)
      , e205.delivery_qty = CASE WHEN repores.function_ = c_fnc_code1  -- 引渡し数
                              THEN  repores.qty            -- 工程：テープ貼り
                              ELSE    repores.issue_qty01
                                    + repores.issue_qty02
                                    + repores.issue_qty03
                                    + repores.issue_qty04
                                    + repores.issue_qty05  -- 工程：テープ貼り以外
                            END
      /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */
      , lock_date         = TRUNC(SYSDATE)
      , lock_time         = TO_CHAR(SYSDATE , 'HH24MISS')
      , update_dtm        = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , update_program    = c_program_name
      , update_id         = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
        ccn                        -- 会社コード
      , budget_group               -- 予算単位コード
      , line
      , prod_date                  -- 生産日
      , item                       -- 品目
      , revision                   -- 版数
      , item_type                  -- 品種タイプ
      , type_memo                  -- 通称
      , good_qty                   -- 良品生産数
      , delivery_qty               -- 引渡し数
      , lock_date                  -- タイムスタンプ日付
      , lock_time                  -- タイムスタンプ時刻
      , insert_dtm                 -- データ登録日時
      , insert_program             -- データ登録元プログラム
      , insert_id                  -- データ登録元リソース
      , update_dtm                 -- データ更新日時
      , update_program             -- データ更新元プログラム
      , update_id                  -- データ更新元リソース
     )
    VALUES (
        repores.ccn                -- 会社コード
      , repores.budget_group       -- 予算単位コード
      /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
      -- , c_glovia_null_string
      , c_line
      /* 2015-02-02  FW)YONEYAMA  update-end    V1.003 */
      , repores.prod_date          -- 生産日
      , repores.item               -- 品目
      , repores.revision           -- 版数
      , repores.item_type          -- 品種タイプ
      , repores.item_type          -- 通称
      /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
      --, repores.good_qty
      --, repores.delivery_qty
      , repores.in_out_qty05 + repores.act_qty01 + repores.in_out_qty07   -- 良品生産数(良品 + 保留 + 振替抜取)
      , CASE WHEN repores.function_ = c_fnc_code1  -- 引渡し数
          THEN  repores.qty             -- 工程：テープ貼り
          ELSE    repores.issue_qty01
                + repores.issue_qty02
                + repores.issue_qty03
                + repores.issue_qty04
                + repores.issue_qty05   -- 工程：テープ貼り以外
        END
      /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */
      , TRUNC(SYSDATE)             -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')              -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ登録日時
      , c_program_name             -- データ登録元プログラム
      , c_resource_id              -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
      , c_program_name             -- データ更新元プログラム
      , c_resource_id              -- データ更新元リソース
    )
   ;

  g_buffer := '生産実績[C_E205D]へ追加(更新)件数：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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

END pr_add_e205d;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）の仕掛品の不良数データを検索して、
           [不良・ロス実績]に追加、更新する。
  名前   : pr_add_e206d_type1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e206d_type1(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  /* 2014-11-25  FW)YONEYAMA  del-start     V1.002 */
  --v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  --v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  --v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  --v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  --v_mas_loc             CHAR(3);                  -- マスタロケーション
  --v_code_key1           VARCHAR2(30);             -- コードキー１
  /* 2014-11-25  FW)YONEYAMA  del-end       V1.002 */
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_e206d_type1';
  
  /* 2014-11-25  FW)YONEYAMA  del-start     V1.002 */
  --v_mas_loc := 'ALL'; 
  --v_code_key1  := 'C_U251D_D-2.7_GOOD_OUT_CLASS';
  /* 2014-11-25  FW)YONEYAMA  del-end       V1.002 */

  -- debug
  --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_active_proc || ' START');
  -- debug

  -------------------
  -- SQL           --       -- ここで仕掛、材料分をまとめて削除する。
  -------------------
  DELETE
    FROM  c_e206d
  /* 2015-10-23  FW)YONEYAMA  update-start  V1.010 */
    --WHERE EXISTS ( SELECT *
    --               FROM   zv_c_u250d
    --               WHERE  zv_c_u250d.ccn          = c_e206d.ccn
    --               AND    zv_c_u250d.budget_group = c_e206d.budget_group
    --               AND    zv_c_u250d.prod_date    = c_e206d.prod_date
    --               AND    zv_c_u250d.ccn          = p_ccn
    --               AND    zv_c_u250d.link_flg     = c_edit_target
    --               /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
    --               --AND    c_e206d.line            = c_glovia_null_string
    --               AND    c_e206d.line            = c_line
    --               /* 2015-02-02  FW)YONEYAMA  update-end    V1.003 */
    --             )
    WHERE (   ccn
            , budget_group
            , prod_date
            , line
          ) IN
          ( SELECT
              ccn
            , budget_group
            , prod_date
            , c_line
            FROM
              zv_c_u250d
            WHERE
                  ccn      = p_ccn
              AND link_flg = c_edit_target
          )
  /* 2015-10-23  FW)YONEYAMA  update-end   V1.010 */
  ;

  -- 処理結果ログ出力
  g_buffer := '不良・ロス実績[C_E206D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
  --  MERGE INTO c_e206d e206
  --    USING (SELECT t1.ccn, 
  --      t1.budget_group,
  --      t1.prod_date,
  --      t1.item,
  --      t1.revision,
  --      SUM(t1.out_value) as out_value_sum,
  --      t1.small_value,
  --      t1.large_value
  --    FROM (
  --    SELECT res.ccn,
  --      res.budget_group,
  --      res.prod_date,
  --      res.item,
  --      res.revision,
  --      res.detail_div,
  --      res.qty as out_value,
  --      cx107d.characters_short3  as small_value,
  --      cx107d.characters_short4  as large_value
  --    FROM (( zv_c_u250d repo 
  --    INNER JOIN zv_c_u252d res
  --    ON  repo.ccn           = res.ccn
  --    AND repo.budget_group  = res.budget_group
  --    AND repo.prod_date     = res.prod_date)
  --    INNER JOIN c_x107d cx107d
  --    ON  cx107d.ccn         = res.ccn
  --    AND cx107d.code_key2   = res.detail_div
  --    AND cx107d.characters_short3 <> c_glovia_null_string)
  --    WHERE repo.ccn         = p_ccn 
  --    AND repo.link_flg      = c_edit_target 
  --    AND res.def_hold_div   = '01'
  --    AND cx107d.mas_loc     = v_mas_loc
  --    AND cx107d.code_key1   = v_code_key1
  --  )t1 GROUP BY t1.ccn,
  --      t1.budget_group,
  --      t1.prod_date,
  --      t1.item,
  --      t1.revision,
  --      t1.small_value,
  --      t1.large_value
  --    ) u250252 
  --     ON(e206.ccn                  = u250252.ccn
  --    AND e206.budget_group         = u250252.budget_group
  --    AND e206.line                 = c_glovia_null_string 
  --    AND e206.prod_date            = u250252.prod_date
  --    AND e206.item                 = u250252.item
  --    AND e206.revision             = u250252.revision
  --    AND e206.good_out_small_class = u250252.small_value
  --     )
  --    WHEN MATCHED THEN
  --    UPDATE SET
  --       e206.good_out_large_class  = u250252.large_value,
  --            e206.loss_defect_qty  = u250252.out_value_sum,                    --不良数
  --    lock_date      = TRUNC(SYSDATE),
  --    lock_time      = TO_CHAR(SYSDATE , 'HH24MISS'),
  --    update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --    update_program = c_program_name,
  --    update_id      = c_resource_id
  --    WHERE u250252.out_value_sum IS NOT NULL 
  -- WHEN NOT MATCHED THEN
  --    INSERT (
  --      ccn,
  --      budget_group,
  --      line,
  --      prod_date,
  --      item,
  --      revision,
  --      good_out_small_class,
  --      good_out_large_class,
  --      loss_defect_qty,
  --      lock_date,
  --      lock_time,
  --      update_dtm,
  --      update_program,
  --      update_id,
  --      insert_dtm,
  --      insert_program,
  --      insert_id
  --     )
  --    VALUES (
  --      u250252.ccn,
  --      u250252.budget_group,
  --      c_glovia_null_string ,    
  --      u250252.prod_date,
  --      u250252.item,
  --      u250252.revision,
  --      u250252.small_value,
  --      u250252.large_value,
  --      u250252.out_value_sum,
  --      TRUNC(SYSDATE),
  --      TO_CHAR(SYSDATE , 'HH24MISS'),
  --      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --      c_program_name,
  --      c_resource_id,
  --      TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --      c_program_name,
  --      c_resource_id
  --    ) WHERE u250252.out_value_sum IS NOT NULL;

  MERGE INTO c_e206d e206
    USING (
      SELECT
          work.ccn                                -- 会社コード
        , work.budget_group                       -- 予算単位コード
        , work.prod_date                          -- 生産日
        , work.item                               -- 品目
        , work.revision                           -- 版数
        , work.function_                          -- 工程コード
        , work.good_out_small_class               -- 良品外小区分
        , work.good_out_large_class               -- 良品外大区分
        , SUM( work.loss_defect_qty ) AS loss_defect_qty         -- 不良数
      FROM
        ( SELECT
              ccn
            , budget_group
            , prod_date
            , item
            , revision
            , function_
            , in_function_
            , good_out_small_class
            , good_out_large_class
            , loss_defect_qty
          FROM
            ( SELECT
                  act.ccn                        -- 会社コード
                , act.budget_group               -- 予算単位コード
                , act.prod_date                  -- 生産日
                , act.item                       -- 品目
                , act.revision                   -- 版数
                , act.function_                  -- 工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  act.in_function_              -- 8ｾﾙ間【M】・12ｾﾙ間【M】のみ設定
                    ELSE  c_glovia_null_string
                  END                     AS in_function_                 -- 内部工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_small_fnc_mate     -- 工程_不良(材料)
                    ELSE  c_good_out_small_fnc_make     -- 工程_不良(仕掛品)
                  END                     AS good_out_small_class         -- 良品外小区分
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_large_mate         -- 材料_不良
                    ELSE  c_good_out_large_make         -- 仕掛品_不良
                  END                     AS good_out_large_class         -- 良品外大区分
                , SUM( act.defect_qty01 ) AS loss_defect_qty              -- 不良数
              FROM
                zv_c_u251d  act                   -- [作業日報完成実績情報(充放電・2.7)]
                /* 2015-04-21  FW)YONEYAMA  update-start  V1.006 */
                --INNER JOIN
                --  zv_c_u250d  head               -- [作業日報完成実績情報(充放電・2.7)]
                --  ON 
                --        act.ccn          = head.ccn
                --    AND act.budget_group = head.budget_group
                --    AND act.prod_date    = head.prod_date
                --WHERE
                --      head.ccn       = p_ccn 
                --  AND head.link_flg  = c_edit_target
                INNER JOIN
                  ( SELECT DISTINCT
                        a.ccn
                      , a.budget_group
                      , a.prod_date
                    FROM
                      zv_c_u250d a                -- [作業日報ヘッダ(充放電・2.7)]
                    WHERE
                          a.ccn      = p_ccn
                      AND a.link_flg = c_edit_target
                ) head
                   ON head.ccn          = act.ccn
                  AND head.budget_group = act.budget_group
                  AND head.prod_date    = act.prod_date
               /* 2015-04-21  FW)YONEYAMA  update-end    V1.006 */
              GROUP BY
                  act.ccn                   -- 会社コード
                , act.budget_group          -- 予算単位コード
                , act.prod_date             -- 生産日
                , act.item                  -- 品目
                , act.revision              -- 版数
                , act.function_             -- 工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  act.in_function_
                    ELSE  c_glovia_null_string
                  END
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_small_fnc_mate
                    ELSE  c_good_out_small_fnc_make
                  END
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_large_mate
                    ELSE  c_good_out_large_make
                  END
            )
            UNION ALL
            ( SELECT
                  act.ccn                        -- 会社コード
                , act.budget_group               -- 予算単位コード
                , act.prod_date                  -- 生産日
                , act.item                       -- 品目
                , act.revision                   -- 版数
                , act.function_                  -- 工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  act.in_function_              -- 8ｾﾙ間【M】・12ｾﾙ間【M】のみ設定
                    ELSE  c_glovia_null_string
                  END                     AS in_function_                 -- 内部工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_small_fnc_mate2    -- 工程_品質確認ロス(材料)
                    ELSE  c_good_out_small_fnc_make2    -- 工程_品質確認ロス(仕掛品)
                  END                     AS good_out_small_class         -- 良品外小区分
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_large_mate2        -- 材料_工程抜取ロス
                    ELSE  c_good_out_large_make2        -- 仕掛_品質確認ロス
                  END                     AS good_out_large_class         -- 良品外大区分
                , SUM( act.loss_qty01 )   AS loss_defect_qty              -- ロス数量
              FROM
                zv_c_u251d  act                   -- [作業日報完成実績情報(充放電・2.7)]
                /* 2015-04-21  FW)YONEYAMA  update-start  V1.006 */
                --INNER JOIN
                --  zv_c_u250d  head               -- [作業日報完成実績情報(充放電・2.7)]
                --  ON 
                --        act.ccn          = head.ccn
                --    AND act.budget_group = head.budget_group
                --    AND act.prod_date    = head.prod_date
                --WHERE
                --    head.ccn       = p_ccn 
                --AND head.link_flg  = c_edit_target
                INNER JOIN
                  ( SELECT DISTINCT
                        a.ccn
                      , a.budget_group
                      , a.prod_date
                    FROM
                      zv_c_u250d a                -- [作業日報ヘッダ(充放電・2.7)]
                    WHERE
                          a.ccn      = p_ccn
                      AND a.link_flg = c_edit_target
                ) head
                   ON head.ccn          = act.ccn
                  AND head.budget_group = act.budget_group
                  AND head.prod_date    = act.prod_date
               /* 2015-04-21  FW)YONEYAMA  update-end    V1.006 */
              GROUP BY
                  act.ccn                   -- 会社コード
                , act.budget_group          -- 予算単位コード
                , act.prod_date             -- 生産日
                , act.item                  -- 品目
                , act.revision              -- 版数
                , act.function_             -- 工程コード
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  act.in_function_
                    ELSE  c_glovia_null_string
                  END
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_small_fnc_mate2
                    ELSE  c_good_out_small_fnc_make2
                  END
                , CASE WHEN act.in_function_ IN ( c_in_fnc_code3 , c_in_fnc_code4 )
                    THEN  c_good_out_large_mate2
                    ELSE  c_good_out_large_make2
                  END
            )
        ) work
      GROUP BY
          work.ccn                                -- 会社コード
        , work.budget_group                       -- 予算単位コード
        , work.prod_date                          -- 生産日
        , work.item                               -- 品目
        , work.revision                           -- 版数
        , work.function_                          -- 工程コード
        , work.good_out_small_class               -- 良品外小区分
        , work.good_out_large_class               -- 良品外大区分
    ) loss_data
    ON (
            e206.ccn                  = loss_data.ccn
        AND e206.budget_group         = loss_data.budget_group
        /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
        AND e206.line                 = c_line
        /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
        AND e206.prod_date            = loss_data.prod_date
        AND e206.item                 = loss_data.item
        AND e206.revision             = loss_data.revision
        AND e206.total_key01          = loss_data.function_                -- 工程コード
        AND e206.good_out_small_class = loss_data.good_out_small_class     -- 良品外小区分
    )
    WHEN MATCHED THEN
      UPDATE SET
          e206.good_out_large_class  = loss_data.good_out_large_class    -- 良品外大区分
        , e206.loss_defect_qty = loss_data.loss_defect_qty               -- 不良数
        , e206.lock_date       = TRUNC(SYSDATE)                  -- タイムスタンプ日付
        , e206.lock_time       = TO_CHAR(SYSDATE , 'HH24MISS')   -- タイムスタンプ時刻
        , e206.update_dtm      = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , e206.update_program  = c_program_name                  -- データ更新元プログラム
        , e206.update_id       = c_resource_id                   -- データ更新元リソース
    WHEN NOT MATCHED THEN
      INSERT (
          ccn                           -- 会社コード
        , budget_group                  -- 予算単位コード
        /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
        , line                          -- ラインコード
        /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
        , prod_date                     -- 生産日
        , item                          -- 品目
        , revision                      -- 版数
        , total_key01                   -- 集計キー01
        , good_out_small_class          -- 良品外小区分
        , good_out_large_class          -- 良品外大区分
        , loss_defect_qty               -- 不良数
        , lock_date                     -- タイムスタンプ日付
        , lock_time                     -- タイムスタンプ時刻
        , insert_dtm                    -- データ登録日時
        , insert_program                -- データ登録元プログラム
        , insert_id                     -- データ登録元リソース
        , update_dtm                    -- データ更新日時
        , update_program                -- データ更新元プログラム
        , update_id                     -- データ更新元リソース
      )
      VALUES (
          loss_data.ccn                 -- 会社コード
        , loss_data.budget_group        -- 予算単位コード
        /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
        , c_line                        -- ラインコード
        /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
        , loss_data.prod_date           -- 生産日
        , loss_data.item                -- 品目
        , loss_data.revision            -- 版数
        , loss_data.function_           -- 集計キー01
        , loss_data.good_out_small_class          -- 良品外小区分
        , loss_data.good_out_large_class          -- 良品外大区分
        , loss_data.loss_defect_qty     -- 不良数
        , TRUNC(SYSDATE)                -- タイムスタンプ日付
        , TO_CHAR(SYSDATE , 'HH24MISS') -- タイムスタンプ時刻
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')        -- データ登録日時
        , c_program_name                -- データ登録元プログラム
        , c_resource_id                 -- データ登録元リソース
        , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')        -- データ更新日時
        , c_program_name                -- データ更新元プログラム
        , c_resource_id                 -- データ更新元リソース
      )
    ;
  /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */

  g_buffer := '不良ロス実績[C_E206D]へ追加(更新)件数(仕掛品)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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

END pr_add_e206d_type1;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良ロス実績へ追加または更新
  概要   : 反映処理中（連携フラグ＝"2"）の材料の不良(ロス)数データを検索して、
           [不良・ロス実績]に追加、更新する。
  名前   : pr_add_e206d_type2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e206d_type2(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_sql                 VARCHAR2(2000);           -- 動的SQL使用
  v_sql1                VARCHAR2(2000);           -- 動的SQL使用
  v_sql2                VARCHAR2(2000);           -- 動的SQL使用
  v_sql3                VARCHAR2(2000);           -- 動的SQL使用
  /* 2014-11-25  FW)YONEYAMA  del-start     V1.002 */
  --v_mas_loc             CHAR(3);                  -- マスタロケーション
  --v_code_key1           VARCHAR2(30);             -- コードキー１
  /* 2014-11-25  FW)YONEYAMA  del-end       V1.002 */
  v_count               NUMBER(10);               -- 件数カウント
BEGIN

  v_count:=0;

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc      := 'pr_add_e206d_type2';

  /* 2014-11-25  FW)YONEYAMA  del-start     V1.002 */
  --v_mas_loc := 'ALL'; 
  --v_code_key1  := 'C_U258D_D-2.7_GOOD_OUT_CLASS';
  /* 2014-11-25  FW)YONEYAMA  del-end       V1.002 */

  -- debug
  --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_active_proc || ' START');
  -- debug
  
  /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
  --FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, v_mas_loc, v_code_key1 )
  FOR rec2 IN cur_c_x107d_2ndkey ( p_ccn, c_mas_loc_all, c_code_key2 )
  /* 2014-11-25  FW)YONEYAMA  update-end    V1.002 */
  LOOP
    
    -- debug 
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, 'BAD_LOSS_proc_item INNER LOOP');
    -- debug
    
    -- 不良ロス実績[C_E206D]へ追加または更新
    v_sql := 'MERGE INTO c_e206d e206'
           ||'  USING (SELECT t1.ccn, '
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    SUM(t1.out_value) as out_value_sum,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  FROM (';
    v_sql1 := '  SELECT res.ccn,'
           ||'    res.budget_group,'
           ||'    res.prod_date,'
           ||'    res.item,'
           ||'    res.revision,'
           ||'    ' || rec2.characters_short2 || ' as out_value,'
           ||'   '''|| rec2.characters_short3 || ''' as small_value,'
           ||'   '''|| rec2.characters_short4 || ''' as large_value '
           /* 2015-05-22  FW)YONEYAMA  update-start  V1.007 */
           --||'  FROM zv_c_u250d repo'
           --||'  INNER JOIN '||  rec2.characters_short1 ||' res'
           --||'   ON repo.ccn           = res.ccn'
           --||'  AND repo.budget_group  = res.budget_group'
           --||'  AND repo.prod_date     = res.prod_date'
           --||'  WHERE repo.ccn         = '''|| p_ccn ||''''
           --||'  AND  repo.link_flg     = '''|| c_edit_target ||'''';
           ||'  FROM ' ||  rec2.characters_short1 ||' res'
           ||'    INNER JOIN '
           ||'      ( SELECT DISTINCT '
           ||'            a.ccn '
           ||'          , a.budget_group '
           ||'          , a.prod_date '
           ||'        FROM '
           ||'          zv_c_u250d a '   -- [作業日報ヘッダ(充放電・2.7)]
           ||'        WHERE '
           ||'              a.ccn      = ''' || p_ccn || ''''
           ||'          AND a.link_flg = ''' || c_edit_target || ''''
           ||'     ) repo '
           ||'        ON repo.ccn          = res.ccn '
           ||'       AND repo.budget_group = res.budget_group '
           ||'       AND repo.prod_date    = res.prod_date ';
           /* 2015-05-22  FW)YONEYAMA  update-end    V1.007 */
   v_sql2 := ' )t1 GROUP BY t1.ccn,'
           ||'    t1.budget_group,'
           ||'    t1.prod_date,'
           ||'    t1.item,'
           ||'    t1.revision,'
           ||'    t1.small_value,'
           ||'    t1.large_value'
           ||'  ) u250258 '
           ||'   ON(e206.ccn                  = u250258.ccn'
           ||'  AND e206.budget_group         = u250258.budget_group'
           /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
           --||'  AND e206.line                 = '''|| c_glovia_null_string ||''''
           ||'  AND e206.line                 = '''|| c_line ||''''
           /* 2015-02-02  FW)YONEYAMA  update-end    V1.003 */
           ||'  AND e206.prod_date            = u250258.prod_date'
           ||'  AND e206.item                 = u250258.item'
           ||'  AND e206.revision             = u250258.revision'
           ||'  AND e206.good_out_small_class = u250258.small_value' 
           ||'   )'
           ||'      WHEN MATCHED THEN'
           ||'  UPDATE SET'
           ||'     e206.good_out_large_class  = u250258.large_value,'
           ||'          e206.loss_defect_qty  = e206.loss_defect_qty + u250258.out_value_sum, '                   --不良数
           ||'    lock_date      = '''|| TRUNC(SYSDATE) ||''','
           ||'    lock_time      = '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    update_dtm     = '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    update_program = '''|| c_program_name  ||''','
           ||'    update_id      = '''|| c_resource_id ||''''  
           ||'  WHERE u250258.out_value_sum IS NOT NULL ';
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
           ||'    update_dtm,'
           ||'    update_program,'
           ||'    update_id,'
           ||'    insert_dtm,'
           ||'    insert_program,'
           ||'    insert_id'
           ||'   )'
           ||'  VALUES ('
           ||'    u250258.ccn,'
           ||'    u250258.budget_group,'
           /* 2015-02-02  FW)YONEYAMA  update-start  V1.003 */
           ||'    '''|| c_line ||''','
           /* 2015-02-02  FW)YONEYAMA  update-end    V1.003 */
           ||'    u250258.prod_date,'
           ||'    u250258.item,'
           ||'    u250258.revision,'
           ||'    u250258.small_value,'
           ||'    u250258.large_value,'
           ||'    u250258.out_value_sum,'
           ||'    '''|| TRUNC(SYSDATE) ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'HH24MISS') ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''','
           ||'    '''|| TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') ||''','
           ||'    '''|| c_program_name ||''','
           ||'    '''|| c_resource_id ||''''
           ||'  )'
           ||'  WHERE u250258.out_value_sum IS NOT NULL ';


    -- debug
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql : ' || v_sql );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql1 : ' || v_sql1 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql2 : ' || v_sql2 );
    --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, ' v_sql3 : ' || v_sql3 );
    -- debug
    
    -- 動的SQL実行
    execute immediate v_sql ||v_sql1 || v_sql2 || v_sql3;
    
    -- debug
    --g_buffer := ' in_loop不良ロス実績[C_E206D]へ追加(更新)件数：' || TO_CHAR( SQL%ROWCOUNT) || '件';
    --C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    -- debug
    
    v_count:=  v_count + SQL%ROWCOUNT ;

  END LOOP;

  g_buffer := '不良ロス実績[C_E206D]へ追加(更新)件数(材料)：' || TO_CHAR( v_count) || '件';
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

END pr_add_e206d_type2;



/*******************************************************************************
  タイプ : プロシジャ
  機能   : 不良・生産実績（充放電）追加、更新処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、[充放電工程別生産実績]に追加、更新する。
  名前   : pr_add_e225d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_e225d(
    p_ccn         IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシジャ名
  v_mas_loc             CHAR(3);                  -- マスタロケーション
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_add_e225d';

  -- debug
  --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_active_proc || ' START');
  -- debug

  -------------------
  -- SQL           --
  -------------------
  DELETE
    FROM  c_e225d
    WHERE EXISTS ( SELECT *
                   FROM   zv_c_u250d
                   WHERE  zv_c_u250d.ccn          = c_e225d.ccn
                   AND    zv_c_u250d.budget_group = c_e225d.budget_group
                   /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                   AND    zv_c_u250d.item_type    = c_e225d.item_type
                   /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                   AND    zv_c_u250d.prod_date    = c_e225d.prod_date
                   AND    zv_c_u250d.ccn          = p_ccn
                   AND    zv_c_u250d.link_flg     = c_edit_target
                 )
  ;

  -- 処理結果ログ出力
  g_buffer := '充放電工程別生産実績[C_E225D]削除：' || TO_CHAR( SQL%ROWCOUNT ) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);


  -------------------
  -- SQL           --
  -------------------
  /* 2014-11-25  FW)YONEYAMA  update-start  V1.002 */
  --  MERGE INTO c_e225d e225
  --  USING (
  --  SELECT
  --    res.ccn,
  --    res.budget_group,
  --    res.function_,
  --    res.prod_date,
  --    res.item,
  --    res.revision,
  --    res.item_type,
  --    res.good_qty,
  --    resng.loss_defect_qty ,
  --    res.trans_issue_qty,
  --    res.acceptance_qty,
  --    res.delivery_qty
  --  FROM zv_c_u250d repo
  --  INNER JOIN (
  --    SELECT 
  --    r251d.ccn,
  --    r251d.budget_group,
  --    r251d.prod_date,
  --    r251d.item_type,   --
  --    r251d.function_,
  --    r251d.item,
  --    r251d.revision,
  --    SUM(r251d.in_out_qty03) as trans_issue_qty ,   -- 振替出庫数
  --    SUM(r251d.in_out_qty01) as acceptance_qty ,    -- 引受数
  --    SUM(r251d.act_qty01) as delivery_qty ,         -- 引渡し数 (消費数にも転送)
  --    SUM(r251d.act_qty08) as good_qty               -- 良品生産数
  --    FROM
  --      zv_c_u251d r251d
  --    GROUP BY
  --    r251d.ccn,
  --    r251d.budget_group,
  --    r251d.prod_date,
  --    r251d.item_type,   --
  --    r251d.function_,
  --    r251d.item,
  --    r251d.revision
  --    )res
  --    ON repo.ccn            = res.ccn
  --    AND repo.budget_group  = res.budget_group
  --    AND repo.prod_date     = res.prod_date
  --  INNER JOIN (
  --    SELECT 
  --    r252d.ccn,
  --    r252d.budget_group,
  --    r252d.prod_date,
  --    r252d.function_,
  --    r252d.item,
  --    r252d.revision,
  --    SUM(r252d.qty) as loss_defect_qty 
  --    FROM
  --      zv_c_u252d r252d
  --    WHERE def_hold_div='01'                --不良保留区分 01が対象
  --    GROUP BY
  --    r252d.ccn,
  --    r252d.budget_group,
  --    r252d.prod_date,
  --    r252d.function_,
  --    r252d.item,
  --    r252d.revision
  --    )resng
  --    ON  resng.ccn          = res.ccn
  --    AND resng.budget_group = res.budget_group
  --    AND resng.prod_date    = res.prod_date
  --    AND resng.function_    = res.function_
  --    AND resng.item         = res.item
  --    AND resng.revision     = res.revision
  --  WHERE repo.ccn           =  p_ccn 
  --  AND   repo.link_flg      =  c_edit_target
  --  ) u250_251_252 
  --  ON (e225.ccn             = u250_251_252.ccn
  --  AND e225.budget_group    = u250_251_252.budget_group
  --  AND e225.line            = c_glovia_null_string
  --  AND e225.function_       = u250_251_252.function_
  --  AND e225.prod_date       = u250_251_252.prod_date
  --  AND e225.item            = u250_251_252.item
  --  AND e225.revision        = u250_251_252.revision
  --  AND e225.car             = c_glovia_null_string
  --  AND e225.bind_qty        = c_glovia_null_number
  --  AND e225.item_type       = u250_251_252.item_type
  --   )
  --WHEN MATCHED THEN
  --  UPDATE SET
  --    good_qty               = u250_251_252.good_qty,
  --    loss_defect_qty        = u250_251_252.loss_defect_qty,
  ----    trans_receipt_qty      = c_glovia_null_number,
  --    trans_issue_qty        = u250_251_252.trans_issue_qty,
  --    acceptance_qty         = u250_251_252.acceptance_qty,
  ----    move_receipt_qty       = c_glovia_null_number,
  ----    move_issue_qty         = c_glovia_null_number,
  --    delivery_qty           = u250_251_252.delivery_qty,
  --    consumption            = u250_251_252.delivery_qty,
  --    lock_date              = TRUNC(SYSDATE),
  --    lock_time              = TO_CHAR(SYSDATE , 'HH24MISS'),
  --    update_dtm             = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --    update_program         = c_program_name,
  --    update_id              = c_resource_id
  --WHEN NOT MATCHED THEN
  --  INSERT (
  --    ccn,
  --    budget_group,
  --    line,
  --    function_,
  --    prod_date,
  --    item,
  --    revision,
  --    car,
  --    bind_qty,
  --    item_type,
  --    good_qty,
  --    loss_defect_qty,
  ----    trans_receipt_qty,
  --    trans_issue_qty,
  --    acceptance_qty,
  ----    move_receipt_qty
  ----    move_issue_qty,
  --    delivery_qty,
  --    consumption,
  --    lock_date,
  --    lock_time,
  --    update_dtm,
  --    update_program,
  --    update_id,
  --    insert_dtm,
  --    insert_program,
  --    insert_id
  --   )
  --  VALUES (
  --    u250_251_252.ccn,
  --    u250_251_252.budget_group,
  --    c_glovia_null_string ,                --line
  --    u250_251_252.function_,
  --    u250_251_252.prod_date,
  --    u250_251_252.item,
  --    u250_251_252.revision,
  --    c_glovia_null_string ,                --car
  --    c_glovia_null_number ,                --bind_qty
  --    u250_251_252.item_type,
  --    u250_251_252.good_qty,
  --    u250_251_252.loss_defect_qty,
  ----    c_glovia_null_number,
  --    u250_251_252.trans_issue_qty,
  --    u250_251_252.acceptance_qty,
  ----    c_glovia_null_number,
  ----    c_glovia_null_number,
  --    u250_251_252.delivery_qty,
  --    u250_251_252.delivery_qty,
  --    TRUNC(SYSDATE),
  --    TO_CHAR(SYSDATE , 'HH24MISS'),
  --    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --    c_program_name,
  --    c_resource_id,
  --    TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS'),
  --    c_program_name,
  --    c_resource_id
  --  )
  --  ;
  
  -- 充放電工程別生産実績[C_E225D]へ追加または更新
  MERGE INTO c_e225d e225
    USING (
      SELECT
          ccn                 -- 会社コード
        , budget_group        -- 予算単位コード
        , item_type           -- 品目種別
        , prod_date           -- 生産日
        , function_           -- 工程コード
        , item                -- 品目
        , revision            -- 版数
        , in_out_qty01        -- 入出庫数01(セル受入、受入)
        , in_out_qty05        -- 入出庫数05(保留)
        , in_out_qty07        -- 入出庫数07(振替抜取)
        , in_out_qty09        -- 入出庫数09(転用)
        , act_qty01           -- 実績数量01(良品)
        , act_qty06           -- 実績数量06(消費)
        , issue_qty01         -- 出庫数量01(引渡し数１)
        , issue_qty02         -- 出庫数量02(引渡し数２)
        , issue_qty03         -- 出庫数量03(引渡し数３)
        , issue_qty04         -- 出庫数量04(引渡し数４)
        , issue_qty05         -- 出庫数量05(引渡し数５)
        , loss_qty01          -- ロス数量01(工程ロス)
        , defect_qty01        -- 不良数量01(不良)
        , qty                 -- 送り数
        /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
        , tact                -- タクト
        /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
        /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
        , goodqty_zero_flg    -- 良品生産数0フラグ
        /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
      FROM
        /*** 処理対象取得(不良・生産実績_充放電/日報) ***/
        ( SELECT
              act_data.ccn                -- 会社コード
            , act_data.budget_group       -- 予算単位コード
            , act_data.item_type          -- 品目種別
            , act_data.prod_date          -- 生産日
            , act_data.function_          -- 工程コード
            , act_data.item               -- 品目
            , act_data.revision           -- 版数
            , act_data.in_out_qty01       -- 入出庫数01(セル受入、受入)
            , act_data.in_out_qty05       -- 入出庫数05(保留)
            , act_data.in_out_qty07       -- 入出庫数07(振替抜取)
            , act_data.in_out_qty09       -- 入出庫数09(転用)
            , act_data.act_qty01          -- 実績数量01(良品)
            , act_data.act_qty06          -- 実績数量06(消費)
            , act_data.issue_qty01        -- 出庫数量01(引渡し数１)
            , act_data.issue_qty02        -- 出庫数量02(引渡し数２)
            , act_data.issue_qty03        -- 出庫数量03(引渡し数３)
            , act_data.issue_qty04        -- 出庫数量04(引渡し数４)
            , act_data.issue_qty05        -- 出庫数量05(引渡し数５)
            , act_data.loss_qty01         -- ロス数量01(工程ロス)
            , act_data.defect_qty01       -- 不良数量01(不良)
            , act_data.qty                -- 送り数
            /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
            , act_data.tact               -- タクト
            /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
            /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
            , act_data.goodqty_zero_flg   -- 良品生産数0フラグ
            /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
          FROM
            ( SELECT
                  act_work.ccn            -- 会社コード
                , act_work.budget_group   -- 予算単位コード
                , act_work.item_type      -- 品目種別
                , act_work.prod_date      -- 生産日
                , act_work.function_      -- 工程コード
                , act_work.item           -- 品目
                , act_work.revision       -- 版数
                , SUM( act_work.in_out_qty01 )   AS in_out_qty01     -- 入出庫数01(セル受入、受入)
                , SUM( act_work.in_out_qty05 )   AS in_out_qty05     -- 入出庫数05(保留)
                , SUM( act_work.in_out_qty07 )   AS in_out_qty07     -- 入出庫数07(振替抜取)
                , SUM( act_work.in_out_qty09 )   AS in_out_qty09     -- 入出庫数09(転用)
                , SUM( act_work.act_qty01 )      AS act_qty01        -- 実績数量01(良品)
                , SUM( act_work.act_qty06 )      AS act_qty06        -- 実績数量06(消費)
                , SUM( act_work.issue_qty01 )    AS issue_qty01      -- 出庫数量01(引渡し数１)
                , SUM( act_work.issue_qty02 )    AS issue_qty02      -- 出庫数量02(引渡し数２)
                , SUM( act_work.issue_qty03 )    AS issue_qty03      -- 出庫数量03(引渡し数３)
                , SUM( act_work.issue_qty04 )    AS issue_qty04      -- 出庫数量04(引渡し数４)
                , SUM( act_work.issue_qty05 )    AS issue_qty05      -- 出庫数量05(引渡し数５)
                , SUM( act_work.loss_qty01 )     AS loss_qty01       -- ロス数量01(工程ロス)
                , SUM( act_work.defect_qty01 )   AS defect_qty01     -- 不良数量01(不良)
                , NVL( qty_data.qty, 0 )         AS qty              -- 送り数
                /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                , act_work.tact               -- タクト
                /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
                , act_work.goodqty_zero_flg                          -- 良品生産数0フラグ
                /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
              FROM
                ( SELECT
                      act.ccn            -- 会社コード
                    , act.budget_group   -- 予算単位コード
                    , act.item_type      -- 品目種別
                    , act.prod_date      -- 生産日
                    , act.function_      -- 工程コード
                    , act.in_function_   -- 内部工程コード
                    , act.item           -- 品目
                    , act.revision       -- 版数
                    , CASE WHEN act.function_ = c_fnc_code1 OR act.in_function_ IN ( c_in_fnc_code1, c_in_fnc_code2 )
                        THEN  /* 工程コード：テープ貼りの場合 または 内部工程コード：8ｾﾙ間【M】または 12ｾﾙ間【M】 */
                              0
                        ELSE  /* 上記以外の場合 */
                              SUM( act.in_out_qty01 )
                      END                       AS in_out_qty01     -- 入出庫数01(セル受入、受入)
                    , SUM( act.in_out_qty05 )   AS in_out_qty05     -- 入出庫数05(保留)
                    , SUM( act.in_out_qty06 )   AS in_out_qty06     -- 入出庫数05(保留復活)
                    , SUM( act.in_out_qty07 )   AS in_out_qty07     -- 入出庫数07(振替抜取)
                    , SUM( act.in_out_qty09 )   AS in_out_qty09     -- 入出庫数09(転用)
                    , SUM( act.act_qty01 )      AS act_qty01        -- 実績数量01(良品)
                    , CASE WHEN act.function_ IN ( c_fnc_code1, c_fnc_code3 )
                        THEN  /* 工程コード：テープ貼り または 造り溜め在庫の場合 */
                              0
                        ELSE  CASE act.in_function_
                                /* 内部工程コード：8ｾﾙ間【M】または 12ｾﾙ間【M】 */
                                WHEN c_in_fnc_code1 THEN 0
                                WHEN c_in_fnc_code2 THEN 0
                                /* 内部工程コード：8ｾﾙ間【ｾﾙ】または 12ｾﾙ間【ｾﾙ】 */
                                WHEN c_in_fnc_code3 THEN  SUM( act.act_qty06 )     -- 実績数量06(画面から取得した消費)
                                WHEN c_in_fnc_code4 THEN  SUM( act.act_qty06 )     -- 実績数量06(画面から取得した消費)
                                /* 上記以外 */
                                ELSE    SUM( act.act_qty01 )                -- 良品 + 保留 + 振替抜取 + 工程ロス + 不良
                                      + SUM( act.in_out_qty05 )
                                      + SUM( act.in_out_qty07 )
                                      + SUM( act.loss_qty01 )
                                      + SUM( act.defect_qty01 )
                              END
                      END                       AS act_qty06        -- 実績数量06(消費)
                    , SUM( act.issue_qty01 )    AS issue_qty01      -- 出庫数量01(引渡し数１)
                    , SUM( act.issue_qty02 )    AS issue_qty02      -- 出庫数量02(引渡し数２)
                    , SUM( act.issue_qty03 )    AS issue_qty03      -- 出庫数量03(引渡し数３)
                    , SUM( act.issue_qty04 )    AS issue_qty04      -- 出庫数量04(引渡し数４)
                    , SUM( act.issue_qty05 )    AS issue_qty05      -- 出庫数量05(引渡し数５)
                    , SUM( act.loss_qty01 )     AS loss_qty01       -- ロス数量01(工程ロス)
                    , SUM( act.defect_qty01 )   AS defect_qty01     -- 不良数量01(不良)
                    /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                    , head.tact                                      -- タクト
                    /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                    , CASE WHEN act.in_function_ IN ( c_in_fnc_code3, c_in_fnc_code4 )
                        THEN  /* 内部工程コード：8ｾﾙ間【ｾﾙ】または 12ｾﾙ間【ｾﾙ】 */
                              c_flg_y
                        ELSE  /* 上記以外の場合 */
                              NULL
                      END                       AS goodqty_zero_flg -- 良品生産数0フラグ
                  FROM
                    zv_c_u250d  head              -- [作業日報ヘッダ(充放電・2.7)]
                    INNER JOIN
                      zv_c_u251d  act             -- [作業日報完成実績情報(充放電・2.7)]
                      ON 
                            act.ccn          = head.ccn
                        AND act.budget_group = head.budget_group
                        /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                        AND act.item_type    = head.item_type
                        /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                        AND act.prod_date    = head.prod_date
                  WHERE
                        head.ccn       = p_ccn 
                    AND head.link_flg  = c_edit_target
                  GROUP BY
                      act.ccn
                    , act.budget_group
                    , act.item_type
                    , act.prod_date
                    , act.function_
                    , act.in_function_
                    , act.item
                    , act.revision
                    /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                    , head.tact
                    /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                ) act_work
                LEFT OUTER JOIN
                  ( SELECT
                        u236d.ccn
                      , u236d.ship_date
                      , u236d.budget_group_from
                      , u236d.type_
                      , u236d.item
                      , u236d.revision
                      , SUM( u236d.qty ) AS qty
                    FROM
                      zv_c_u236d  u236d       -- [作業日報出庫指示情報]
                      INNER JOIN
                        zv_c_u250d  head      -- [作業日報ヘッダ(充放電・2.7)]
                        ON
                              head.ccn          = u236d.ccn
                          AND head.budget_group = u236d.budget_group_from
                          /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                          AND head.item_type    = u236d.type_
                          /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                          AND head.prod_date    = u236d.ship_date
                    WHERE
                          head.ccn      = p_ccn
                      AND head.link_flg = c_edit_target
                    GROUP BY
                        u236d.ccn
                      , u236d.ship_date
                      , u236d.budget_group_from
                      , u236d.type_
                      , u236d.item
                      , u236d.revision
                ) qty_data
                ON 
                       qty_data.ccn       = act_work.ccn
                  AND  qty_data.ship_date = act_work.prod_date
                  AND  qty_data.budget_group_from = act_work.budget_group
                  AND  qty_data.type_     = act_work.item_type
                  AND  qty_data.item      = act_work.item
                  AND  qty_data.revision  = act_work.revision
              GROUP BY
                  act_work.ccn            -- 会社コード
                , act_work.budget_group   -- 予算単位コード
                , act_work.item_type      -- 品目種別
                , act_work.prod_date      -- 生産日
                , act_work.function_      -- 工程コード
                , act_work.item           -- 品目
                , act_work.revision       -- 版数
                , NVL( qty_data.qty, 0 )  -- 送り数
                /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                , act_work.tact           -- タクト
                /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
                , act_work.goodqty_zero_flg       -- 良品生産数0フラグ
                /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
            ) act_data
          )
          
          UNION ALL
          
          /*** 処理対象取得(不良・生産実績_充放電/日報以外) ***/
          ( SELECT
                tpep_mate_data.ccn             -- 会社コード
              , tpep_mate_data.budget_group    -- 予算単位コード
              , tpep_mate_data.item_type       -- 品目種別
              , tpep_mate_data.prod_date       -- 生産日
              , tpep_mate_data.function_       -- 工程コード
              , tpep_mate_data.item            -- 品目
              , tpep_mate_data.revision        -- 版数
              , tpep_mate_data.in_out_qty01    -- 入出庫数01(セル受入、受入)
              , tpep_mate_data.in_out_qty05    -- 入出庫数05(保留)
              , tpep_mate_data.in_out_qty07    -- 入出庫数07(振替抜取)
              , tpep_mate_data.in_out_qty09    -- 入出庫数09(転用)
              , tpep_mate_data.act_qty01       -- 実績数量01(良品)
              , tpep_mate_data.act_qty06       -- 実績数量06(消費)
              , tpep_mate_data.issue_qty01     -- 出庫数量01(引渡し数１)
              , tpep_mate_data.issue_qty02     -- 出庫数量02(引渡し数２)
              , tpep_mate_data.issue_qty03     -- 出庫数量03(引渡し数３)
              , tpep_mate_data.issue_qty04     -- 出庫数量04(引渡し数４)
              , tpep_mate_data.issue_qty05     -- 出庫数量05(引渡し数５)
              , tpep_mate_data.loss_qty01      -- ロス数量01(工程ロス)
              , tpep_mate_data.defect_qty01    -- 不良数量01(不良)
              , tpep_mate_data.qty             -- 送り数
              /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
              , tpep_mate_data.tact            -- タクト
              /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
              /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
              , tpep_mate_data.goodqty_zero_flg   -- 良品生産数0フラグ
              /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
            FROM
              ( SELECT
                    tpep_mate_work.ccn                        -- 会社コード
                  , tpep_mate_work.budget_group               -- 予算単位コード
                  , tpep_mate_work.item_type                  -- 品目種別
                  , tpep_mate_work.prod_date                  -- 生産日
                  , tpep_mate_work.function_                  -- 工程コード
                  , tpep_mate_work.item                       -- 品目
                  , tpep_mate_work.revision                   -- 版数
                  , tpep_mate_work.in_out_qty01               -- 入出庫数01(セル受入、受入)
                  , tpep_mate_work.in_out_qty05               -- 入出庫数05(保留)
                  , tpep_mate_work.in_out_qty07               -- 入出庫数07(振替抜取)
                  , tpep_mate_work.in_out_qty09               -- 入出庫数09(転用)
                  , tpep_mate_work.act_qty01                  -- 実績数量01(良品)
                  , SUM( tpep_mate_work.act_qty06 )    AS act_qty06         -- 実績数量06(消費)
                  , tpep_mate_work.issue_qty01                -- 出庫数量01(引渡し数１)
                  , tpep_mate_work.issue_qty02                -- 出庫数量02(引渡し数２)
                  , tpep_mate_work.issue_qty03                -- 出庫数量03(引渡し数３)
                  , tpep_mate_work.issue_qty04                -- 出庫数量04(引渡し数４)
                  , tpep_mate_work.issue_qty05                -- 出庫数量05(引渡し数５)
                  , tpep_mate_work.loss_qty01                 -- ロス数量01(工程ロス)
                  , tpep_mate_work.defect_qty01               -- 不良数量01(不良)
                  , tpep_mate_work.qty                        -- 送り数
                  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                  , tpep_mate_work.tact                       -- タクト
                  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                  /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
                  , tpep_mate_work.goodqty_zero_flg           -- 良品生産数0フラグ
                  /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
                FROM
                  ( SELECT
                        tpep_mate_data.ccn                             -- 会社コード
                      , tpep_mate_data.budget_group                    -- 予算単位コード
                      , tpep_mate_data.item_type                       -- 品目種別
                      , tpep_mate_data.prod_date                       -- 生産日
                      , tpep_mate_data.hpl_seq                         -- 電池区分順序
                      , tpep_mate_data.function_                       -- 工程コード
                      , tpep_mate_data.item                            -- 品目
                      , tpep_mate_data.revision                        -- 版数
                      , tpep_mate_data.in_out_qty01                    -- 入出庫数01(セル受入、受入)
                      , 0       AS in_out_qty05                        -- 入出庫数05(保留)
                      , 0       AS in_out_qty07                        -- 入出庫数07(振替抜取)
                      , 0       AS in_out_qty09                        -- 入出庫数09(転用)
                      , 0       AS act_qty01                           -- 実績数量01(良品)
                      , NVL( tpep_make_data.act_qty06, 0 ) AS act_qty06    -- 実績数量06(消費)
                      , 0       AS issue_qty01                         -- 出庫数量01(引渡し数１)
                      , 0       AS issue_qty02                         -- 出庫数量02(引渡し数２)
                      , 0       AS issue_qty03                         -- 出庫数量03(引渡し数３)
                      , 0       AS issue_qty04                         -- 出庫数量04(引渡し数４)
                      , 0       AS issue_qty05                         -- 出庫数量05(引渡し数５)
                      , 0       AS loss_qty01                          -- ロス数量01(工程ロス)
                      , 0       AS defect_qty01                        -- 不良数量01(不良)
                      , 0       AS qty                                 -- 送り数
                      /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                      , tpep_mate_data.tact                            -- タクト
                      /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                      /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
                      , NULL    AS goodqty_zero_flg                    -- 良品生産数0フラグ
                      /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
                    FROM
                      /*** セル間溶接の材料使用量の実績 ***/
                      ( SELECT
                            act.ccn                       -- 会社コード
                          , act.budget_group              -- 予算単位コード
                          , act.item_type                 -- 品目種別
                          , act.prod_date                 -- 生産日
                          , act.hpl_seq                   -- 電池区分順序
                          , c_fnc_code1               AS function_         -- 工程コード(固定値:テープ貼り)
                          , act.in_function_              -- 内部工程コード
                          , act.item                      -- 品目
                          , act.revision                  -- 版数
                          ,   SUM( act.issue_qty01 )
                            + SUM( act.issue_qty02 )
                            + SUM( act.issue_qty03 )
                            + SUM( act.issue_qty04 )
                            + SUM( act.issue_qty05 ) AS in_out_qty01      -- セル間溶接の引渡し数１～５の合計をテープ貼り工程を受入数とする
                          /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                          , head.tact                     -- タクト
                          /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                        FROM
                          zv_c_u250d  head          -- [作業日報ヘッダ(充放電・2.7)]
                          INNER JOIN
                            zv_c_u251d  act         -- [作業日報完成実績情報(充放電・2.7)]
                            ON 
                                  act.ccn          = head.ccn
                              AND act.budget_group = head.budget_group
                              /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                              AND act.item_type    = head.item_type
                              /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                              AND act.prod_date    = head.prod_date
                        WHERE
                              head.ccn         = p_ccn
                          AND head.link_flg    = c_edit_target
                          AND act.in_function_ IN ( c_in_fnc_code1, c_in_fnc_code2 )       -- 内部工程コード：8ｾﾙ間【M】または 12ｾﾙ間【M】
                        GROUP BY
                            act.ccn                       -- 会社コード
                          , act.budget_group              -- 予算単位コード
                          , act.item_type                 -- 品目種別
                          , act.prod_date                 -- 生産日
                          , act.hpl_seq                   -- 電池区分順序
                          , c_fnc_code1                   -- 工程コード(固定値:テープ貼り)
                          , act.in_function_              -- 内部工程コード
                          , act.item                      -- 品目
                          , act.revision                  -- 版数
                          /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                          , head.tact                     -- タクト
                          /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                      ) tpep_mate_data
                      LEFT OUTER JOIN
                        ( SELECT
                              act.ccn                       -- 会社コード
                            , act.budget_group              -- 予算単位コード
                            , act.item_type                 -- 品目種別
                            , act.prod_date                 -- 生産日
                            , act.hpl_seq                   -- 電池区分順序
                            , act.function_                 -- 工程コード
                            , CASE WHEN act.in_function_ IN ( c_in_fnc_code5, c_in_fnc_code6 )  -- 内部工程コードが8テープの場合は8ｾﾙ間【M】それ以外は12ｾﾙ間【M】
                                THEN  c_in_fnc_code1
                                ELSE  c_in_fnc_code2
                              END                         AS mate_in_function_ -- 前工程の内部工程コード(材料）
                            , act.item                      -- 品目
                            , act.revision                  -- 版数
                            ,   SUM( act.in_out_qty05 )
                              + SUM( act.act_qty01 )
                              + SUM( act.in_out_qty07 )
                              + SUM( act.loss_qty01 )
                              + SUM( act.defect_qty01 )   AS act_qty06   -- 保留 + 良品 + 振替抜取 + 工程ロス + 不良(テープ貼りの仕掛総生産数)を 消費とする
                          FROM
                            zv_c_u250d  head
                            INNER JOIN zv_c_u251d  act
                              ON 
                                    act.ccn          = head.ccn
                                AND act.budget_group = head.budget_group
                                /* 2015-04-21  FW)YONEYAMA  add-start     V1.006 */
                                AND act.item_type    = head.item_type
                                /* 2015-04-21  FW)YONEYAMA  add-end       V1.006 */
                                AND act.prod_date    = head.prod_date
                          WHERE
                                head.ccn         = p_ccn
                            AND head.link_flg    = c_edit_target
                            AND act.function_ IN ( c_fnc_code1 )        -- 工程コード：テープ貼り
                        GROUP BY
                              act.ccn                       -- 会社コード
                            , act.budget_group              -- 予算単位コード
                            , act.item_type                 -- 品目種別
                            , act.prod_date                 -- 生産日
                            , act.hpl_seq                   -- 電池区分順序
                            , act.function_                 -- 工程コード
                            , CASE WHEN act.in_function_ IN ( c_in_fnc_code5, c_in_fnc_code6 )  -- 内部工程コードが8テープの場合は8ｾﾙ間【M】それ以外は12ｾﾙ間【M】
                                THEN  c_in_fnc_code1
                                ELSE  c_in_fnc_code2
                              END                           -- 前工程の内部工程コード(材料）
                            , act.item                      -- 品目
                            , act.revision                  -- 版数
                      ) tpep_make_data
                        ON
                              tpep_make_data.ccn               = tpep_mate_data.ccn               -- 会社コード
                          AND tpep_make_data.budget_group      = tpep_mate_data.budget_group      -- 予算単位コード
                          AND tpep_make_data.item_type         = tpep_mate_data.item_type         -- 品目種別
                          AND tpep_make_data.prod_date         = tpep_mate_data.prod_date         -- 生産日
                          AND tpep_make_data.hpl_seq           = tpep_mate_data.hpl_seq           -- 電池区分順序
                          AND tpep_make_data.function_         = tpep_mate_data.function_         -- 工程コード
                          AND tpep_make_data.mate_in_function_ = tpep_mate_data.in_function_      -- 前工程の内部工程コード(材料)
                  ) tpep_mate_work
                GROUP BY
                    tpep_mate_work.ccn                        -- 会社コード
                  , tpep_mate_work.budget_group               -- 予算単位コード
                  , tpep_mate_work.item_type                  -- 品目種別
                  , tpep_mate_work.prod_date                  -- 生産日
                  , tpep_mate_work.function_                  -- 工程コード
                  , tpep_mate_work.item                       -- 品目
                  , tpep_mate_work.revision                   -- 版数
                  , tpep_mate_work.in_out_qty01               -- 入出庫数01(セル受入、受入)
                  , tpep_mate_work.in_out_qty05               -- 入出庫数05(保留)
                  , tpep_mate_work.in_out_qty07               -- 入出庫数07(振替抜取)
                  , tpep_mate_work.in_out_qty09               -- 入出庫数09(転用)
                  , tpep_mate_work.act_qty01                  -- 実績数量01(良品)
                  , tpep_mate_work.issue_qty01                -- 出庫数量01(引渡し数１)
                  , tpep_mate_work.issue_qty02                -- 出庫数量02(引渡し数２)
                  , tpep_mate_work.issue_qty03                -- 出庫数量03(引渡し数３)
                  , tpep_mate_work.issue_qty04                -- 出庫数量04(引渡し数４)
                  , tpep_mate_work.issue_qty05                -- 出庫数量05(引渡し数５)
                  , tpep_mate_work.loss_qty01                 -- ロス数量01(工程ロス)
                  , tpep_mate_work.defect_qty01               -- 不良数量01(不良)
                  , tpep_mate_work.qty                        -- 送り数
                  /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
                  , tpep_mate_work.tact                       -- タクト
                  /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
                  /* 2015-03-16  FW)YONEYAMA  add-start     V1.004 */
                  , tpep_mate_work.goodqty_zero_flg           -- 良品生産数0フラグ
                  /* 2015-03-16  FW)YONEYAMA  add-end       V1.004 */
              ) tpep_mate_data
          )
    ) act_all_data
      ON(
            e225.ccn             = act_all_data.ccn
        AND e225.budget_group    = act_all_data.budget_group
        /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
        AND e225.line            = c_line
        /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
        AND e225.function_       = act_all_data.function_
        AND e225.prod_date       = act_all_data.prod_date
        AND e225.item            = act_all_data.item
        AND e225.revision        = act_all_data.revision
        AND e225.item_type       = act_all_data.item_type
    )
  WHEN MATCHED THEN
    UPDATE SET
      /* 2015-03-16  FW)YONEYAMA  update-start  V1.004 */
      --  good_qty             =   act_all_data.act_qty01
      --                         + act_all_data.in_out_qty05
      --                         + act_all_data.in_out_qty07
        good_qty             = CASE WHEN act_all_data.goodqty_zero_flg = c_flg_y     -- 良品生産数0フラグ = 'Y'の場合は0を設定
                                 THEN   0
                                 ELSE   act_all_data.act_qty01
                                      + act_all_data.in_out_qty05
                                      + act_all_data.in_out_qty07
                               END                                -- 良品生産数(良品 + 保留 + 振替抜取) 
      /* 2015-03-16  FW)YONEYAMA  update-end    V1.004 */
      , function_loss_qty    = act_all_data.loss_qty01            -- 工程ロス数
      , loss_defect_qty      = act_all_data.defect_qty01          -- 不良ロス数
      , trans_issue_qty      = act_all_data.in_out_qty07          -- 振替抜取
      , acceptance_qty       = act_all_data.in_out_qty01          -- 引受数
      , move_receipt_qty     = CASE WHEN act_all_data.in_out_qty09 > 0          -- 移動入庫数
                                 THEN  act_all_data.in_out_qty09
                                 ELSE  0
                               END
      , move_issue_qty       = CASE WHEN act_all_data.in_out_qty09 < 0          -- 移動出庫数
                                 THEN  act_all_data.in_out_qty09 * -1
                                 ELSE  0
                               END
      , delivery_qty         = CASE WHEN act_all_data.function_ = c_fnc_code3   -- 引渡し数
                                 THEN  act_all_data.qty
                                 ELSE    act_all_data.issue_qty01
                                       + act_all_data.issue_qty02
                                       + act_all_data.issue_qty03
                                       + act_all_data.issue_qty04
                                       + act_all_data.issue_qty05
                               END
      , consumption          = act_all_data.act_qty06                           -- 消費
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
      , tact                 = CASE WHEN act_all_data.function_ = c_fnc_code4
                                 THEN  act_all_data.tact    -- コバルト工程のみタクトを設定
                                 ELSE  0
                               END                                              -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
      , lock_date            = TRUNC(SYSDATE)
      , lock_time            = TO_CHAR(SYSDATE , 'HH24MISS')
      , update_dtm           = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , update_program       = c_program_name
      , update_id            = c_resource_id
  WHEN NOT MATCHED THEN
    INSERT (
        e225.ccn                   -- 会社コード
      , e225.budget_group          -- 予算単位コード
      /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
      , e225.line
      /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
      , e225.function_             -- 工程コード
      , e225.prod_date             -- 生産日
      , e225.item                  -- 品目
      , e225.revision              -- 版数
      , e225.item_type             -- 品種タイプ
      , e225.good_qty              -- 良品生産数
      , e225.function_loss_qty     -- 工程ロス数
      , e225.loss_defect_qty       -- 不良ロス数
      , e225.trans_issue_qty       -- 振替出庫数
      , e225.acceptance_qty        -- 引受数
      , e225.move_receipt_qty      -- 移動入庫数
      , e225.move_issue_qty        -- 移動出庫数
      , e225.delivery_qty          -- 引渡し数
      , e225.consumption           -- 消費
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
      , e225.tact                  -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
      , e225.lock_date             -- タイムスタンプ日付
      , e225.lock_time             -- タイムスタンプ時刻
      , e225.insert_dtm            -- データ登録日時
      , e225.insert_program        -- データ登録元プログラム
      , e225.insert_id             -- データ登録元リソース
      , e225.update_dtm            -- データ更新日時
      , e225.update_program        -- データ更新元プログラム
      , e225.update_id             -- データ更新元リソース
    )
    VALUES (
        act_all_data.ccn                     -- 会社コード
      , act_all_data.budget_group            -- 予算単位コード
      /* 2015-02-02  FW)YONEYAMA  add-start  V1.003 */
      , c_line
      /* 2015-02-02  FW)YONEYAMA  add-end    V1.003 */
      , act_all_data.function_               -- 工程コード
      , act_all_data.prod_date               -- 生産日
      , act_all_data.item                    -- 品目
      , act_all_data.revision                -- 版数
      , act_all_data.item_type               -- 品種タイプ
      /* 2015-03-16  FW)YONEYAMA  update-start  V1.004 */
      --,   act_all_data.act_qty01
      --  + act_all_data.in_out_qty05
      --  + act_all_data.in_out_qty07
      , CASE WHEN act_all_data.goodqty_zero_flg = c_flg_y -- 良品生産数0フラグ = 'Y'の場合は0を設定
          THEN   0
          ELSE   act_all_data.act_qty01
               + act_all_data.in_out_qty05
               + act_all_data.in_out_qty07
        END                                  -- 良品生産数(良品 + 保留 + 振替抜取) 
      /* 2015-03-16  FW)YONEYAMA  update-end    V1.004 */
      , act_all_data.loss_qty01              -- 工程ロス数
      , act_all_data.defect_qty01            -- 不良ロス数
      , act_all_data.in_out_qty07            -- 振替出庫数
      , act_all_data.in_out_qty01            -- 引受数
      , CASE WHEN act_all_data.in_out_qty09 > 0          -- 振替入庫数
          THEN  act_all_data.in_out_qty09
          ELSE  0
        END
      , CASE WHEN act_all_data.in_out_qty09 < 0          -- 振替出庫数
          THEN  act_all_data.in_out_qty09 * -1
          ELSE  0
        END
      , CASE WHEN act_all_data.function_ = c_fnc_code3   -- 引渡し数
          THEN  act_all_data.qty
          ELSE    act_all_data.issue_qty01
                + act_all_data.issue_qty02
                + act_all_data.issue_qty03
                + act_all_data.issue_qty04
                + act_all_data.issue_qty05
        END
      , act_all_data.act_qty06                           -- 消費
      /* 2015-08-21  FW)YONEYAMA  add-start     V1.008 */
      , CASE WHEN act_all_data.function_ = c_fnc_code4
          THEN  act_all_data.tact    -- コバルト工程のみタクトを設定
          ELSE  0
        END                                              -- タクト
      /* 2015-08-21  FW)YONEYAMA  add-end       V1.008 */
      , TRUNC(SYSDATE)
      , TO_CHAR(SYSDATE , 'HH24MISS')
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , c_program_name
      , c_resource_id
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
      , c_program_name
      , c_resource_id
    )
    ;

  g_buffer := '充放電工程別生産実績[C_E225D]へ追加(更新)件数：' || TO_CHAR(SQL%ROWCOUNT) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 充放電工程別生産実績更新エラー
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0184, c_message_E0184);
    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_e225d;


/* 2014-11-26  FW)YONEYAMA  add-start     V1.002 */
/*******************************************************************************
  タイプ : プロシジャ
  機能   : 2.7L転用履歴作成処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、
           [peve入出庫履歴]に2.7Lを転用したデータ(出庫履歴・入庫履歴)を追加する。
  名前   : pr_add_divert_data
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn        : IN  会社コード
*******************************************************************************/
PROCEDURE pr_add_divert_data(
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
  g_active_proc := 'pr_add_divert_data';
  
  -- peve入出庫履歴削除処理
  pr_delete_c206d( p_ccn );
  
  -- 2.7L転用データの取得とpeve入出庫履歴のデータ作成
  FOR rec_peve_add_data IN cur_peve_add_data (
     p_ccn
  )
  LOOP
    
    IF rec_peve_add_data.in_out_qty09 > 0 THEN
      /* 品番振替（入庫）の履歴作成 */
      
      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(   p_ccn
                                  , rec_peve_add_data.mas_loc
                                  , c_num_type2
                                  , rec_peve_add_data.prod_date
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
      v_c206d_data.ccn               := rec_peve_add_data.ccn;             -- 会社コード
      v_c206d_data.mas_loc           := rec_peve_add_data.mas_loc;         -- マスタLOC
      v_c206d_data.rec_iss_no        := v_rec_iss_no;                      -- 入出庫履歴No
      v_c206d_data.item              := rec_peve_add_data.item;            -- 品番
      v_c206d_data.revision          := rec_peve_add_data.revision;        -- 版数
      v_c206d_data.budget_group      := rec_peve_add_data.budget_group;    -- 予算単位
      v_c206d_data.posting_date      := rec_peve_add_data.prod_date;       -- 入出庫日付
      v_c206d_data.reason            := c_reason_item_in;                  -- 理由
      v_c206d_data.in_out_code       := c_in_out_code_in;                  -- 入出庫コード
      v_c206d_data.stock_um          := rec_peve_add_data.stock_um;        -- 在庫単位
      v_c206d_data.stock_qty         :=   rec_peve_add_data.in_out_qty09
                                        * rec_peve_add_data.scalar;         -- 入出庫数（在庫単位）
      v_c206d_data.buy_um            := rec_peve_add_data.buy_um;          -- 購買単位
      v_c206d_data.buy_qty           := rec_peve_add_data.in_out_qty09;    -- 購買単位入出庫数
      
    ELSE
       /* 品番振替（出庫）の履歴作成 */
       
      -- 入出庫履歴No取得
      C_X9129Q.pr_get_rec_iss_no(   p_ccn
                                  , rec_peve_add_data.mas_loc
                                  , c_num_type1
                                  , rec_peve_add_data.prod_date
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
      v_c206d_data.ccn               := rec_peve_add_data.ccn;             -- 会社コード
      v_c206d_data.mas_loc           := rec_peve_add_data.mas_loc;         -- マスタLOC
      v_c206d_data.rec_iss_no        := v_rec_iss_no;                      -- 入出庫履歴No
      v_c206d_data.item              := rec_peve_add_data.item;            -- 品番
      v_c206d_data.revision          := rec_peve_add_data.revision;        -- 版数
      v_c206d_data.budget_group      := rec_peve_add_data.budget_group;    -- 予算単位
      v_c206d_data.posting_date      := rec_peve_add_data.prod_date;       -- 入出庫日付
      v_c206d_data.reason            := c_reason_item_out;                 -- 理由
      v_c206d_data.in_out_code       := c_in_out_code_out;                 -- 入出庫コード
      v_c206d_data.stock_um          := rec_peve_add_data.stock_um;        -- 在庫単位
      v_c206d_data.stock_qty         :=   rec_peve_add_data.in_out_qty09
                                        * rec_peve_add_data.scalar
                                        * -1;                              -- 入出庫数（在庫単位）
      v_c206d_data.buy_um            := rec_peve_add_data.buy_um;          -- 購買単位
      v_c206d_data.buy_qty           :=   rec_peve_add_data.in_out_qty09
                                        * -1;                              -- 購買単位入出庫数
    END IF;
    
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
    pr_regist_c206d( v_c206d_data );
  
  END LOOP;
  
  g_buffer := 'peve入出庫履歴[C_C206D]追加件数：' || TO_CHAR(v_c206d_cnt) || '件';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシジャ名を復元
  g_active_proc := v_save_active_proc;
    
  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    RAISE;

END pr_add_divert_data;


/*******************************************************************************
  タイプ : プロシジャ
  機能   : peve入出庫履歴削除処理
  概要   : 反映処理中（連携フラグ＝"2"）のデータを検索して、
           [peve入出庫履歴]の理由が"品番振替(入庫)","品番振替(出庫)"のレコードを削除する。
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
    c_c206d  peve
  WHERE
        (   peve.ccn
          , peve.budget_group
          , peve.posting_date
        ) IN 
        ( SELECT DISTINCT
              head.ccn             -- 会社コード
            , head.budget_group    -- 予算単位コード
            , head.prod_date       -- 生産日
          FROM
            zv_c_u250d  head
          WHERE
                head.ccn      = p_ccn 
            AND head.link_flg = c_edit_target
        )                           
    AND peve.reason IN ( c_reason_item_in, c_reason_item_out )   -- 理由：品番振替(入庫)・品番振替（出庫）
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
  名前   : pr_regist_c206d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_c206d      : [peve入出庫履歴]のレコード
*******************************************************************************/
PROCEDURE pr_regist_c206d(
    p_c206d     IN  c_c206d%ROWTYPE
  )
IS
  v_save_active_proc  CHAR(30);                 -- 退避実行中プロシジャ名
BEGIN

  -- 実行中プロシジャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_regist_c206d';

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
        p_c206d.ccn                   -- 会社コード
      , p_c206d.mas_loc               -- マスタLOC
      , p_c206d.rec_iss_no            -- 入出庫履歴No
      , p_c206d.item                  -- 品目
      , p_c206d.revision              -- 版数
      , p_c206d.budget_group          -- 予算単位コード
      , p_c206d.posting_date          -- 入出庫日付
      , p_c206d.reason                -- 理由
      , p_c206d.in_out_code           -- 入出庫コード
      , p_c206d.stock_um              -- 在庫単位
      , p_c206d.stock_qty             -- 入出庫数
      , p_c206d.buy_um                -- 購買単位
      , p_c206d.buy_qty               -- 購買単位入出庫数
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

END pr_regist_c206d;
/* 2014-11-26  FW)YONEYAMA  add-end       V1.002 */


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

    -- 収支表テーブル作成（仕掛品-充放電）を呼ぶ
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, '収支表テーブル作成（仕掛品-充放電）を呼ぶ');
    v_ret:= C_E0515Q.FN_MAIN(p_ccn, p_execute_datetime, rec.budget_group);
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
  機能   : 正規テーブルへの反映済み更新処理
  概要   : 日報ヘッダの連携フラグを 反映中から連携対象外に更新（c_edit_target →  c_no_link ）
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
  g_active_proc      := 'pr_regist_target20';

  UPDATE
    zv_c_u250d head
  SET
      head.link_flg       = c_no_link
    , head.lock_date      = TRUNC(SYSDATE)
    , head.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')
    , head.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
    , head.update_program = c_program_name
    , head.update_id      = c_resource_id
  WHERE
        head.link_flg  = c_edit_target
    AND head. ccn      = p_ccn
  ;

  g_buffer := '連携フラグ更新(2 → 0)：' || TO_CHAR( SQL%ROWCOUNT) || '件';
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


END C_E0321Q;
/
