CREATE OR REPLACE PACKAGE C_S0101Q AS
/****************************************************************************************
  タイプ : パッケージ
  機能   : 手配マスタ作成
  概要   : 部品表を展開し、手配マスタワークへ登録する。
  名前   : C_S0101Q
  履歴   :
    2017-10-01  FJ)ITO      新規作成  V1.00
    2018-02-01  FJ)TATAMI   変更      V1.01   未紐付け時のデフォルト値を動的取得に変更
    2018-02-13  FJ)YONEYAMA 変更      V2.00   コミットなしの主処理を追加
****************************************************************************************/

  -- 手配マスタ作成
  PROCEDURE pr_s0101q_main(
      p_job_code        IN   VARCHAR2
    , p_batch_date      IN   VARCHAR2
    , p_log_directory   IN   VARCHAR2
    , p_user_id         IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_process_id      IN   VARCHAR2
    , p_mas_loc         IN   VARCHAR2
    , p_item            IN   VARCHAR2
    , p_revision        IN   VARCHAR2
    , p_budget_group    IN   VARCHAR2
    , p_recv            IN   VARCHAR2
    , p_effdate         IN   DATE
    , p_message_cd      OUT  VARCHAR2
    , p_result          OUT  VARCHAR2
  );
  
  -- 主処理
  PROCEDURE pr_main(
      p_process_id      IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_item            IN   VARCHAR2
    , p_revision        IN   VARCHAR2
    , p_effdate         IN   DATE
    , p_mas_loc         IN   VARCHAR2
    , p_budget_group    IN   VARCHAR2
    , p_recv            IN   VARCHAR2
    , p_user_id         IN   VARCHAR2
    );
  
  /* 2018-02-13  FJ)YONEYAMA  add-start     V2.000 */
  -- 主処理(コミットなし）
  PROCEDURE pr_sub_main(
      p_process_id      IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_item            IN   VARCHAR2
    , p_revision        IN   VARCHAR2
    , p_effdate         IN   DATE
    , p_mas_loc         IN   VARCHAR2
    , p_budget_group    IN   VARCHAR2
    , p_recv            IN   VARCHAR2
    , p_user_id         IN   VARCHAR2
  );
  /* 2018-02-13  FJ)YONEYAMA  add-end       V2.000 */

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_S0101Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0101Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_S0101Q';
--  c_resource_id             CONSTANT VARCHAR2(3) := 'BAT';

  c_log_ext                 CONSTANT VARCHAR2(4) := '.log';
  c_messageid_start         CONSTANT VARCHAR2(5) := 'X001I';  -- 処理開始
  c_messageid_normal_end    CONSTANT VARCHAR2(5) := 'X002I';  -- 正常終了
  c_messageid_abort_end     CONSTANT VARCHAR2(5) := 'X009E';  -- 異常終了
  c_messageid_syserr        CONSTANT VARCHAR2(5) := 'X999E';  -- システムエラー
  c_messageid_freemsg       CONSTANT VARCHAR2(5) := 'X000I';  -- フリーメッセージ用

  -- エラーメッセージ定義
  c_messageid_E0339         CONSTANT VARCHAR2(5)   := 'E0339';
  c_message_E0339           CONSTANT VARCHAR2(200) := '必須パラメタが設定されていません。';
  c_messageid_E0301         CONSTANT VARCHAR2(5)   := 'E0301';
  c_message_E0301           CONSTANT VARCHAR2(100) := '手配マスタワーク作成処理でエラーが発生しました。';

  c_notset_flg_TRUE         CONSTANT VARCHAR2(1) := 'Y'; --手配マスタ未設定
  c_notset_flg_FALSE        CONSTANT VARCHAR2(1) := ' '; --手配マスタ設定済み

  c_glovia_null_string      CONSTANT VARCHAR2(1) := ' ';      -- 空値

  c_ret_code_ok             CONSTANT NUMBER(3)   := 0;        -- 正常終了
  c_ret_code_error          CONSTANT NUMBER(3)   := 100;      -- 異常終了

 ----------------------------
  -- グローバルカーソル定義
  ----------------------------

  -- 部品表ワークを検索するカーソル
  CURSOR cur_bom_down(
        x_process_id         VARCHAR2
      , x_ccn                VARCHAR2
      , x_mas_loc            VARCHAR2
    )
  IS
    SELECT 
                    mlb.ITEM                                  --  品番
                  , mlb.REVISION                              --  版数
                  , mlb.SML_BOM_KEY                           --  構成順（部品表ワークキー）
                  , itc.MAKE                                  --  購買内製区分
                  , a105.DIRECT_DIV                           --  直材フラグ
                  , itm.DESCRIPTION                           --  品名
                  , CASE
                      WHEN  a105.ACM_QTY > 99999 THEN 99999
                      ELSE  a105.ACM_QTY
                      END AS ACM_QTY                          --  収容数
                  , CASE NVL( iml.VENDOR, ' ' )
                      WHEN ' ' THEN itc.VENDOR
                      ELSE iml.VENDOR
                      END AS VENDOR                           --  仕入先コード
                  , NVL( a106.RUIBETSU, ' ' )      AS RUIBETSU          --  類別
                  , NVL( itcc.cust_supplied, ' ' ) AS cust_supplied     --  自支給区分
    FROM
                    s_mlbom   mlb
    INNER JOIN
                    item_ccn  itc
      ON
                    itc.CCN         =   x_ccn
                AND itc.ITEM        =   mlb.item
                AND itc.REVISION    =   mlb.revision
    INNER JOIN
                    C_A105D   a105
      ON
                    a105.CCN        =   itc.CCN 
                AND a105.ITEM       =   itc.ITEM
                AND a105.REVISION   =   itc.REVISION
    LEFT OUTER JOIN
                    C_A106D   a106
      ON
                    a106.CCN        =   itc.CCN
                AND a106.ITEM       =   itc.ITEM
                AND a106.REVISION   =   itc.REVISION
    LEFT OUTER JOIN
                    itccnadd   itcc
      ON
                    itcc.CCN        =   itc.CCN
                AND itcc.ITEM       =   itc.ITEM
                AND itcc.REVISION   =   itc.REVISION
    LEFT JOIN
                    item      itm
      ON
                    itm.ITEM        =   itc.item
                AND itm.REVISION    =   itc.revision
    LEFT JOIN
                    itmmlccn  iml
      ON
                    iml.CCN         =   itc.CCN 
                AND iml.ITEM        =   itc.item
                AND iml.REVISION    =   itc.revision
                AND iml.MAS_LOC     =   x_mas_loc
    WHERE
                    mlb.PROCESS_ID  =   x_process_id
                AND mlb.LVL_        <>  0
    ORDER BY
                    mlb.SML_BOM_KEY
  ;

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_execute_datetime       VARCHAR2(14);
  g_buffer                 VARCHAR2(1024);             -- 作業領域

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  /* 2018-02-13  FJ)YONEYAMA  add-start     V2.000 */
  -- [部品表ワーク削除(コミットなし)]を実行する（[S_MLBOM]を削除する)
  PROCEDURE pr_delete_sub_mlbom(
      p_process_id  IN  VARCHAR2
  );
  /* 2018-02-13  FJ)YONEYAMA  add-end       V2.000 */
  
  -- 手配マスタワーク情報削除
  PROCEDURE pr_delete_s301d(
      p_process_id  IN  VARCHAR2
    );

  -- 納入先工区を取得
  PROCEDURE pr_get_delv_factory_div(
        p_ccn                       IN  VARCHAR2
      , p_mas_loc                   IN  VARCHAR2
      , p_default_delv_factory_div  OUT VARCHAR2
    );

  -- [部品表正展開(C_X9112Q)]を実行する（[S_MLBOM]に展開情報を作成する)
  PROCEDURE pr_create_bomdown(
      p_process_id  IN  VARCHAR2
    , p_ccn         IN  VARCHAR2
    , p_item        IN  VARCHAR2
    , p_revision    IN  VARCHAR2
    , p_effdate     IN  DATE
    );

  -- [部品表ワーク削除(DELMLBOM)]を実行する（[S_MLBOM]を削除する)
  PROCEDURE pr_delete_mlbom(
      p_process_id  IN  VARCHAR2
    );

  -- [部品表正展開ワーク(S_MLBOM)]を検索し、手配マスタワーク(C_S301D)を作成する
  PROCEDURE pr_create_s301d(
        p_process_id        IN  VARCHAR2
      , p_ccn               IN  VARCHAR2
      , p_effdate           IN  DATE
      , p_mas_loc           IN  VARCHAR2
      , p_budget_group      IN  VARCHAR2
      , p_recv              IN  VARCHAR2
      , p_delv_factory_div  IN  VARCHAR2
      , p_user_id           IN  VARCHAR2
    );

  -- [手配マスタワーク]に１件追加する
  PROCEDURE pr_add_s301d(
    p_s301d         IN c_s301d%ROWTYPE
    );

  FUNCTION pf_search_s101d_1(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_search_s101d_2(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_search_s101d_3(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_search_s101d_4(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_search_s101d_5(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_search_s101d_6(
      p_process_id   IN  VARCHAR2
    , p_ccn          IN  VARCHAR2
    , p_effdate      IN  DATE
    , p_item         IN  VARCHAR2
    , p_revision     IN  VARCHAR2
    , p_mas_loc      IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_recv         IN  VARCHAR2
    , p_bom_seq_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_ins_count    IN OUT NUMBER
    ) RETURN BOOLEAN;

  FUNCTION pf_add_s301d_by_noreference(
        p_process_id        IN      VARCHAR2
      , p_ccn               IN      VARCHAR2
      , p_effdate           IN      DATE
      , p_item              IN      VARCHAR2
      , p_revision          IN      VARCHAR2
      , p_description       IN      VARCHAR2
      , p_acm_qty           IN      NUMBER
      , p_vendor            IN      VARCHAR2
      , p_mas_loc           IN      VARCHAR2
      , p_budget_group      IN      VARCHAR2
      , p_recv              IN      VARCHAR2
      , p_bom_seq_key       IN      VARCHAR2
      , p_ruibetsu          IN      VARCHAR2
      , p_cust_supplied     IN      VARCHAR2
      , p_delv_factory_div  IN      VARCHAR2
      , p_user_id           IN      VARCHAR2
      , p_ins_count         IN  OUT NUMBER
    ) RETURN BOOLEAN;

  PROCEDURE pr_set_s301_by_s101_match(
      p_process_id   IN  VARCHAR2
    , p_sml_bom_key  IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_s101d        IN  c_s101d%ROWTYPE
    , p_s301d        OUT c_s301d%ROWTYPE
   ) ;


  PROCEDURE pr_set_s301_by_s101_reference(
      p_process_id   IN  VARCHAR2
    , p_sml_bom_key  IN  VARCHAR2
    , p_budget_group IN  VARCHAR2
    , p_user_id      IN  VARCHAR2
    , p_s101d        IN  c_s101d%ROWTYPE
    , p_s301d        OUT c_s301d%ROWTYPE
   ) ;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 手配マスタワーク処理
  概要   : バッチログの出力と主処理の呼出しを行う。
  名前   : pr_s0101q_main
  戻り値 : なし
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code         : IN   ジョブコード
    p_batch_date       : IN   バッチ実行日時
    p_log_directory    : IN   ログディレクトリ
    p_ccn              : IN   会社コード
    p_process_id       : IN   プロセスID
    p_mas_loc          : IN   マスタLOC
    p_item             : IN   品番
    p_revision         : IN   版数
    p_budget_group     : IN   予算単位
    p_recv             : IN   受入
    p_effdate          : IN   有効日
    p_user_id          : IN   ユーザID
    p_result           : OUT  処理結果コード
    p_message_cd       : OUT  処理結果詳細コード
*******************************************************************************/
PROCEDURE pr_s0101q_main(
      p_job_code        IN   VARCHAR2
    , p_batch_date      IN   VARCHAR2
    , p_log_directory   IN   VARCHAR2
    , p_user_id         IN   VARCHAR2
    , p_ccn             IN   VARCHAR2
    , p_process_id      IN   VARCHAR2
    , p_mas_loc         IN   VARCHAR2
    , p_item            IN   VARCHAR2
    , p_revision        IN   VARCHAR2
    , p_budget_group    IN   VARCHAR2
    , p_recv            IN   VARCHAR2
    , p_effdate         IN   DATE
    , p_message_cd      OUT  VARCHAR2
    , p_result          OUT  VARCHAR2
)
IS

  v_log_file_name     VARCHAR2(512);            -- ログファイル名
  v_ret_code          NUMBER(3);                -- 処理結果コード

  v_input_param_err_flg     NUMBER(1) := 0;     -- パラメタチェック用フラグ
BEGIN

  p_message_cd    := c_messageid_E0301;
  p_result        := c_ret_code_error;

  -- 実行中プロシージャ名を設定
  g_active_proc := 'pr_s0101q_main';
  g_execute_datetime := TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
  
  -- 開始ログを出力
  v_log_file_name := g_execute_datetime || '_' || c_program_name || '_' || p_process_id || c_log_ext;
  C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name);
  g_buffer := '【処理開始】手配マスタワーク作成';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer);

  -- peve業務日付ログを出力
  g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
  c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 入力引数ログを出力
  g_buffer := '【パラメータ】ジョブコード[' || p_job_code || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】バッチ起動年月日[' || p_batch_date || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】ログディレクトリ[' || p_log_directory || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】ログインユーザ[' || p_user_id || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】会社コード[' || p_ccn || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】プロセスID[' || p_process_id || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】工場[' || p_mas_loc || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】品番[' || p_item || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】版数[' || p_revision || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】予算単位[' || p_budget_group || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】受入[' || p_recv || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '【パラメータ】有効日[' || p_effdate || ']';
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- パラメタ必須チェック
  IF p_job_code         IS NULL THEN  -- ジョブコード
    v_input_param_err_flg := 1;
  ELSIF p_batch_date    IS NULL THEN  -- バッチ起動年月日
    v_input_param_err_flg := 1;
  ELSIF p_log_directory IS NULL THEN  -- ログディレクトリ
    v_input_param_err_flg := 1;
  ELSIF p_user_id IS NULL THEN        -- ログインユーザ
    v_input_param_err_flg := 1;
  ELSIF p_ccn IS NULL THEN            -- 会社コード
    v_input_param_err_flg := 1;
  ELSIF p_process_id IS NULL THEN     -- プロセスID
    v_input_param_err_flg := 1;
  ELSIF p_mas_loc IS NULL THEN        -- 工場
    v_input_param_err_flg := 1;
  ELSIF p_item IS NULL THEN           -- 品番
    v_input_param_err_flg := 1;
  ELSIF p_revision IS NULL THEN       -- 版数
    v_input_param_err_flg := 1;
  ELSIF p_budget_group IS NULL THEN   -- 予算単位
    v_input_param_err_flg := 1;
  ELSIF p_recv IS NULL THEN           -- 受入
    v_input_param_err_flg := 1;
  ELSIF p_effdate IS NULL THEN        -- 有効日
    v_input_param_err_flg := 1;
  END IF;

  -- パラメタ必須チェックエラー時
  IF v_input_param_err_flg = 1 THEN
    -- パラメタ必須エラー
    p_message_cd := c_messageid_E0339;
    p_result     := c_ret_code_error;
    -- 異常終了ログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0339, c_message_E0339);
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
    RETURN;
  END IF;

  -- 主処理
  pr_main( 
    p_process_id
  , p_ccn 
  , p_item 
  , p_revision 
  , p_effdate 
  , p_mas_loc 
  , p_budget_group 
  , p_recv 
  , p_user_id 
  );
  
  -- コミット
  COMMIT;
  
  --終了処理
  p_message_cd    := c_glovia_null_string;
  p_result        := c_ret_code_ok;
  
  -- 正常終了ログを出力
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- システムエラーログを出力
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
    -- ロールバック
    ROLLBACK;

    RETURN;

END pr_s0101q_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理
  概要   : 部材構成表正展開行い、購買品の手配マスタワークを作成する
  名前   : pr_main
  戻り値 : なし
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id     : IN  プロセスID
    p_ccn            : IN  会社コード
    p_item           : IN  品番
    p_revision       : IN  版数
    p_effdate        : IN  有効日
    p_mas_loc        : IN  マスタLOC
    p_budget_group   : IN  予算単位
    p_recv           : IN  受入
    p_user_id        : IN  ユーザID
*******************************************************************************/
PROCEDURE pr_main(
    p_process_id      IN   VARCHAR2
  , p_ccn             IN   VARCHAR2
  , p_item            IN   VARCHAR2
  , p_revision        IN   VARCHAR2
  , p_effdate         IN   DATE
  , p_mas_loc         IN   VARCHAR2
  , p_budget_group    IN   VARCHAR2
  , p_recv            IN   VARCHAR2
  , p_user_id         IN   VARCHAR2
  )
IS
  v_peve_month                VARCHAR2(6);              --  peve業務年月
  v_year_month                VARCHAR2(6);              --  処理対象年月 (YYYYMM)
  v_save_active_proc          CHAR(30);                 --  退避実行中プロシージャ名
  v_default_delv_factory_div  VARCHAR2(1);              --  納入先工区
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_main';

  -- [手配マスタワーク情報]を削除
  pr_delete_s301d( p_process_id );

  -- 納入先工区の取得
  pr_get_delv_factory_div( p_ccn, p_mas_loc, v_default_delv_factory_div );

  -- [部品表正展開(C_X9112Q)]を実行する（[S_MLBOM]に展開情報を作成する)
  pr_create_bomdown( p_process_id, p_ccn, p_item, p_revision, p_effdate );

  -- [部品表正展開ワーク(S_MLBOM)]を検索し、手配マスタワーク(C_S301D)を作成する
  pr_create_s301d( p_process_id, p_ccn, p_effdate, p_mas_loc, p_budget_group, p_recv, v_default_delv_factory_div, p_user_id );

  -- [部品表ワーク削除(DELMLBOM)]を実行する（[S_MLBOM]を削除する)
  pr_delete_mlbom( p_process_id );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_main;


/* 2018-02-13  FJ)YONEYAMA  add-start     V2.000 */
/*******************************************************************************
  タイプ : ファンクション
  機能   : 主処理(コミットなし)
  概要   : 部材構成表正展開行い、購買品の手配マスタワークを作成する
           ※但しコミットは行わない
  名前   : pr_sub_main
  戻り値 : なし
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id     : IN  プロセスID
    p_ccn            : IN  会社コード
    p_item           : IN  品番
    p_revision       : IN  版数
    p_effdate        : IN  有効日
    p_mas_loc        : IN  マスタLOC
    p_budget_group   : IN  予算単位
    p_recv           : IN  受入
    p_user_id        : IN  ユーザID
*******************************************************************************/
PROCEDURE pr_sub_main(
    p_process_id      IN   VARCHAR2
  , p_ccn             IN   VARCHAR2
  , p_item            IN   VARCHAR2
  , p_revision        IN   VARCHAR2
  , p_effdate         IN   DATE
  , p_mas_loc         IN   VARCHAR2
  , p_budget_group    IN   VARCHAR2
  , p_recv            IN   VARCHAR2
  , p_user_id         IN   VARCHAR2
  )
IS
  v_peve_month                VARCHAR2(6);              --  peve業務年月
  v_year_month                VARCHAR2(6);              --  処理対象年月 (YYYYMM)
  v_save_active_proc          CHAR(30);                 --  退避実行中プロシージャ名
  v_default_delv_factory_div  VARCHAR2(1);              --  納入先工区
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_sub_main';

  -- [手配マスタワーク情報]を削除
  pr_delete_s301d( p_process_id );

  -- 納入先工区の取得
  pr_get_delv_factory_div( p_ccn, p_mas_loc, v_default_delv_factory_div );

  -- [部品表正展開(C_X9112Q)]を実行する（[S_MLBOM]に展開情報を作成する)
  pr_create_bomdown( p_process_id, p_ccn, p_item, p_revision, p_effdate );

  -- [部品表正展開ワーク(S_MLBOM)]を検索し、手配マスタワーク(C_S301D)を作成する
  pr_create_s301d( p_process_id, p_ccn, p_effdate, p_mas_loc, p_budget_group, p_recv, v_default_delv_factory_div, p_user_id );

  -- [部品表ワーク削除(コミットなし)]を実行する（[S_MLBOM]を削除する)
  pr_delete_sub_mlbom( p_process_id );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    RAISE;

END pr_sub_main;
/* 2018-02-13  FJ)YONEYAMA  add-end       V2.000 */


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 部品表ワーク削除
  概要   : 部材構成表ワークを削除する
  名前   : pr_delete_sub_mlbom
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  ﾌﾟﾛｾｽID
*******************************************************************************/
PROCEDURE pr_delete_sub_mlbom(
    p_process_id  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_work_count          NUMBER;               -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_sub_mlbom';

  -- 部品表ワーク削除(コミットなし)を実行
  C_S9002Q( p_process_id );

  SELECT COUNT(1) INTO v_work_count
  FROM S_MLBOM WHERE PROCESS_ID = p_process_id;

  -- 処理結果ログ出力
  g_buffer := '部品表ワーク削除結果 S_MLBOM件数：' || TO_CHAR( v_work_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 部品表ワーク削除エラー 
    g_buffer := '部品表ワーク削除処理でエラー発生。(プロセスID:' || p_process_id || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_delete_sub_mlbom;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタワーク削除
  概要   : 手配マスタワークテーブルデータを削除する
  名前   : pr_delete_s301d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  ﾌﾟﾛｾｽID
*******************************************************************************/
PROCEDURE pr_delete_s301d(
    p_process_id  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
  v_del_count           NUMBER;                   -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_s301d';

  -- [手配マスタワーク情報]を削除
  DELETE
    FROM c_s301d
   WHERE process_id    =    p_process_id -- ﾌﾟﾛｾｽID
  ;

  -- 処理結果ログ出力
  v_del_count := SQL%ROWCOUNT;
  g_buffer := '手配マスタワーク 削除件数：' || TO_CHAR( v_del_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 手配マスタワーク削除エラー
    g_buffer := '手配マスタワーク[C_S301D]の削除でエラーが発生しました。(プロセスID:' || p_process_id || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_delete_s301d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 納入先工区の取得
  概要   : 納入先工区を取得する
  名前   : pr_get_delv_factory_div
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                       : IN  会社コード
    p_mas_loc                   : IN  マスタロケーション
    p_default_delv_factory_div  : OUT 納入先工区
*******************************************************************************/
PROCEDURE pr_get_delv_factory_div(
      p_ccn                       IN  VARCHAR2
    , p_mas_loc                   IN  VARCHAR2
    , p_default_delv_factory_div  OUT VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_get_count           NUMBER;               -- 取得件数
BEGIN
  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc  :=  g_active_proc;
  g_active_proc       :=  'pr_get_delv_factory_div';

  -- 取得処理
  SELECT    dt.CODE_KEY2  INTO  p_default_delv_factory_div
  FROM      C_X107D dt
  WHERE     dt.CCN                =   'PEVE'
        AND dt.MAS_LOC            =   'ALL'
        AND dt.CODE_KEY1          =   'TOPICS_LINK_DIR'
        AND dt.CHARACTERS_SHORT1  =   SUBSTR(p_mas_loc, 0, 2);

  -- 処理結果ログ出力
  v_get_count := SQL%ROWCOUNT;
  g_buffer    := '納入先工区 取得件数：' || TO_CHAR( v_get_count );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
  g_buffer    := '納入先工区：' || NVL( p_default_delv_factory_div, '(NULL)' );
  C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 納入先工区の取得エラー
    g_buffer := '納入先工区の取得でエラーが発生しました。';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    RAISE;

END pr_get_delv_factory_div;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 部品表正展開作成
  概要   : 部材構成表正展開機能をコールし、部品表ワークを作成する
  名前   : pr_create_bomdown
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  ﾌﾟﾛｾｽID
    p_ccn        : IN  会社コード
    p_item       : IN  品番
    p_revision   : IN  版数
    p_effdate    : IN  有効日
*******************************************************************************/
PROCEDURE pr_create_bomdown(
    p_process_id  IN  VARCHAR2
  , p_ccn         IN  VARCHAR2
  , p_item        IN  VARCHAR2
  , p_revision    IN  VARCHAR2
  , p_effdate     IN  DATE
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_work_count          NUMBER;               -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_create_bomdown';

  -- 部品表正展開(C_X9112Q)を実行
  C_X9112Q.main( 
    p_process_id  -- P_PROCESS_ID 
  , p_ccn         -- P_CCN 
  , p_item        -- P_ITEM 
  , p_revision    -- P_REVISION 
  , 'CUR'         -- P_BCR_TYPE 
  , ' '           -- P_BCR_ALT 
  , ' '           -- P_ASSEM_QTY 
  , ' '           -- P_INCL_COST 
  , 'Y'           -- P_INCL_ALT 
  , p_effdate     -- P_EFFDATE 
  , ' '           -- P_SUMMARY 
  , 'S'           -- P_SORT 
  , 'N'           -- P_SERIAL_TRACE 
  , 'Y'           -- P_DMY_PASS 
  , 'S'           -- P_ML 
  , ' '           -- P_ALT_COMP_MARK 
  );

  SELECT COUNT(1) INTO v_work_count
  FROM S_MLBOM WHERE PROCESS_ID = p_process_id;

  -- 処理結果ログ出力
  g_buffer := '部品表正展開結果 S_MLBOM件数：' || TO_CHAR( v_work_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 部品表正展開エラー
    g_buffer := '部品表正展開でエラーが発生しました。(プロセスID:' || p_process_id || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_create_bomdown;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 部品表ワーク削除
  概要   : 部材構成表ワークを削除する
  名前   : pr_delete_mlbom
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id : IN  ﾌﾟﾛｾｽID
*******************************************************************************/
PROCEDURE pr_delete_mlbom(
    p_process_id  IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_work_count          NUMBER;               -- 削除件数
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pr_delete_mlbom';

  -- 部品表ワーク削除を実行
  DELMLBOM( 
    p_process_id  -- P_PROCESS_ID 
  );

  SELECT COUNT(1) INTO v_work_count
  FROM S_MLBOM WHERE PROCESS_ID = p_process_id;

  -- 処理結果ログ出力
  g_buffer := '部品表ワーク削除結果 S_MLBOM件数：' || TO_CHAR( v_work_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    -- 部品表ワーク削除エラー 
    g_buffer := '部品表ワーク削除処理でエラー発生。(プロセスID:' || p_process_id || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_delete_mlbom;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタワーク作成
  概要   : 部品表ワークから購買品を取得し、手配マスタワークを作成する
  名前   : pr_create_s301d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id        : IN  プロセスID
    p_ccn               : IN  会社コード
    p_effdate           : IN  有効日(適用開始日)
    p_mas_loc           : IN  マスタLOC
    p_budget_group      : IN  予算単位
    p_recv              : IN  受入
    p_delv_factory_div  : IN  納入先工区
    p_user_id           : IN  ユーザID
*******************************************************************************/
PROCEDURE pr_create_s301d(
      p_process_id        IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    , p_effdate           IN  DATE
    , p_mas_loc           IN  VARCHAR2
    , p_budget_group      IN  VARCHAR2
    , p_recv              IN  VARCHAR2
    , p_delv_factory_div  IN  VARCHAR2
    , p_user_id           IN  VARCHAR2
  )
IS
  v_save_active_proc    CHAR(30);                     -- 退避実行中プロシージャ名
  v_s301d               c_s301d%ROWTYPE;              -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;              -- 手配マスタ
  v_sel_count           NUMBER(10)        :=  0;      -- 検索件数
  v_ins_count           NUMBER(10)        :=  0;      -- 追加件数
  v_skip_make_count     NUMBER(10)        :=  0;      -- スキップ件数(内製品)
  v_skip_indirect_count NUMBER(10)        :=  0;      -- スキップ件数(間材)
  v_skip_kyouyou_count  NUMBER(10)        :=  0;      -- スキップ件数(共用/重複)
  v_data_count          NUMBER(10)        :=  0;      -- データ件数
  v_item                VARCHAR2(30)      :=  ' ';
  v_revision            VARCHAR2(6)       :=  ' ';
  v_notset_flg          VARCHAR2(1)       :=  'Y';    -- ' '：設定済み/'Y'：未設定
  v_find_flg            BOOLEAN           :=  false;

BEGIN
  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc  :=  g_active_proc;
  g_active_proc       :=  'pr_create_s301d';

  -- 部品表ワークを検索する
  FOR rec IN cur_bom_down ( p_process_id, p_ccn, p_mas_loc ) LOOP

    -- 検索件数
    v_sel_count := v_sel_count + 1;

    v_item := rec.ITEM;
    v_revision := rec.REVISION;

   IF rec.MAKE = c_glovia_null_string AND rec.DIRECT_DIV = 'Y' THEN

      -- 手配マスタワークを検索し、重複していたら、共用部品とみなしてスキップする
      select count(1) into v_data_count
      from c_s301d 
      where process_id       = p_process_id 
        and ccn              = p_ccn
        and recv             = p_recv
        and item             = rec.item
        and revision         = rec.revision
        and budget_group     = p_budget_group
      ;
      
      IF v_data_count > 0 THEN

        -- ログ出力
        g_buffer := 'スキップ(共用/重複) 品番:' || v_item || ' 版数:' || v_revision ;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        
        v_skip_kyouyou_count := v_skip_kyouyou_count + 1;
        
      ELSE

        -- 手配マスタ(転記元)検索
        v_find_flg := pf_search_s101d_1( 
            p_process_id   
          , p_ccn          
          , p_effdate      
          , rec.item       
          , rec.revision   
          , p_mas_loc      
          , p_budget_group 
          , p_recv 
          , rec.sml_bom_key
          , p_user_id
          , v_ins_count
          );

        -- 一致しなければ、順次参照先を探して登録する
        IF NOT v_find_flg THEN

          v_find_flg := pf_search_s101d_2( 
              p_process_id   
            , p_ccn          
            , p_effdate      
            , rec.item       
            , rec.revision   
            , p_mas_loc      
            , p_budget_group 
            , p_recv 
            , rec.sml_bom_key
            , p_user_id
            , v_ins_count
            );
        
        END IF;

        IF NOT v_find_flg THEN

          v_find_flg := pf_search_s101d_3( 
              p_process_id   
            , p_ccn          
            , p_effdate      
            , rec.item       
            , rec.revision   
            , p_mas_loc      
            , p_budget_group 
            , p_recv 
            , rec.sml_bom_key
            , p_user_id
            , v_ins_count
            );
        
        END IF;

        IF NOT v_find_flg THEN

          v_find_flg := pf_search_s101d_4( 
              p_process_id   
            , p_ccn          
            , p_effdate      
            , rec.item       
            , rec.revision   
            , p_mas_loc      
            , p_budget_group 
            , p_recv 
            , rec.sml_bom_key
            , p_user_id
            , v_ins_count
            );
        
        END IF;

        IF NOT v_find_flg THEN

          v_find_flg := pf_search_s101d_5( 
              p_process_id   
            , p_ccn          
            , p_effdate      
            , rec.item       
            , rec.revision   
            , p_mas_loc      
            , p_budget_group 
            , p_recv 
            , rec.sml_bom_key
            , p_user_id
            , v_ins_count
            );
        
        END IF;

        IF NOT v_find_flg THEN

          v_find_flg := pf_search_s101d_6( 
              p_process_id   
            , p_ccn          
            , p_effdate      
            , rec.item       
            , rec.revision   
            , p_mas_loc      
            , p_budget_group 
            , p_recv 
            , rec.sml_bom_key
            , p_user_id
            , v_ins_count
            );
        
        END IF;

        IF NOT v_find_flg THEN

          v_find_flg := pf_add_s301d_by_noreference( 
              p_process_id
            , p_ccn
            , p_effdate
            , rec.item
            , rec.revision
            , rec.description
            , rec.acm_qty
            , rec.vendor
            , p_mas_loc
            , p_budget_group
            , p_recv
            , rec.sml_bom_key
            , rec.ruibetsu
            , rec.cust_supplied
            , p_delv_factory_div
            , p_user_id
            , v_ins_count
            );
        
        END IF;
      
      END IF;
      
    ELSE

     IF rec.MAKE = 'Y' THEN
        
        -- ログ出力
        g_buffer := 'スキップ(内製) 品番:' || v_item || ' 版数:' || v_revision ;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        
        v_skip_make_count := v_skip_make_count + 1;
        
     ELSE 
        
        -- ログ出力
        g_buffer := 'スキップ(間材) 品番:' || v_item || ' 版数:' || v_revision ;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        
        v_skip_indirect_count := v_skip_indirect_count + 1;
      
     END IF;
      
    END IF;

  END LOOP;

  -- 処理結果ログ出力
  g_buffer := '部品表ワーク S_MLBOM検索件数：' || TO_CHAR( v_sel_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '手配マスタワーク 追加件数：' || TO_CHAR( v_ins_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '       スキップ(共用)件数：' || TO_CHAR( v_skip_kyouyou_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '       スキップ(内製)件数：' || TO_CHAR( v_skip_make_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  g_buffer := '       スキップ(間材)件数：' || TO_CHAR( v_skip_indirect_count);
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタワークデータ作成でエラー発生：' || TO_CHAR( v_sel_count) || '件目';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := 'プロセスID：' ||  p_process_id ;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '品番：' ||  v_item ;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '版数：' ||  v_revision ;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pr_create_s301d;

/*******************************************************************************
  タイプ : プロシジャ
  機能   : [手配マスタワーク] を追加
  概要   : [手配マスタワーク] を１レコード追加する。
  名前   : pr_add_s301d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_s301d : IN  [手配マスタワーク] レコード
*******************************************************************************/
PROCEDURE pr_add_s301d(
    p_s301d         IN c_s301d%ROWTYPE
  )
IS
  v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
BEGIN

  -- 実行中プロシージャ名を退避、設定
  g_active_proc := 'pr_add_s301d';

  -- [手配マスタワーク情報] に１レコード追加
  INSERT INTO c_s301d
    ( process_id               -- プロセスID
    , ccn                      -- 会社コード
    , vendor                   -- 仕入先コード
    , ven_loc                  -- 仕入先LOC
    , factory_div              -- 仕入先工区
    , recv                     -- 受入
    , ship_loc                 -- 出荷場
    , item                     -- 品目
    , revision                 -- 版数
    , effbeg_date              -- 適用開始日
    , effend_date              -- 適用終了日
    , order_type               -- 手配区分
    , safe_fact                -- 安全係数
    , ruibetsu                 -- 類別
    , tmc_unif_num             -- TMC背番号
    , unif_num                 -- 背番号
    , item_name                -- 品名
    , acm_qty                  -- 収容数
    , box_type                 -- 箱種
    , box_capacity             -- 箱容積
    , payee                    -- 支払先
    , payee_factory_div        -- 支払先工区
    , delv                     -- 納入先
    , delv_factory_div         -- 納入先工区
    , address                  -- 所番地
    , deliv_course             -- 搬入コース
    , topics_cust_supplied     -- TOPICS自支給区分
    , delv_type                -- 納入区分
    , kan_adj_div              -- かん調整区分
    , cut_flg                  -- 打切・設定変更フラグ
    , budget_group             -- 予算単位コード
    , ment_div                 -- メンテナンス区分
    , link_date                -- TOPICS連携日
    , bom_key                  -- 構成順
    , ref_budget_grup          -- 参照元予算単位コード
    , notset_flg               -- 未設定フラグ
    , user_alpha1              -- ユーザ英字１
    , user_alpha2              -- ユーザ英字２
    , user_alpha3              -- ユーザ英字３
    , user_num1                -- ユーザ数字１
    , user_num2                -- ユーザ数字２
    , user_num3                -- ユーザ数字３
    , user_date                -- ユーザ日付
    , user_time                -- ユーザ時間
    , lock_date                -- タイムスタンプ日付
    , lock_time                -- タイムスタンプ時刻
    , insert_dtm               -- データ登録日時
    , insert_program           -- データ登録元プログラム
    , insert_id                -- データ登録元リソース
    , update_dtm               -- データ更新日時
    , update_program           -- データ更新元プログラム
    , update_id                -- データ更新元リソース
    )
  VALUES
    ( p_s301d.process_id               -- プロセスID
    , p_s301d.ccn                      -- 会社コード
    , p_s301d.vendor                   -- 仕入先コード
    , p_s301d.ven_loc                  -- 仕入先LOC
    , p_s301d.factory_div              -- 仕入先工区
    , p_s301d.recv                     -- 受入
    , p_s301d.ship_loc                 -- 出荷場
    , p_s301d.item                     -- 品目
    , p_s301d.revision                 -- 版数
    , p_s301d.effbeg_date              -- 適用開始日
    , p_s301d.effend_date              -- 適用終了日
    , p_s301d.order_type               -- 手配区分
    , p_s301d.safe_fact                -- 安全係数
    , p_s301d.ruibetsu                 -- 類別
    , p_s301d.tmc_unif_num             -- TMC背番号
    , p_s301d.unif_num                 -- 背番号
    , p_s301d.item_name                -- 品名
    , p_s301d.acm_qty                  -- 収容数
    , p_s301d.box_type                 -- 箱種
    , p_s301d.box_capacity             -- 箱容積
    , p_s301d.payee                    -- 支払先
    , p_s301d.payee_factory_div        -- 支払先工区
    , p_s301d.delv                     -- 納入先
    , p_s301d.delv_factory_div         -- 納入先工区
    , p_s301d.address                  -- 所番地
    , p_s301d.deliv_course             -- 搬入コース
    , p_s301d.topics_cust_supplied     -- 自支給区分
    , p_s301d.delv_type                -- 納入区分
    , p_s301d.kan_adj_div              -- かん調整区分
    , p_s301d.cut_flg                  -- 打切・設定変更フラグ
    , p_s301d.budget_group             -- 予算単位コード
    , p_s301d.ment_div                 -- メンテナンス区分
    , p_s301d.link_date                -- TOPICS連携日
    , p_s301d.bom_key                  -- 構成順
    , p_s301d.ref_budget_grup          -- 参照元予算単位コード
    , p_s301d.notset_flg               -- 未設定フラグ
    , p_s301d.user_alpha1              -- ユーザ英字１
    , p_s301d.user_alpha2              -- ユーザ英字２
    , p_s301d.user_alpha3              -- ユーザ英字３
    , p_s301d.user_num1                -- ユーザ数字１
    , p_s301d.user_num2                -- ユーザ数字２
    , p_s301d.user_num3                -- ユーザ数字３
    , p_s301d.user_date                -- ユーザ日付
    , p_s301d.user_time                -- ユーザ時間
    , p_s301d.lock_date                -- タイムスタンプ日付
    , p_s301d.lock_time                -- タイムスタンプ時刻
    , p_s301d.insert_dtm               -- データ登録日時
    , p_s301d.insert_program           -- データ登録元プログラム
    , p_s301d.insert_id                -- データ登録元リソース
    , p_s301d.update_dtm               -- データ更新日時
    , p_s301d.update_program           -- データ更新元プログラム
    , p_s301d.update_id                -- データ更新元リソース
  );

  RETURN;

EXCEPTION

  WHEN OTHERS THEN
    -- インサート時のエラーログを出力
    g_buffer := '手配マスタワークへの追加でエラー発生。';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
    g_buffer := '会社コード：' || p_s301d.ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕入先コード：' || p_s301d.vendor;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕入先LOC：' || p_s301d.ven_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '仕入先工区：' || p_s301d.factory_div;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_s301d.recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '出荷場：' || p_s301d.ship_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_s301d.item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_s301d.revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_s301d.effbeg_date, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    RAISE;

END pr_add_s301d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得0
  概要   : 手配マスタワークを初期値で作成する ( 手配マスタ未登録 )
  名前   : pf_add_s301d_by_noreference
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id        : IN      プロセスID
    p_ccn               : IN      会社コード
    p_effdate           : IN      有効日(適用開始日)
    p_item              : IN      品番
    p_revision          : IN      版数
    p_description       : IN      品名
    p_acm_qty           : IN      収容数
    p_vendor            : IN      仕入先
    p_mas_loc           : IN      マスタLOC
    p_budget_group      : IN      予算単位
    p_recv              : IN      受入
    p_bom_seq_key       : IN      構成順
    p_ruibetsu          : IN      類別
    p_cust_supplied     : IN      自支給区分
    p_delv_factory_div  : IN      納入先工区
    p_user_id           : IN      ユーザID
    p_ins_count         : IN  OUT 追加件数
*******************************************************************************/
FUNCTION pf_add_s301d_by_noreference(
      p_process_id        IN      VARCHAR2
    , p_ccn               IN      VARCHAR2
    , p_effdate           IN      DATE
    , p_item              IN      VARCHAR2
    , p_revision          IN      VARCHAR2
    , p_description       IN      VARCHAR2
    , p_acm_qty           IN      NUMBER
    , p_vendor            IN      VARCHAR2
    , p_mas_loc           IN      VARCHAR2
    , p_budget_group      IN      VARCHAR2
    , p_recv              IN      VARCHAR2
    , p_bom_seq_key       IN      VARCHAR2
    , p_ruibetsu          IN      VARCHAR2
    , p_cust_supplied     IN      VARCHAR2
    , p_delv_factory_div  IN      VARCHAR2
    , p_user_id           IN      VARCHAR2
    , p_ins_count         IN  OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_add_s301d_by_noreference';

  v_s101d.ccn                       :=  p_ccn;                              --  会社コード
  v_s101d.vendor                    :=  p_vendor;                           --  仕入先コード
  v_s101d.ven_loc                   :=  c_glovia_null_string;               --  仕入先LOC
  v_s101d.factory_div               :=  c_glovia_null_string;               --  仕入先工区
  v_s101d.recv                      :=  p_recv;                             --  受入
  v_s101d.ship_loc                  :=  c_glovia_null_string;               --  出荷場
  v_s101d.item                      :=  p_item;                             --  品目
  v_s101d.revision                  :=  p_revision;                         --  版数
  v_s101d.effbeg_date               :=  p_effdate;                          --  適用開始日
  v_s101d.effend_date               :=  null;                               --  適用終了日
  v_s101d.order_type                :=  c_glovia_null_string;               --  手配区分
  v_s101d.safe_fact                 :=  0;                                  --  安全係数
  v_s101d.ruibetsu                  :=  NVL( p_ruibetsu, ' ' );             --  類別
  v_s101d.tmc_unif_num              :=  c_glovia_null_string;               --  TMC背番号
  v_s101d.unif_num                  :=  c_glovia_null_string;               --  背番号
  v_s101d.item_name                 :=  SUBSTRB( p_description, 1, 30 );    --  品名(全角が入るのでバイト単位で取り出す)
  v_s101d.acm_qty                   :=  p_acm_qty;                          --  収容数
  v_s101d.box_type                  :=  c_glovia_null_string;               --  箱種
  v_s101d.box_capacity              :=  0;                                  --  箱容積
  v_s101d.payee                     :=  c_glovia_null_string;               --  支払先
  v_s101d.payee_factory_div         :=  c_glovia_null_string;               --  支払先工区
  v_s101d.delv                      :=  CASE p_cust_supplied
                                          WHEN  'Y'     THEN  '4033'
                                          ELSE  'PEVE'
                                          END;                              --  納入先
  v_s101d.delv_factory_div          :=  p_delv_factory_div;                 --  納入先工区
  v_s101d.address                   :=  c_glovia_null_string;               --  所番地
  v_s101d.deliv_course              :=  c_glovia_null_string;               --  搬入コース
  v_s101d.topics_cust_supplied      :=  0;                                  --  自支給区分
  v_s101d.delv_type                 :=  c_glovia_null_string;               --  納入区分
  v_s101d.kan_adj_div               :=  0;                                  --  かん調整区分
  v_s101d.cut_flg                   :=  c_glovia_null_string;               --  打切・設定変更フラグ
  v_s101d.budget_group              :=  c_glovia_null_string;               --  予算単位コード
  v_s101d.ment_div                  :=  0;                                  --  メンテナンス区分
  v_s101d.link_date                 :=  null;                               --  TOPICS連携日
  
  -- 登録用に値をセットする
  pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
  
  -- 手配マスタに1件追加
  pr_add_s301d( v_s301d );
  
  p_ins_count := p_ins_count + 1;
  
  -- 処理結果ログ出力
  g_buffer := '手配マスタ未登録 品番:' || p_item || ' 版数:' || p_revision || ' → 手配マスタに登録なし)';
  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN true;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ未登録時のワーク作成でエラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_add_s301d_by_noreference;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得1
  概要   : 手配マスタを検索する ( 指定予算単位、同一品番・版数 )
  名前   : pf_search_s101d_1
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_1(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_find_flg            BOOLEAN := false;
  
  -- 手配マスタを検索するカーソル
  CURSOR cur_s101d(
      x_ccn             VARCHAR2
    , x_item            VARCHAR2
    , x_revision        VARCHAR2
    , x_recv            VARCHAR2
    , x_budget_group    VARCHAR2
    , x_effdate         DATE
    )
  IS
    select * 
    from c_s101d 
    where ccn            = x_ccn
      and item           = x_item
      and revision       = x_revision
      and recv           = x_recv
      and budget_group   = x_budget_group
      and effend_date   >= x_effdate
  ;
  
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_1';

  -- 手配マスタを検索する
  FOR rec IN cur_s101d ( p_ccn, p_item, p_revision, p_recv, p_budget_group, p_effdate ) LOOP
    
    -- 検索件数
    v_sel_count := v_sel_count + 1;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_match( p_process_id, p_bom_seq_key, p_user_id, rec , v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    v_find_flg    := true;
  END LOOP;
  
  p_ins_count := p_ins_count + v_sel_count;
  
  IF v_find_flg THEN
  
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位、同一品番・版数で一致(' || v_sel_count || '件)';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位、同一品番・版数 ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_1;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得2
  概要   : 手配マスタを検索する ( 指定予算単位、同一品番の版数違い )
  名前   : pf_search_s101d_2
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_2(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;      -- 手配マスタ
  v_find_flg            BOOLEAN := false;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_2';

  select count(1) into v_sel_count
  from c_s101d s101
     INNER JOIN (
        select 
          ccn, vendor, ven_loc, factory_div, recv, ship_loc, item, revision , effbeg_date
        , max(revision)    OVER ( PARTITION BY ccn, vendor, ven_loc, factory_div, recv, ship_loc, item 
                                  ORDER BY ccn, vendor, ven_loc, factory_div, recv, ship_loc, item      ) max_revision   -- 最大版数
        from c_s101d where p_effdate between effbeg_date and effend_date ) sub
         on sub.ccn          = s101.ccn
        and sub.vendor       = s101.vendor      
        and sub.ven_loc      = s101.ven_loc     
        and sub.factory_div  = s101.factory_div 
        and sub.recv         = s101.recv        
        and sub.ship_loc     = s101.ship_loc    
        and sub.item         = s101.item        
        and sub.revision     = s101.revision    
        and sub.effbeg_date  = s101.effbeg_date 
        and sub.max_revision = s101.revision    
  where s101.ccn           = p_ccn
    and s101.item          = p_item
    and s101.budget_group  = p_budget_group
  ;

  IF 1 = v_sel_count THEN

    select s101.* into v_s101d
    from c_s101d s101
       INNER JOIN (
          select 
            ccn, vendor, ven_loc, factory_div, recv, ship_loc, item, revision , effbeg_date
          , max(revision)    OVER ( PARTITION BY ccn, vendor, ven_loc, factory_div, recv, ship_loc, item 
                                    ORDER BY ccn, vendor, ven_loc, factory_div, recv, ship_loc, item      ) max_revision   -- 最大版数
          from c_s101d where p_effdate between effbeg_date and effend_date ) sub
           on sub.ccn          = s101.ccn
          and sub.vendor       = s101.vendor      
          and sub.ven_loc      = s101.ven_loc     
          and sub.factory_div  = s101.factory_div 
          and sub.recv         = s101.recv        
          and sub.ship_loc     = s101.ship_loc    
          and sub.item         = s101.item        
          and sub.revision     = s101.revision    
          and sub.effbeg_date  = s101.effbeg_date 
          and sub.max_revision = s101.revision    
    where s101.ccn           = p_ccn
      and s101.item          = p_item
      and s101.budget_group  = p_budget_group
    ;
    
    -- 値補正
    v_s101d.revision    := p_revision;
    v_s101d.recv        := p_recv;
    v_s101d.effbeg_date := p_effdate;
    v_s101d.effend_date := null;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    p_ins_count := p_ins_count + 1;
    v_find_flg := true;
    
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位、同一品番の版数違いで一致';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位、同一品番の版数違い ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_2;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得3
  概要   : 手配マスタを検索する ( 指定予算単位同一工場内の、同一品番・版数 )
  名前   : pf_search_s101d_3
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_3(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;      -- 手配マスタ
  v_find_flg            BOOLEAN := false;
BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_3';

  select count(1) into v_sel_count
  from c_s101d s101
   inner join (
     select w101.*
          , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                   ORDER BY     w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
     from c_s101d w101
        inner join c_x113d x113
           on x113.ccn          = w101.ccn
          and x113.budget_group = w101.budget_group
        inner join mas_loc masl
           ON masl.ccn          = x113.ccn
          AND masl.mas_loc      = x113.mas_loc
     where w101.ccn             = p_ccn
       and w101.item            = p_item
       and w101.revision        = p_revision
       and p_effdate between w101.effbeg_date and w101.effend_date
       and masl.mas_loc         = p_mas_loc
   ) sub 
      on sub.ccn              = s101.ccn
     and sub.vendor           = s101.vendor      
     and sub.ven_loc          = s101.ven_loc     
     and sub.factory_div      = s101.factory_div 
     and sub.recv             = s101.recv        
     and sub.ship_loc         = s101.ship_loc    
     and sub.item             = s101.item        
     and sub.revision         = s101.revision    
     and sub.effbeg_date      = s101.effbeg_date 
     and sub.min_budget_group = s101.budget_group
  ;

  IF 1 = v_sel_count THEN

    select s101.* into v_s101d
    from c_s101d s101
     inner join (
       select w101.*
            , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                     ORDER BY     w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
       from c_s101d w101
          inner join c_x113d x113
             on x113.ccn          = w101.ccn
            and x113.budget_group = w101.budget_group
          inner join mas_loc masl
             ON masl.ccn          = x113.ccn
            AND masl.mas_loc      = x113.mas_loc
       where w101.ccn             = p_ccn
         and w101.item            = p_item
         and w101.revision        = p_revision
         and p_effdate between w101.effbeg_date and w101.effend_date
         and masl.mas_loc         = p_mas_loc
     ) sub 
        on sub.ccn              = s101.ccn
       and sub.vendor           = s101.vendor      
       and sub.ven_loc          = s101.ven_loc     
       and sub.factory_div      = s101.factory_div 
       and sub.recv             = s101.recv        
       and sub.ship_loc         = s101.ship_loc    
       and sub.item             = s101.item        
       and sub.revision         = s101.revision    
       and sub.effbeg_date      = s101.effbeg_date 
       and sub.min_budget_group = s101.budget_group
    ;
    
    -- 値補正
    v_s101d.recv := p_recv;
    v_s101d.effbeg_date := p_effdate;
    v_s101d.effend_date := null;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    p_ins_count := p_ins_count + 1;
    v_find_flg := true;
    
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位同一工場内の、同一品番・版数で一致(参照予算単位:' || v_s101d.budget_group || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位同一工場内の、同一品番・版数 ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_3;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得4
  概要   : 手配マスタを検索する ( 指定予算単位同一拠点内の、同一品番・版数 )
  名前   : pf_search_s101d_4
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_4(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;      -- 手配マスタ
  v_find_flg            BOOLEAN := false;

  v_base_code           VARCHAR2(2) := ' ';
  v_area_code           VARCHAR2(2) := ' ';
  v_global_area         VARCHAR2(3) := ' ';

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_4';

  --拠点、エリア、グローバルエリアを取得
  select substr(user_alpha2, 3, 2)
       , substr(user_alpha2, 1, 2)
       , substr(user_alpha2, 5, 3)
    into v_base_code
       , v_area_code
       , v_global_area
   from  mas_loc
  where  ccn = p_ccn
    and  mas_loc = p_mas_loc;

  select count(1) into v_sel_count
  from c_s101d s101
   inner join (
     select w101.*
          , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                   ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
     from c_s101d w101
        inner join c_x113d x113
           on x113.ccn          = w101.ccn
          and x113.budget_group = w101.budget_group
        inner join mas_loc masl
           ON masl.ccn          = x113.ccn
          AND masl.mas_loc      = x113.mas_loc
     where w101.ccn             = p_ccn
       and w101.item            = p_item
       and w101.revision        = p_revision
       and p_effdate between w101.effbeg_date and w101.effend_date
       and substr(masl.user_alpha2, 3, 2) = v_base_code
       and substr(masl.user_alpha2, 1, 2) = v_area_code
       and substr(masl.user_alpha2, 5, 3) = v_global_area
   ) sub 
      on sub.ccn              = s101.ccn
     and sub.vendor           = s101.vendor      
     and sub.ven_loc          = s101.ven_loc     
     and sub.factory_div      = s101.factory_div 
     and sub.recv             = s101.recv        
     and sub.ship_loc         = s101.ship_loc    
     and sub.item             = s101.item        
     and sub.revision         = s101.revision    
     and sub.effbeg_date      = s101.effbeg_date 
     and sub.min_budget_group = s101.budget_group
  ;

  IF 1 = v_sel_count THEN

    select s101.* into v_s101d
    from c_s101d s101
     inner join (
       select w101.*
            , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                     ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
       from c_s101d w101
          inner join c_x113d x113
             on x113.ccn          = w101.ccn
            and x113.budget_group = w101.budget_group
          inner join mas_loc masl
             ON masl.ccn          = x113.ccn
            AND masl.mas_loc      = x113.mas_loc
       where w101.ccn             = p_ccn
         and w101.item            = p_item
         and w101.revision        = p_revision
         and p_effdate between w101.effbeg_date and w101.effend_date
         and substr(masl.user_alpha2, 3, 2) = v_base_code
         and substr(masl.user_alpha2, 1, 2) = v_area_code
         and substr(masl.user_alpha2, 5, 3) = v_global_area
     ) sub 
        on sub.ccn              = s101.ccn
       and sub.vendor           = s101.vendor      
       and sub.ven_loc          = s101.ven_loc     
       and sub.factory_div      = s101.factory_div 
       and sub.recv             = s101.recv        
       and sub.ship_loc         = s101.ship_loc    
       and sub.item             = s101.item        
       and sub.revision         = s101.revision    
       and sub.effbeg_date      = s101.effbeg_date 
       and sub.min_budget_group = s101.budget_group
    ;
    
    -- 値補正
    v_s101d.recv := p_recv;
    v_s101d.effbeg_date := p_effdate;
    v_s101d.effend_date := null;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    p_ins_count := p_ins_count + 1;
    v_find_flg := true;
    
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位同一拠点内の、同一品番・版数で一致(参照予算単位:' || v_s101d.budget_group || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位同一拠点内の、同一品番・版数 ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_4;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得5
  概要   : 手配マスタを検索する ( 指定予算単位同一エリア内の、同一品番・版数 )
  名前   : pf_search_s101d_5
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_5(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;      -- 手配マスタ
  v_find_flg            BOOLEAN := false;

  v_base_code           VARCHAR2(2) := ' ';
  v_area_code           VARCHAR2(2) := ' ';
  v_global_area         VARCHAR2(3) := ' ';

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_5';

  --拠点、エリア、グローバルエリアを取得
  select substr(user_alpha2, 3, 2)
       , substr(user_alpha2, 1, 2)
       , substr(user_alpha2, 5, 3)
    into v_base_code
       , v_area_code
       , v_global_area
   from  mas_loc
  where  ccn = p_ccn
    and  mas_loc = p_mas_loc;

  select count(1) into v_sel_count
  from c_s101d s101
   inner join (
     select w101.*
          , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                              ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
     from c_s101d w101
        inner join c_x113d x113
           on x113.ccn          = w101.ccn
          and x113.budget_group = w101.budget_group
        inner join mas_loc masl
           ON masl.ccn          = x113.ccn
          AND masl.mas_loc      = x113.mas_loc
     where w101.ccn             = p_ccn
       and w101.item            = p_item
       and w101.revision        = p_revision
       and p_effdate between w101.effbeg_date and w101.effend_date
       and substr(masl.user_alpha2, 1, 2) = v_area_code
       and substr(masl.user_alpha2, 5, 3) = v_global_area
   ) sub 
      on sub.ccn              = s101.ccn
     and sub.vendor           = s101.vendor      
     and sub.ven_loc          = s101.ven_loc     
     and sub.factory_div      = s101.factory_div 
     and sub.recv             = s101.recv        
     and sub.ship_loc         = s101.ship_loc    
     and sub.item             = s101.item        
     and sub.revision         = s101.revision    
     and sub.effbeg_date      = s101.effbeg_date 
     and sub.min_budget_group = s101.budget_group
  ;

  IF 1 = v_sel_count THEN

    select s101.* into v_s101d
  from c_s101d s101
   inner join (
     select w101.*
          , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                              ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
     from c_s101d w101
        inner join c_x113d x113
           on x113.ccn          = w101.ccn
          and x113.budget_group = w101.budget_group
        inner join mas_loc masl
           ON masl.ccn          = x113.ccn
          AND masl.mas_loc      = x113.mas_loc
     where w101.ccn             = p_ccn
       and w101.item            = p_item
       and w101.revision        = p_revision
       and p_effdate between w101.effbeg_date and w101.effend_date
       and substr(masl.user_alpha2, 1, 2) = v_area_code
       and substr(masl.user_alpha2, 5, 3) = v_global_area
     ) sub 
        on sub.ccn              = s101.ccn
       and sub.vendor           = s101.vendor      
       and sub.ven_loc          = s101.ven_loc     
       and sub.factory_div      = s101.factory_div 
       and sub.recv             = s101.recv        
       and sub.ship_loc         = s101.ship_loc    
       and sub.item             = s101.item        
       and sub.revision         = s101.revision    
       and sub.effbeg_date      = s101.effbeg_date 
       and sub.min_budget_group = s101.budget_group
    ;
    
    -- 値補正
    v_s101d.recv := p_recv;
    v_s101d.effbeg_date := p_effdate;
    v_s101d.effend_date := null;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    p_ins_count := p_ins_count + 1;
    v_find_flg := true;
    
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位同一エリア内の、同一品番・版数で一致(参照予算単位:' || v_s101d.budget_group || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位同一エリア内の、同一品番・版数 ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_5;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得6
  概要   : 手配マスタを検索する ( 指定予算単位同一グローバルエリア内の、同一品番・版数 )
  名前   : pf_search_s101d_6
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_ccn           : IN  会社コード
    p_effdate       : IN  有効日(適用開始日)
    p_item          : IN  品番
    p_revision      : IN  版数
    p_mas_loc       : IN  マスタLOC
    p_budget_group  : IN  予算単位
    p_recv          : IN  受入
    p_bom_seq_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_ins_count     : INOUT  追加件数
*******************************************************************************/
FUNCTION pf_search_s101d_6(
    p_process_id   IN  VARCHAR2
  , p_ccn          IN  VARCHAR2
  , p_effdate      IN  DATE
  , p_item         IN  VARCHAR2
  , p_revision     IN  VARCHAR2
  , p_mas_loc      IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_recv         IN  VARCHAR2
  , p_bom_seq_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_ins_count    IN OUT NUMBER
  ) RETURN BOOLEAN
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_s301d               c_s301d%ROWTYPE;      -- 手配マスタワーク
  v_s101d               c_s101d%ROWTYPE;      -- 手配マスタ
  v_find_flg            BOOLEAN := false;

  v_base_code           VARCHAR2(2) := ' ';
  v_area_code           VARCHAR2(2) := ' ';
  v_global_area         VARCHAR2(3) := ' ';

BEGIN

  -- 実行中プロシージャ名を退避、設定
  v_save_active_proc := g_active_proc;
  g_active_proc := 'pf_search_s101d_6';

  --拠点、エリア、グローバルエリアを取得
  select substr(user_alpha2, 3, 2)
       , substr(user_alpha2, 1, 2)
       , substr(user_alpha2, 5, 3)
    into v_base_code
       , v_area_code
       , v_global_area
   from  mas_loc
  where  ccn = p_ccn
    and  mas_loc = p_mas_loc;

  select count(1) into v_sel_count
  from c_s101d s101
   inner join (
     select w101.*
         , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                             ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
     from c_s101d w101
        inner join c_x113d x113
           on x113.ccn          = w101.ccn
          and x113.budget_group = w101.budget_group
        inner join mas_loc masl
           ON masl.ccn          = x113.ccn
          AND masl.mas_loc      = x113.mas_loc
     where w101.ccn             = p_ccn
       and w101.item            = p_item
       and w101.revision        = p_revision
       and p_effdate between w101.effbeg_date and w101.effend_date
       and substr(masl.user_alpha2, 5, 3) = v_global_area
   ) sub 
      on sub.ccn              = s101.ccn
     and sub.vendor           = s101.vendor      
     and sub.ven_loc          = s101.ven_loc     
     and sub.factory_div      = s101.factory_div 
     and sub.recv             = s101.recv        
     and sub.ship_loc         = s101.ship_loc    
     and sub.item             = s101.item        
     and sub.revision         = s101.revision    
     and sub.effbeg_date      = s101.effbeg_date 
     and sub.min_budget_group = s101.budget_group
  ;

  IF 1 = v_sel_count THEN

    select s101.* into v_s101d
    from c_s101d s101
     inner join (
       select w101.*
           , min(w101.budget_group) OVER ( PARTITION BY w101.ccn, w101.item, w101.revision
                                               ORDER BY w101.ccn, w101.item, w101.revision ) min_budget_group   -- 最小予算単位
       from c_s101d w101
          inner join c_x113d x113
             on x113.ccn          = w101.ccn
            and x113.budget_group = w101.budget_group
          inner join mas_loc masl
             ON masl.ccn          = x113.ccn
            AND masl.mas_loc      = x113.mas_loc
       where w101.ccn             = p_ccn
         and w101.item            = p_item
         and w101.revision        = p_revision
         and p_effdate between w101.effbeg_date and w101.effend_date
         and substr(masl.user_alpha2, 5, 3) = v_global_area
     ) sub 
        on sub.ccn              = s101.ccn
       and sub.vendor           = s101.vendor      
       and sub.ven_loc          = s101.ven_loc     
       and sub.factory_div      = s101.factory_div 
       and sub.recv             = s101.recv        
       and sub.ship_loc         = s101.ship_loc    
       and sub.item             = s101.item        
       and sub.revision         = s101.revision    
       and sub.effbeg_date      = s101.effbeg_date 
       and sub.min_budget_group = s101.budget_group
    ;
    
    -- 値補正
    v_s101d.recv := p_recv;
    v_s101d.effbeg_date := p_effdate;
    v_s101d.effend_date := null;
    
    -- 登録用に値をセットする
    pr_set_s301_by_s101_reference( p_process_id, p_bom_seq_key, p_budget_group, p_user_id, v_s101d, v_s301d);
    
    -- 手配マスタに1件追加
    pr_add_s301d( v_s301d );
    
    p_ins_count := p_ins_count + 1;
    v_find_flg := true;
    
    -- 処理結果ログ出力
    g_buffer := '手配マスタ検索 品番:' || p_item || ' 版数:' || p_revision || ' → 指定予算単位同一グローバルエリア内の、同一品番・版数で一致(参照予算単位:' || v_s101d.budget_group || ')';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    
  END IF;
  
  -- 実行中プロシージャ名を復元
  g_active_proc := v_save_active_proc;

  RETURN v_find_flg;

EXCEPTION

  WHEN OTHERS THEN

    g_buffer := '手配マスタ検索( 指定予算単位同一グローバルエリア内の、同一品番・版数 ) で エラー発生';
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);

    g_buffer := '会社コード：' || p_ccn;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '適用開始日：' || TO_CHAR(p_effdate, 'YYYY/MM/DD');
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '品番：' || p_item;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '版数：' || p_revision;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := 'マスタLOC：' || p_mas_loc;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '予算単位：' || p_budget_group;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    g_buffer := '受入：' || p_recv;
    C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    RAISE;

END pf_search_s101d_6;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得
  概要   : 手配マスタワークの登録データ作成する ( 手配マスタの設定値 )
  名前   : pr_set_s301_by_s101_match
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_sml_bom_key   : IN  構成順
    p_user_id       : IN  ユーザID
    p_s101d         : IN  手配マスタレコード
    p_s301d         : OUT 手配マスタワークレコード
*******************************************************************************/
PROCEDURE pr_set_s301_by_s101_match(
    p_process_id   IN  VARCHAR2
  , p_sml_bom_key  IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_s101d        IN  c_s101d%ROWTYPE
  , p_s301d        OUT c_s301d%ROWTYPE
  ) 
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_find_flg            BOOLEAN := false;
BEGIN

  -- レコードを編集
  p_s301d.process_id           := p_process_id;                   -- プロセスID
  p_s301d.ccn                  := p_s101d.ccn;                    -- 会社コード
  p_s301d.vendor               := p_s101d.vendor;                 -- 仕入先コード
  p_s301d.ven_loc              := p_s101d.ven_loc;                -- 仕入先LOC
  p_s301d.factory_div          := p_s101d.factory_div;            -- 仕入先工区
  p_s301d.recv                 := p_s101d.recv;                   -- 受入
  p_s301d.ship_loc             := p_s101d.ship_loc;               -- 出荷場
  p_s301d.item                 := p_s101d.ITEM;                   -- 品番
  p_s301d.revision             := p_s101d.REVISION;               -- 版数
  p_s301d.effbeg_date          := p_s101d.EFFBEG_DATE;            -- 適用開始日
  p_s301d.EFFEND_DATE          := p_s101d.EFFEND_DATE;            -- 適用終了日
  p_s301d.ORDER_TYPE           := p_s101d.ORDER_TYPE;             -- 手配区分
  p_s301d.SAFE_FACT            := p_s101d.SAFE_FACT;              -- 安全係数
  p_s301d.RUIBETSU             := p_s101d.RUIBETSU;               -- 類別
  p_s301d.TMC_UNIF_NUM         := p_s101d.TMC_UNIF_NUM;           -- TMC背番号
  p_s301d.UNIF_NUM             := p_s101d.UNIF_NUM;               -- 背番号
  p_s301d.ITEM_NAME            := p_s101d.ITEM_NAME;              -- 品名
  p_s301d.ACM_QTY              := p_s101d.ACM_QTY ;               -- 収容数
  p_s301d.BOX_TYPE             := p_s101d.BOX_TYPE;               -- 箱種
  p_s301d.BOX_CAPACITY         := p_s101d.BOX_CAPACITY;           -- 箱容積
  p_s301d.PAYEE                := p_s101d.PAYEE;                  -- 支払先
  p_s301d.PAYEE_FACTORY_DIV    := p_s101d.PAYEE_FACTORY_DIV;      -- 支払先工区
  p_s301d.DELV                 := p_s101d.DELV;                   -- 納入先
  p_s301d.DELV_FACTORY_DIV     := p_s101d.DELV_FACTORY_DIV;       -- 納入先工区
  p_s301d.ADDRESS              := p_s101d.ADDRESS;                -- 所番地
  p_s301d.DELIV_COURSE         := p_s101d.DELIV_COURSE;           -- 搬入コース
  p_s301d.topics_cust_supplied := p_s101d.topics_cust_supplied;   -- 自支給区分
  p_s301d.DELV_TYPE            := p_s101d.DELV_TYPE;              -- 納入区分
  p_s301d.KAN_ADJ_DIV          := p_s101d.KAN_ADJ_DIV;            -- かん調整区分
  p_s301d.CUT_FLG              := p_s101d.CUT_FLG;                -- 打切・設定変更フラグ
  p_s301d.BUDGET_GROUP         := p_s101d.BUDGET_GROUP;           -- 予算単位コード
  p_s301d.MENT_DIV             := p_s101d.MENT_DIV;               -- メンテナンス区分
  p_s301d.LINK_DATE            := p_s101d.LINK_DATE;              -- TOPICS連携日
  p_s301d.BOM_KEY              := p_sml_bom_key;                  -- 構成順
  p_s301d.REF_BUDGET_GRUP      := p_s101d.BUDGET_GROUP;           -- 参照元予算単位コード
  p_s301d.NOTSET_FLG           := c_notset_flg_FALSE;             -- 未設定フラグ( :設定済)
  p_s301d.user_alpha1          := p_s101d.user_alpha1;            -- ユーザ英字１
  p_s301d.user_alpha2          := p_s101d.user_alpha2;            -- ユーザ英字２
  p_s301d.user_alpha3          := p_s101d.user_alpha3;            -- ユーザ英字３
  p_s301d.user_num1            := p_s101d.user_num1;              -- ユーザ数字１
  p_s301d.user_num2            := p_s101d.user_num2;              -- ユーザ数字２
  p_s301d.user_num3            := p_s101d.user_num3;              -- ユーザ数字３
  p_s301d.user_date            := p_s101d.user_date;              -- ユーザ日付
  p_s301d.user_time            := p_s101d.user_time;              -- ユーザ時間
  p_s301d.lock_date            := TRUNC( SYSDATE);                             -- タイムスタンプ日付
  p_s301d.lock_time            := TO_CHAR( SYSDATE, 'HH24MISS');               -- タイムスタンプ時刻
  p_s301d.insert_dtm           := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
  p_s301d.insert_program       := c_program_name;                              -- データ登録元プログラム
  p_s301d.insert_id            := p_user_id;                                   -- データ登録元リソース
  p_s301d.update_dtm           := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
  p_s301d.update_program       := c_program_name;                              -- データ更新元プログラム
  p_s301d.update_id            := p_user_id;                                   -- データ更新元リソース
  
  RETURN;

END pr_set_s301_by_s101_match;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ取得
  概要   : 手配マスタワークの登録データ作成する ( 参照設定 )
  名前   : pr_set_s301_by_s101_reference
--------------------------------------------------------------------------------
  パラメタ一覧
    p_process_id    : IN  プロセスID
    p_sml_bom_key   : IN  構成順
    p_budget_group  : IN  予算単位
    p_user_id       : IN  ユーザID
    p_s101d         : IN  手配マスタレコード
    p_s301d         : OUT 手配マスタワークレコード
*******************************************************************************/
PROCEDURE pr_set_s301_by_s101_reference(
    p_process_id   IN  VARCHAR2
  , p_sml_bom_key  IN  VARCHAR2
  , p_budget_group IN  VARCHAR2
  , p_user_id      IN  VARCHAR2
  , p_s101d        IN  c_s101d%ROWTYPE
  , p_s301d        OUT c_s301d%ROWTYPE
  ) 
IS
  v_save_active_proc    CHAR(30);             -- 退避実行中プロシージャ名
  v_sel_count           NUMBER(10) := 0;      -- 検索件数
  
  v_find_flg            BOOLEAN := false;
BEGIN

  -- レコードを編集
  p_s301d.process_id           := p_process_id;                   -- プロセスID
  p_s301d.ccn                  := p_s101d.ccn;                    -- 会社コード
  p_s301d.vendor               := p_s101d.vendor;                 -- 仕入先コード
  p_s301d.ven_loc              := p_s101d.ven_loc;                -- 仕入先LOC
  p_s301d.factory_div          := p_s101d.factory_div;            -- 仕入先工区
  p_s301d.recv                 := p_s101d.recv;                   -- 受入
  p_s301d.ship_loc             := p_s101d.ship_loc;               -- 出荷場
  p_s301d.item                 := p_s101d.ITEM;                   -- 品番
  p_s301d.revision             := p_s101d.REVISION;               -- 版数
  p_s301d.effbeg_date          := p_s101d.EFFBEG_DATE;            -- 適用開始日
  p_s301d.EFFEND_DATE          := p_s101d.EFFEND_DATE;            -- 適用終了日
  p_s301d.ORDER_TYPE           := p_s101d.ORDER_TYPE;             -- 手配区分
  p_s301d.SAFE_FACT            := p_s101d.SAFE_FACT;              -- 安全係数
  p_s301d.RUIBETSU             := p_s101d.RUIBETSU;               -- 類別
  p_s301d.TMC_UNIF_NUM         := p_s101d.TMC_UNIF_NUM;           -- TMC背番号
  p_s301d.UNIF_NUM             := p_s101d.UNIF_NUM;               -- 背番号
  p_s301d.ITEM_NAME            := p_s101d.ITEM_NAME;              -- 品名
  p_s301d.ACM_QTY              := p_s101d.ACM_QTY ;               -- 収容数
  p_s301d.BOX_TYPE             := p_s101d.BOX_TYPE;               -- 箱種
  p_s301d.BOX_CAPACITY         := p_s101d.BOX_CAPACITY;           -- 箱容積
  p_s301d.PAYEE                := p_s101d.PAYEE;                  -- 支払先
  p_s301d.PAYEE_FACTORY_DIV    := p_s101d.PAYEE_FACTORY_DIV;      -- 支払先工区
  p_s301d.DELV                 := p_s101d.DELV;                   -- 納入先
  p_s301d.DELV_FACTORY_DIV     := p_s101d.DELV_FACTORY_DIV;       -- 納入先工区
  p_s301d.ADDRESS              := p_s101d.ADDRESS;                -- 所番地
  p_s301d.DELIV_COURSE         := p_s101d.DELIV_COURSE;           -- 搬入コース
  p_s301d.TOPICS_CUST_SUPPLIED := p_s101d.TOPICS_CUST_SUPPLIED;    -- 自支給区分
  p_s301d.DELV_TYPE            := p_s101d.DELV_TYPE;              -- 納入区分
  p_s301d.KAN_ADJ_DIV          := p_s101d.KAN_ADJ_DIV;            -- かん調整区分
  p_s301d.CUT_FLG              := p_s101d.CUT_FLG;                -- 打切・設定変更フラグ
  p_s301d.BUDGET_GROUP         := p_budget_group;                 -- 予算単位コード
  p_s301d.MENT_DIV             := p_s101d.MENT_DIV;               -- メンテナンス区分
  p_s301d.LINK_DATE            := p_s101d.LINK_DATE;              -- TOPICS連携日
  p_s301d.BOM_KEY              := p_sml_bom_key;                  -- 構成順
  p_s301d.REF_BUDGET_GRUP      := p_s101d.BUDGET_GROUP;           -- 参照元予算単位コード
  p_s301d.NOTSET_FLG           := c_notset_flg_TRUE;              -- 未設定フラグ(Y:未設定)
  p_s301d.user_alpha1          := p_s101d.user_alpha1;            -- ユーザ英字１
  p_s301d.user_alpha2          := p_s101d.user_alpha2;            -- ユーザ英字２
  p_s301d.user_alpha3          := p_s101d.user_alpha3;            -- ユーザ英字３
  p_s301d.user_num1            := p_s101d.user_num1;              -- ユーザ数字１
  p_s301d.user_num2            := p_s101d.user_num2;              -- ユーザ数字２
  p_s301d.user_num3            := p_s101d.user_num3;              -- ユーザ数字３
  p_s301d.user_date            := p_s101d.user_date;              -- ユーザ日付
  p_s301d.user_time            := p_s101d.user_time;              -- ユーザ時間
  p_s301d.lock_date            := TRUNC( SYSDATE);                             -- タイムスタンプ日付
  p_s301d.lock_time            := TO_CHAR( SYSDATE, 'HH24MISS');               -- タイムスタンプ時刻
  p_s301d.insert_dtm           := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
  p_s301d.insert_program       := c_program_name;                              -- データ登録元プログラム
  p_s301d.insert_id            := p_user_id;                                   -- データ登録元リソース
  p_s301d.update_dtm           := TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
  p_s301d.update_program       := c_program_name;                              -- データ更新元プログラム
  p_s301d.update_id            := p_user_id;                                   -- データ更新元リソース
  
  RETURN;

END pr_set_s301_by_s101_reference;


END C_S0101Q;
/
