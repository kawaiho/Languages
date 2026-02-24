CREATE OR REPLACE PACKAGE C_S0302Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICSかんばんマスタ連携バッチ
  概要   : 追加/変更された手配マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : C_S0302Q
  履歴   :
    2017-10-12  FJ)S.ITOH         新規作成  V1.000
    201*-**-**  **)*.*****        更新      V1.001
        ・変更内容
*******************************************************************************/
  
  -- TOPICSかんばんマスタ連携バッチ(コミットあり)
  PROCEDURE pr_s0302q_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );
  
  -- TOPICSかんばんマスタ連携バッチ(コミットなし)
  PROCEDURE pr_s0302q_sub_main(
      p_job_code                 IN  VARCHAR2      -- ジョブコード
    , p_batch_date               IN  VARCHAR2      -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2      -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2      -- ユーザID
    , p_ccn                      IN  VARCHAR2      -- 会社コード
    , p_out_message_cd           OUT VARCHAR2      -- メッセージコード
    , p_out_result               OUT VARCHAR2      -- 処理結果コード
  );

END C_S0302Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0302Q AS

  ----------------------------
  -- 共通グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S0302Q';     -- PG名称
  c_bat_id                    CONSTANT VARCHAR2(6)   := 'S0302B';       -- バッチID
  
  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s0302q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s0302q_sub_main';   -- コミットなし
  
  ----------------------------
  -- 共通グローバル変数定義
  ----------------------------
  /*******共通定義(変更禁止）****************************************************************************************/
  /**/ --【共通定数のコピー】
  /**/ g_msg_id         CONSTANT C_S9901Q.tbl_msg_id     := C_S9901Q.g_tbl_msg_id;       -- 個別のメッセージID
  /**/ g_const_char     CONSTANT C_S9902Q.tbl_const_char := C_S9902Q.g_tbl_const_char;   -- 文字型の定数(30)
  /**/ g_const_num      CONSTANT C_S9902Q.tbl_const_num  := C_S9902Q.g_tbl_const_num;    -- 数値型の定数(12,4)
  /**/ g_tbl_div_no     CONSTANT C_S9903Q.tbl_div_no     := C_S9903Q.g_tbl_div_no;       -- 区分コード
  /**/ g_tbl_div_dtl_no CONSTANT C_S9903Q.tbl_div_dtl_no := C_S9903Q.g_tbl_div_dtl_no;   -- 区分明細コード
  /**/ g_tbl_code_key1  CONSTANT C_S9903Q.tbl_code_key1  := C_S9903Q.g_tbl_code_key1;    -- コードキー1
  /**/ g_tbl_code_key2  CONSTANT C_S9903Q.tbl_code_key2  := C_S9903Q.g_tbl_code_key2;    -- コードキー2
  /**/
  /**/ --【共通情報】
  /**/ g_sub_program_name          CHAR(30)       := NULL;         -- 実行中サブプログラム名
  /**/ g_sys_info                  C_S9910Q.rec_sys_info;          -- システム共通情報
  /**/ g_exe_timestamp             TIMESTAMP      := NULL;         -- 実行時間記録用の変数
  /**/ 
  /**/ --【各プロシージャで使用する変数】
  /**/ g_buffer                    VARCHAR2(1024) := NULL;         -- 作業領域
  /**/ g_debug_buffer              VARCHAR2(2048) := NULL;         -- デバッグ情報
  /**/ g_peve_date                 DATE           := NULL;         -- peve業務日付
  /**/ g_exe_user_id               c_s104d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/
  
  /* 共通定義の使い方 */
  --【定数の参照】
  --    使用例  g_msg_id('c_msg_id_W0130').val ・W0130のメッセージIDが取得できます。
  --    使用例  g_const_char('定数名').val     ・文字型の定数が取得できます。
  --            g_tbl_code_key1('定数名').val  ・汎用マスターのコードキー１が取得できます。
  --【各プロシージャで使用する変数】
  --    g_buffer       := '文字列';       ・出力するメ	ッセージを記述します。
  --    g_debug_buffer := '文字列';       ・デバッグ情報として出力したい内容を記述します。
  --    g_peve_date                       ・業務日付が入っています。
  --    g_exe_user_id                     ・ユーザIDが入っています。。
  --    g_is_err                          ・エラー判定で使用する共通変数です。
  --       使用例
  --          g_is_err := ( A IS NULL );  ・AがNULLならエラーにする（)内の結果がTRUE、FALSEで返されます。
  --          IF g_is_err THEN
  --             エラー処理
  --          END IF;
  --       ※IF文の判定条件の書き方
  --         ①プロシージャ毎に変数を定義(複数作成してもよいが、プロシージャ毎に1からの連番で付与すること)
  --             v_is_true1             BOOLEAN       := FALSE;            -- IF判定フラグ①
  --             v_is_true2             BOOLEAN       := FALSE;            -- IF判定フラグ②
  --         ②判定条件をIF文の直前に記述する
  --             -- IF文の条件判定(記述例）
  --             v_is_true1 := ( 値A = 値B );   ※判定①
  --             IF NOT v_is_true1 THEN
  --               v_is_true2 := ( 値A < 値B );   ※判定②
  --             END IF;
  --             -- 上記の判定結果を元に処理
  --             IF v_is_true1 THEN
  --                判定①がTRUEの場合の処理
  --             ELSIF v_is_true2 THEN
  --                判定②がTRUEの場合の処理
  --             END IF;
  --
  -- 【インプットパラメタを設定する変数】
  --    使用例   g_tbl_input_param(1).key          := '会社コード(p_ccn)';   ・項目名を設定します。
  --             g_tbl_input_param(1).value        := p_ccn;                 ・パラメタの値を設定します。※文字列に変換すること
  --             g_tbl_input_param(1).not_null_flg := TRUE;                  ・必須チェックを行うか設定します。
  --             ※添え字は1からの連番を直接記述してください。
  /***************************************************************************************************************/
  
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_yes_flg                   CONSTANT VARCHAR2(30)  := g_const_char('c_yes_flg').val;
  c_null_string               CONSTANT VARCHAR2(30)  := g_const_char('c_glovia_null_string').val;   -- 空文字
  c_item_rev_connect          CONSTANT CHAR(1)       := '-';                                        -- 品目と版数をつなぐ文字
  c_topics_order              CONSTANT CHAR(1)       := g_const_char('c_order_topics').val;         -- TOPICS発注
  
  -- TOPICS連携用の固定文字
  c_update_txt                CONSTANT CHAR(1)       := g_const_char('c_topics_update_string').val;
  c_suppress_num              CONSTANT CHAR(1)       := g_const_char('c_topics_num_blank_string').val;
  c_suppress_blank            CONSTANT CHAR(1)       := g_const_char('c_topics_blank_string').val;
  
  -- メンテナンス区分
  c_mente_kbn_none            CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_none').val;
  c_mente_kbn_add             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_add').val;
  c_mente_kbn_del             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_del').val;
  c_mente_kbn_upd             CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_upd').val;
  c_mente_kbn_bat_add         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_add').val;
  c_mente_kbn_bat_del         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_del').val;
  c_mente_kbn_bat_upd         CONSTANT NUMBER(1)     := g_const_num('c_mente_kbn_bat_upd').val;
  
  -- TOPICS連携の送信フォルダ取得
  c_mas_loc_all               CONSTANT VARCHAR2(3)            := g_const_char('c_all').val;                             -- MAS_LOC
  c_code_key1                 CONSTANT c_x107d.code_key1%TYPE := g_tbl_code_key1('c_topics_link_dir_key1').val;         -- 汎用マスタ    ：コードキー１
  c_div_no                    CONSTANT c_a120d.div_no%TYPE    := g_tbl_div_no('c_div_topics_kankyo_no').val;            -- 区分明細マスタ：区分コード
  
  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_format_tbl1  C_S9911Q.tbl_text_rec_type;   -- テキストファイル(看板登録)のフォーマット
  g_format_tbl2  C_S9911Q.tbl_text_rec_type;   -- テキストファイル(かんばん変更)のフォーマット
  g_format_tbl3  C_S9911Q.tbl_text_rec_type;   -- テキストファイル(収容数変更)のフォーマット
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- TOPICS連携対象の送信ファイルフォルダ一覧
  CURSOR cur_topics_link(
      x_ccn            c_x107d.ccn%TYPE        -- 会社コード
  )
  IS
      SELECT
        div_dtl.free_alpha1         AS topics_mas_loc     -- TOPICS連携用マスタロケーション
      , code_mst.code_key2          AS kankyo_no          -- TOPICS環境識別番号
      , code_mst.characters_long1   AS send_dir           -- TOPICS連携用の送信ファイルフォルダ名
      ,    g_const_char('c_topics_file_kanban_add').val   -- かんばん登録一時ファイル名
        || code_mst.code_key2                             --     マスタ名
        || g_const_char('c_topics_file_ext').val          --   + TOPICS環境識別番号
                                    AS  file_name1        --   + 拡張子
      ,    g_const_char('c_topics_file_kanban_upd').val   -- かんばん変更一時ファイル名
        || code_mst.code_key2                             --     マスタ名
        || g_const_char('c_topics_file_ext').val          --   + TOPICS環境識別番号
                                    AS  file_name2        --   + 拡張子
      ,    g_const_char('c_topics_file_syuyosu').val      -- 収容数変更一時ファイル名
        || code_mst.code_key2                             --     マスタ名
        || g_const_char('c_topics_file_ext').val          --   + TOPICS環境識別番号
                                    AS  file_name3        --   + 拡張子
    FROM
      c_x107d code_mst            /** [汎用マスタ] **/
      INNER JOIN  c_a120d div_dtl /** [区分明細マスタ] **/
        ON  code_mst.ccn       = div_dtl.ccn           -- 会社コード
       AND  code_mst.code_key2 = div_dtl.div_dtl_no    -- コードキー2(区分明細コード)
    WHERE
           code_mst.ccn       = x_ccn          -- 会社コード
      AND  code_mst.mas_loc   = c_mas_loc_all  -- マスタロケーション
      AND  code_mst.code_key1 = c_code_key1    -- コードキー１
      AND  div_dtl.div_no     = c_div_no       -- 区分コード
    ORDER BY
        div_dtl.free_alpha1  ASC
  ;
  
  -- カーソルの取得結果を格納するテーブル（TOPICS連携対象の送信ファイルフォルダ一覧の取得結果）
  TYPE tbl_cur_link_type IS TABLE OF cur_topics_link%ROWTYPE INDEX BY PLS_INTEGER;
  g_tbl_topics_link_result   tbl_cur_link_type;
  
  -- ファイル作成データの取得カーソル
  CURSOR cur_output_data(
      p_mas_loc        c_s103d.mas_loc%TYPE    -- マスタロケーション
  )
  IS
    SELECT
        mst1.vendor                                -- 仕入先コード
      , mst1.ven_loc                               -- 仕入先LOC
      , mst1.factory_div                           -- 仕入先工区
      , mst1.recv                                  -- 受入
      , mst1.ship_loc                              -- 出荷場
      , mst1.item                                  -- 品番
      , mst1.revision                              -- 版数
      , mst1.effbeg_date                           -- 適用開始日
      , mst1.effend_date                           -- 適用終了日
      , mst1.order_type                            -- 手配区分
      , mst1.safe_fact                             -- 安全係数
      , mst1.ruibetsu                              -- 類別
      , mst1.tmc_unif_num                          -- TMC背番号
      , mst1.unif_num                              -- 背番号
      , mst1.item_name                             -- 品名
      , mst1.acm_qty                               -- 収容数
      , mst1.box_type                              -- 箱種
      , mst1.box_capacity                          -- 箱容積
      , mst1.payee                                 -- 支払先
      , mst1.payee_factory_div                     -- 支払先工区
      , mst1.delv                                  -- 納入先
      , mst1.delv_factory_div                      -- 納入先工区
      , mst1.address                               -- 所番地
      , mst1.deliv_course                          -- 搬入コース
      , mst1.topics_cust_supplied                  -- TOPICS自支給区分
      , mst1.delv_type                             -- 納入区分
      , mst1.kan_adj_div                           -- かん調整区分
      , mst1.cut_flg                               -- 打切・設定変更フラグ
      , mst1.ment_div                              -- メンテナンス区分
      , mst1.budget_group                          -- 予算単位コード
      , SUBSTR(ysn1.user_alpha3,1,4) AS line_name            -- ライン名
      , itc1.cust_supplied           AS itc_cust_supplied    -- 自支給区分
    FROM
      c_s101d  mst1             /* 手配マスタ */
    INNER JOIN c_x113d ysn1     /* 予算単位マスタ */
     ON   ysn1.ccn          = mst1.ccn          -- 会社コード
     AND  ysn1.budget_group = mst1.budget_group --予算単位コード
    INNER JOIN itccnadd itc1   /* 品目マスタ追加情報 */
     ON   itc1.ccn          = mst1.ccn          -- 会社コード
     AND  itc1.item         = mst1.item         -- 品目
     AND  itc1.revision     = mst1.revision     -- 版数
    INNER JOIN c_s103d sir1   /* 手配仕入先マスタ */
     ON   sir1.ccn         = mst1.ccn           -- 会社コード
     AND  sir1.vendor      = mst1.vendor        -- 仕入先コード
     AND  sir1.ven_loc     = mst1.ven_loc       -- 仕入先LOC
     AND  sir1.factory_div = mst1.factory_div   -- 出荷場
     AND  sir1.recv        = mst1.recv          -- 受入
    WHERE
           mst1.ment_div IN (     c_mente_kbn_bat_add     -- メンテナンス区分が
                                , c_mente_kbn_bat_del     -- バッチ処理中の追加、削除、修正のいずれか
                                , c_mente_kbn_bat_upd
                            )
      AND  SUBSTR(sir1.mas_loc,1,2) = p_mas_loc
      AND  mst1.effbeg_date BETWEEN sir1.effbeg_date
                                AND sir1.effend_date
    ORDER BY
        mst1.ccn          ASC                 -- 会社コード
      , mst1.vendor       ASC                 -- 仕入先コード
      , mst1.ven_loc      ASC                 -- 仕入先LOC
      , mst1.factory_div  ASC                 -- 仕入先工区
      , mst1.recv         ASC                 -- 受入
      , mst1.ship_loc     ASC                 -- 出荷場
      , mst1.effbeg_date  ASC                 -- 適用開始日
  ;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_user_id            IN  VARCHAR2  -- IN  ユーザID
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
  );
  
  -- バッチロック制御テーブルの確認処理
  FUNCTION fn_chk_bat_locktbl(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
  )RETURN BOOLEAN;
  
  -- バッチロック制御テーブル開始処理
  PROCEDURE pr_bat_lock_start(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- 一時ファイル存在確認
  PROCEDURE pr_chk_topics_link_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS連携開始処理
  PROCEDURE pr_topics_link_start(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS連携ファイル作成処理
  PROCEDURE pr_create_topics_link_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- 前回登録データの取得
  FUNCTION fn_get_old_data(
      p_ccn               IN c_s101d.ccn%TYPE              --  会社コード
    , p_vendor            IN c_s101d.vendor%TYPE           --  仕入先コード
    , p_ven_loc           IN c_s101d.ven_loc%TYPE          --  仕入先LOC
    , p_factory_div       IN c_s101d.factory_div%TYPE      --  仕入先工区
    , p_recv              IN c_s101d.recv%TYPE             --  受入
    , p_ship_loc          IN c_s101d.ship_loc%TYPE         --  出荷場
    , p_item              IN c_s101d.item%TYPE             --  品番
    , p_revision          IN c_s101d.revision%TYPE         --  版数
    , p_effbeg_date       IN c_s101d.effbeg_date%TYPE      --  適用開始日
  ) RETURN c_s101d%ROWTYPE;
  
  -- かんばん登録のテキストデータ作成
  PROCEDURE pr_kbn_add_output(
      p_rec                IN     cur_output_data%ROWTYPE         -- カーソル「cur_output_data」のレコード
    , p_lt_text            IN OUT C_S9910Q.array_bufer_type       -- テキストファイルド
  );
  
  -- かんばん変更のテキストデータ作成
  PROCEDURE pr_kbn_upd_output(
      p_rec                IN     cur_output_data%ROWTYPE         -- カーソル「cur_output_data」のレコード
    , p_lt_text            IN OUT C_S9910Q.array_bufer_type       -- テキストファイルド
  );
  
  -- 収容数変更のテキストデータ作成
  PROCEDURE pr_kbn_syuyosu_output(
      p_rec                IN     cur_output_data%ROWTYPE         -- カーソル「cur_output_data」のレコード
    , p_lt_text            IN OUT C_S9910Q.array_bufer_type       -- テキストファイルド
  );
  
  -- TOPICS送信バッチ呼出
  PROCEDURE pr_call_send_topics_file(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- TOPICS連携ファイルを削除する
  PROCEDURE pr_del_topics_file(
      p_mst_name           IN  VARCHAR2  -- IN  マスタ登録名
  );
  
  -- TOPICS連携終了処理
  PROCEDURE pr_topics_link_end(
      p_ccn                IN  VARCHAR2  -- IN  会社コード
    , p_out_message_cd     OUT VARCHAR2  -- OUT メッセージコード
    , p_out_result         OUT VARCHAR2  -- OUT 処理結果コード
    , p_out_exe_flg        OUT BOOLEAN   -- OUT 処理継続フラグ
  );
  
  -- バッチロック制御テーブル終了処理
  PROCEDURE pr_bat_lock_end(
      p_ccn                IN     VARCHAR2    -- IN  会社コード
    , p_out_message_cd     IN OUT VARCHAR2    -- IN OUT メッセージコード
    , p_out_result         IN OUT VARCHAR2    -- IN OUT 処理結果コード
    , p_out_exe_flg        OUT    BOOLEAN     -- OUT 処理継続フラグ
  );


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばんマスタ連携
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s0302q_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : ジョブコード- 
    p_batch_date              : バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : ログディレクトリ
    p_user_id                 : ユーザID
    p_ccn                     : 会社コード
    p_out_message_cd          : メッセージコード
    p_out_result              : 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0302q_main(
    p_job_code              IN  VARCHAR2
  , p_batch_date            IN  VARCHAR2
  , p_log_directory         IN  VARCHAR2
  , p_user_id               IN  VARCHAR2
  , p_ccn                   IN  VARCHAR2
  , p_out_message_cd        OUT VARCHAR2
  , p_out_result            OUT VARCHAR2
) 
IS
  v_is_true   BOOLEAN  := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := 'pr_s0302q_main';
  
  -- サブメイン処理の呼出
  pr_s0302q_sub_main(   p_job_code
                      , p_batch_date
                      , p_log_directory
                      , p_user_id
                      , p_ccn
                      , p_out_message_cd
                      , p_out_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN  COMMIT;
               ELSE  ROLLBACK;
  END IF;

  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s0302q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばんマスタ連携
  概要   : 主処理の呼出しを行う。
  名前   : pr_s0302q_sub_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_job_code                : IN  ジョブコード
    p_batch_date              : IN  バッチ起動年月日(YYYYMMMDDHH24MISS)
    p_log_directory           : IN  ログディレクトリ
    p_user_id                 : IN  ユーザID
    p_ccn                     : IN  会社コード
    p_out_message_cd          : OUT メッセージコード
    p_out_result              : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_s0302q_sub_main(
    p_job_code                IN  VARCHAR2
  , p_batch_date              IN  VARCHAR2
  , p_log_directory           IN  VARCHAR2
  , p_user_id                 IN  VARCHAR2
  , p_ccn                     IN  VARCHAR2
  , p_out_message_cd          OUT VARCHAR2
  , p_out_result              OUT VARCHAR2
)
IS
v_is_true    BOOLEAN := FALSE;
BEGIN
  /*******共通定義(変更禁止）*******************/
  /**/  -- グローバル変数(入力パラメタ)初期化
  /**/  g_tbl_input_param.DELETE;
  /**/  g_exe_user_id := NULL;
  /**/  -- peve業務日付の取得とユーザIDの設定
  /**/  g_peve_date   := C_S9910Q.fn_get_peve_date(p_ccn);
  /**/  g_exe_user_id := p_user_id;
  /**/  -- 共通初期化処理と処理開始呼出
  /**/  C_S9910Q.pr_call_init( g_sys_info, p_ccn, p_batch_date, p_log_directory, c_program_name, p_job_code, g_sub_program_name, g_const_char('c_log_type_date').val);
  /**/  C_S9910Q.pr_call_start( g_sys_info, c_call_procedure_sub_name, g_exe_timestamp, g_peve_date);
  /********************************************/
  
  -- パラメタ追加
  -- 1からの連番
  g_tbl_input_param(1).key          := 'ジョブコード[p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日[p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ[p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;

  g_tbl_input_param(4).key          := 'ユーザID[p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード[p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  
  -- パラメタ必須チェックがOKならmain処理をする
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF  v_is_true THEN
    -- 主処理
    pr_main(  p_ccn              -- 会社コード
            , p_user_id          -- ユーザID
            , p_out_message_cd   -- メッセージコード
            , p_out_result       -- 処理結果コード
           );
  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result, g_peve_date);
  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_out_message_cd, p_out_result);
    RETURN;
END pr_s0302q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 追加/変更された手配マスタの情報をTOPICSのI/Fファイルに出力し、
           TOPICS側のサーバにファイルをコピーする。
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn             : IN  会社コード
    p_user_id         : IN  ユーザID
    p_out_message_cd  : OUT メッセージコード
    p_out_result      : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn              IN  VARCHAR2
  , p_user_id          IN  VARCHAR2
  , p_out_message_cd   OUT VARCHAR2
  , p_out_result       OUT VARCHAR2
)
IS
  v_exe_flg    BOOLEAN := FALSE;       -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_exception             EXCEPTION;   -- ユーザ定義のEXCEPTION
BEGIN

  /*** 処理ルール（pr_main） ***/
  /*** ①サブプログラムでは、処理継続フラグが設定される。（ TRUE or FALSE ）         ***/
  /*** ②FALSE（処理継続不可）になった場合は、一律RETURNする(後処理は呼出し元がやる）***/
  /**  ③「エラーメッセージ」は、各プロシージャ内で出力し、最小限にとどめる          ***/
  
  -- 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
    -- □バッチロック制御チェック処理
  v_exe_flg := fn_chk_bat_locktbl(p_ccn);
  IF NOT v_exe_flg THEN 
    p_out_message_cd := g_msg_id('c_msg_id_W1272').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN; 
  END IF;
  
  -- □バッチロック制御テーブル更新処理(開始)
  pr_bat_lock_start(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN RETURN; 
  END IF;
  
  FOR i IN 1..1
  LOOP
    -- ■TOPICS連携ファイルの存在チェック
    pr_chk_topics_link_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携開始処理
    pr_topics_link_start(p_ccn, p_out_message_cd, p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携ファイル作成処理
    pr_create_topics_link_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS送信バッチ呼出
    pr_call_send_topics_file( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
    -- ■TOPICS連携終了処理
    pr_topics_link_end( p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    EXIT WHEN NOT(v_exe_flg);
    
  END LOOP;
  
  -- □バッチロック制御テーブル更新処理(終了)
  pr_bat_lock_end(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    RAISE v_exception;
  END IF;
  
  -- 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN v_exception THEN
    -- TOPICSサーバ送信処理失敗
    IF   p_out_result = g_const_char('c_result_warning').val
      OR p_out_result = g_const_char('c_result_error').val THEN
      -- TOPICSサーバ送信処理失敗時にエラーハンドリングされている
      RETURN;
    ELSE
      -- TOPICSサーバ送信処理失敗時にエラーハンドリングされていない(予期せぬエラー）
      RAISE;
    END IF;
  WHEN OTHERS THEN
    -- 上記以外のエラー
    -- □バッチロック制御テーブル更新処理(終了)
    pr_bat_lock_end(p_ccn, p_out_message_cd , p_out_result, v_exe_flg);
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : ファンクション
  機能   : バッチロック制御チェック処理
  概要   : バッチロック制御テーブルを参照し、処理中でないか判定する。
  名前   : fn_chk_bat_locktbl
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
--------------------------------------------------------------------------------
  戻り値
    TRUE:処理中でない(実行可能)   FALSE:処理中(実行不可)
*******************************************************************************/
FUNCTION fn_chk_bat_locktbl(
    p_ccn                IN  VARCHAR2
)RETURN BOOLEAN
IS
  v_runflg       c_s105d.run_flg%TYPE  := NULL;             -- 実行中フラグ(取得値)
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'fn_chk_bat_locktbl', g_exe_timestamp);
  
  -- バッチロック制御テーブルの確認
  SELECT 
    trn.run_flg
  INTO
    v_runflg
  FROM
    c_s105d  trn
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
    AND trn.run_flg = c_yes_flg
  ;
  
  /*** -- DEBUG -- ***/
  g_debug_buffer := '◆バッチ処理実行中◆';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  /*** -- DEBUG -- ***/
  
  -- 正常終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  -- 取得できた場合は、バッチ処理実行中なのでFALSEを返す
  RETURN FALSE;
  
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 取得件数が0件:バッチ処理を行っていない為、TRUEを返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
    RETURN TRUE;
  WHEN OTHERS THEN
    RAISE;
END fn_chk_bat_locktbl;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック開始処理
  概要   : バッチロック制御テーブルを実行中で更新する。
  名前   : pr_bat_lock_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_start(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_start', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  BEGIN
    -- ①バッチロック制御テーブルの更新
    UPDATE c_s105d trn
    SET   
        trn.run_flg        = c_yes_flg                                      -- 実行中フラグ(Y)
      , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
      , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
      , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
      , trn.update_program = c_program_name                                 -- データ更新元プログラム
      , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
    WHERE
          trn.ccn     = p_ccn
      AND trn.bat_id  = c_bat_id
    ;
  EXCEPTION
    WHEN OTHERS THEN
      p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
      p_out_result     := g_const_char('c_result_error').val;
      RETURN;
  END;
  
  v_is_true := (SQL%ROWCOUNT > 0);
  IF v_is_true THEN
     -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]更新(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  ELSE
    -- ②更新が空振りの場合はデータを追加
    BEGIN
       INSERT INTO c_s105d trn
       (   trn.ccn                  -- 会社コード
         , trn.bat_id               -- バッチID
         , trn.run_flg              -- 実行中フラグ
         , trn.lock_date            -- タイムスタンプ日付
         , trn.lock_time            -- タイムスタンプ時刻
         , trn.insert_dtm           -- データ登録日時
         , trn.insert_program       -- データ登録元プログラム
         , trn.insert_id            -- データ登録元リソース
         , trn.update_dtm           -- データ更新日時
         , trn.update_program       -- データ更新元プログラム
         , trn.update_id            -- データ更新元リソース
       )VALUES(
           p_ccn
         , c_bat_id
         , c_yes_flg
         , TRUNC(SYSDATE)
         , TO_CHAR(SYSDATE , 'HH24MISS')
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
         , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')
         , c_program_name
         , g_exe_user_id
       );
    EXCEPTION
      WHEN OTHERS THEN
        p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
        p_out_result     := g_const_char('c_result_error').val;
        RETURN;
    END;
    -- 処理件数を出力
    g_buffer := '      ■バッチロック制御[C_S105D]追加(開始)件数：' || TO_CHAR(SQL%ROWCOUNT);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  END IF;
 
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : バッチロック制御テーブルロック終了処理
  概要   : バッチロック制御テーブルを処理終了で更新する。
  名前   : pr_bat_lock_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN     会社コード
    p_out_message_cd   : IN OUT メッセージコード
    p_out_result       : IN OUT 処理結果コード
    p_out_exe_flg      : OUT    処理継続フラグ
*******************************************************************************/
PROCEDURE pr_bat_lock_end(
    p_ccn                IN     VARCHAR2
  , p_out_message_cd     IN OUT VARCHAR2
  , p_out_result         IN OUT VARCHAR2
  , p_out_exe_flg        OUT    BOOLEAN
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_is_true  BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_bat_lock_end', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- バッチロック制御テーブルの更新
  UPDATE c_s105d trn
  SET
      trn.run_flg        = c_null_string                                  -- 処理終了(ブランク)
    , trn.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
    , trn.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
    , trn.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
    , trn.update_program = c_program_name                                 -- データ更新元プログラム
    , trn.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
        trn.ccn     = p_ccn
    AND trn.bat_id  = c_bat_id
  ;
  
  -- 処理件数を出力
  g_buffer := '      ■バッチロック制御[C_S105D]更新(終了)件数：' || TO_CHAR(SQL%ROWCOUNT);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 前処理の結果に応じて戻り値を判定する
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF v_is_true THEN
    -- 正常終了
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    p_out_exe_flg    := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  ELSE
    -- メッセージコードと処理結果は、前処理で異常終了した結果をそのまま返す
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  END IF;
  
  -- 処理終了
  COMMIT;
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0341').val;
    p_out_result     := g_const_char('c_result_error').val;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
END pr_bat_lock_end;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 各種一時ファイルの存在確認
  概要   : TOPICS連携対象フォルダを参照し、連携前のファイルが残っていないか確認する。
  名前   : pr_chk_topics_link_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_chk_topics_link_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_exist_flg    BOOLEAN := FALSE;         -- 連携ファイル存在フラグ
  v_cur_rec      cur_topics_link%ROWTYPE;  -- カーソルの結果を格納するレコード
  v_file_size    NUMBER  := 0;
  v_block_size   NUMBER  := 0;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_chk_topics_link_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
 
  --各一時ファイル存在確認
  -- TOPICS連携ファイルの存在確認
  OPEN cur_topics_link( p_ccn );
  LOOP
    -- カーソルから１行取り出す(取り出せなかったら処理を終了する）
    FETCH cur_topics_link INTO v_cur_rec; 
    EXIT WHEN  cur_topics_link%NOTFOUND;
    
    -- レコードチェック
    g_is_err := (    ( c_null_string = NVL(v_cur_rec.topics_mas_loc, c_null_string ) )
                  OR ( c_null_string = NVL(v_cur_rec.kankyo_no,      c_null_string ) )
                  OR ( c_null_string = NVL(v_cur_rec.send_dir,       c_null_string ) )
                );
    IF g_is_err THEN
       -- エラーメッセージ出力
       g_buffer := '■エラー マスタに未設定項目があります。';
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    汎用マスタ   (自由項目英字１) : ' || v_cur_rec.topics_mas_loc;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    区分明細マスタ(コードキー２)  : ' || v_cur_rec.kankyo_no;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       g_buffer := '    区分明細マスタ(長文字１)      : ' || v_cur_rec.send_dir;
       C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
       EXIT;
    END IF;
    
    -- 取得結果を格納
    g_tbl_topics_link_result(cur_topics_link%ROWCOUNT) := v_cur_rec;
    
    -- かんばん登録一時ファイル(ファイルが存在していたら処理を終了)
    UTL_FILE.FGETATTR( v_cur_rec.send_dir, v_cur_rec.file_name1, v_exist_flg ,v_file_size , v_block_size);
    EXIT WHEN v_exist_flg;
    
    -- かんばん変更一時ファイル(ファイルが存在していたら処理を終了)
    UTL_FILE.FGETATTR( v_cur_rec.send_dir, v_cur_rec.file_name2, v_exist_flg ,v_file_size , v_block_size);
    EXIT WHEN v_exist_flg;
    
    --収容数変更一時ファイル(ファイルが存在していたら処理を終了)
    UTL_FILE.FGETATTR( v_cur_rec.send_dir, v_cur_rec.file_name3, v_exist_flg ,v_file_size , v_block_size);
    EXIT WHEN v_exist_flg;
    
  END LOOP;
  CLOSE cur_topics_link;
  
  /** 処理確認 **/
  IF NOT g_is_err THEN
    -- カーソル取得結果が0件 でないか判定
    g_is_err := g_tbl_topics_link_result.COUNT = 0;
  END IF;
  
  -- マスタに未設定項目がある または カーソル取得結果が0件
  IF g_is_err THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0316').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
  -- 送信ファイルが存在していないか判定
  ELSIF v_exist_flg THEN
    p_out_message_cd := g_msg_id('c_msg_id_W1272').val;
    p_out_result     := g_const_char('c_result_warning').val;
    RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF (cur_topics_link%ISOPEN) THEN  -- カーソルが開いていたら
       CLOSE cur_topics_link;         -- カーソルを閉じる
    END IF; 
    RAISE;
END pr_chk_topics_link_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携開始処理
  概要   : TOPICS連携開始処理をする。
  名前   : pr_topics_link_start
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_topics_link_start(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count NUMBER(5) := 0;                                         -- 更新件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_topics_link_start', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 手配マスタの更新
  UPDATE  c_s101d  mst1
     SET  mst1.ment_div =  CASE mst1.ment_div    -- メンテナンス区分
                             WHEN c_mente_kbn_add THEN c_mente_kbn_bat_add    -- 追加 → バッチ処理中(追加)
                             WHEN c_mente_kbn_del THEN c_mente_kbn_bat_del    -- 削除 → バッチ処理中(削除)
                             WHEN c_mente_kbn_upd THEN c_mente_kbn_bat_upd    -- 更新 → バッチ処理中(更新)
                           END
        , mst1.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
        , mst1.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
        , mst1.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , mst1.update_program = c_program_name                                 -- データ更新元プログラム
        , mst1.update_id      = g_exe_user_id                                  -- データ更新元リソース
  WHERE
     (   mst1.ccn          -- 会社コード
       , mst1.vendor       -- 仕入先コード
       , mst1.ven_loc      -- 仕入先LOC
       , mst1.factory_div  -- 仕入先工区
       , mst1.recv         -- 受入
       , mst1.ship_loc     -- 出荷場
       , mst1.item         -- 品目
       , mst1.revision     -- 版数
       , mst1.effbeg_date  -- 適用開始日
     ) 
     IN
     ( SELECT
           mst2.ccn           -- 会社コード
         , mst2.vendor        -- 仕入先コード
         , mst2.ven_loc       -- 仕入先LOC
         , mst2.factory_div   -- 仕入先工区
         , mst2.recv          -- 受入
         , mst2.ship_loc      -- 出荷場
         , mst2.item          -- 品目
         , mst2.revision      -- 版数
         , mst2.effbeg_date   -- 適用開始日
       FROM
         c_s101d  mst2
       WHERE
             mst2.ment_div IN (   c_mente_kbn_add     -- メンテナンス区分が
                                , c_mente_kbn_del     -- 追加、削除、修正のいずれか
                                , c_mente_kbn_upd
                              )
         AND mst2.order_type = c_topics_order         -- 手配区分がTOPICS発注のみ
         AND EXISTS( SELECT 1
                      FROM c_s103d  s103d
                     WHERE s103d.ccn         = mst2.ccn         -- 会社コード
                       AND s103d.vendor      = mst2.vendor      -- 仕入先コード
                       AND s103d.ven_loc     = mst2.ven_loc     -- 仕入先LOC
                       AND s103d.factory_div = mst2.factory_div -- 仕入先工区
                       AND s103d.recv        = mst2.recv        -- 受入
                       AND s103d.ship_loc    = mst2.ship_loc    -- 出荷場
                       AND mst2.effbeg_date BETWEEN s103d.effbeg_date
                                                AND s103d.effend_date
                   )
          /* ① システム日付以前の適用開始日でTOPICS連携対象となるデータ(連携忘れのデータ) */
          /*    【条件】システム日付以前の適用開始日(直近) と一致                          */
         AND (
                (   mst2.ccn          -- 会社コード
                  , mst2.vendor       -- 仕入先コード
                  , mst2.ven_loc      -- 仕入先LOC
                  , mst2.factory_div  -- 仕入先工区
                  , mst2.recv         -- 受入
                  , mst2.ship_loc     -- 出荷場
                  , mst2.item         -- 品番
                  , mst2.revision     -- 版数
                  , mst2.effbeg_date  -- 適用開始日
                ) 
                IN 
                ( SELECT
                      sub_mst1.ccn
                    , sub_mst1.vendor
                    , sub_mst1.ven_loc 
                    , sub_mst1.factory_div
                    , sub_mst1.recv
                    , sub_mst1.ship_loc
                    , sub_mst1.item
                    , sub_mst1.revision
                    , MAX( sub_mst1.effbeg_date)  -- 直近の適用開始日
                  FROM
                    c_s101d  sub_mst1
                  WHERE
                        sub_mst1.effbeg_date <= g_peve_date  -- 適用開始日
                    AND sub_mst1.ment_div IN ( c_mente_kbn_add, c_mente_kbn_upd, c_mente_kbn_del )     -- メンテナンス区分が追加、削除、修正のいずれか
                  GROUP BY
                       sub_mst1.ccn
                     , sub_mst1.vendor
                     , sub_mst1.ven_loc
                     , sub_mst1.factory_div
                     , sub_mst1.recv
                     , sub_mst1.ship_loc
                     , sub_mst1.item
                     , sub_mst1.revision
                 )
                 /* または */
                 /* ② システム日付以降の適用開始日でTOPICS連携対象となるデータ(当日を含む予約データ)                     */
                 /*    【条件】A:システム日付以降の適用開始日(直近) と一致                                                */
                 /*            B: ※但し、TOPICS連携前のデータがシステム日付より前の適用開始日で 存在する場合は「対象外」 */
                 /*            C:         システム日付以降の適用開始日でTOPICS連携済が存在する場合は「対象外」            */
                 OR
                 (   mst2.ccn         -- 会社コード
                   , mst2.vendor      -- 仕入先コード
                   , mst2.ven_loc     -- 仕入先LOC
                   , mst2.factory_div -- 仕入先工区
                   , mst2.recv        -- 受入
                   , mst2.ship_loc    -- 出荷場
                   , mst2.item        -- 品番
                   , mst2.revision    -- 版数
                   , mst2.effbeg_date -- 適用開始日
                 ) 
                 IN 
                 ( SELECT sub_mst2.ccn
                        , sub_mst2.vendor
                        , sub_mst2.ven_loc 
                        , sub_mst2.factory_div
                        , sub_mst2.recv
                        , sub_mst2.ship_loc
                        , sub_mst2.item
                        , sub_mst2.revision
                        , MIN( sub_mst2.effbeg_date)  -- 当日以降で直近の適用開始日
                    FROM c_s101d  sub_mst2
                   WHERE 
                     -- ②条件A
                         sub_mst2.effbeg_date >= g_peve_date  -- 適用開始日
                     AND sub_mst2.ment_div IN ( c_mente_kbn_add, c_mente_kbn_upd, c_mente_kbn_del )     -- メンテナンス区分が追加、削除、修正のいずれか
                     -- ②条件B 対象外データ
                     AND NOT EXISTS ( SELECT 1
                                        FROM c_s101d  sub_mst3
                                       WHERE sub_mst3.ccn         = sub_mst2.ccn          -- 会社コード
                                         AND sub_mst3.vendor      = sub_mst2.vendor       -- 仕入先コード
                                         AND sub_mst3.ven_loc     = sub_mst2.ven_loc      -- 仕入先LOC
                                         AND sub_mst3.factory_div = sub_mst2.factory_div  -- 仕入先工区
                                         AND sub_mst3.recv        = sub_mst2.recv         -- 受入
                                         AND sub_mst3.ship_loc    = sub_mst2.ship_loc     -- 出荷場
                                         AND sub_mst3.item        = sub_mst2.item         -- 品目
                                         AND sub_mst3.revision    = sub_mst2.revision     -- 版数
                                         AND sub_mst3.effbeg_date < g_peve_date           -- 適用開始日
                                         AND sub_mst3.ment_div IN ( c_mente_kbn_add, c_mente_kbn_del, c_mente_kbn_upd )     -- メンテナンス区分が
                                                                                                                            -- 追加、削除、修正のどれか
                                      GROUP BY
                                          sub_mst3.ccn         -- 会社コード
                                        , sub_mst3.vendor      -- 仕入先コード
                                        , sub_mst3.ven_loc     -- 仕入先LOC
                                        , sub_mst3.factory_div -- 仕入先工区
                                        , sub_mst3.recv        -- 受入
                                        , sub_mst3.ship_loc    -- 出荷場
                                        , sub_mst3.item        -- 品目
                                        , sub_mst3.revision    -- 版数
                                    )
                     -- ②条件C 対象外データ
                     AND NOT EXISTS ( SELECT 1
                                        FROM c_s101d  sub_mst4
                                       WHERE sub_mst4.ccn         = sub_mst2.ccn            -- 会社コード
                                         AND sub_mst4.vendor      = sub_mst2.vendor         -- 仕入先コード
                                         AND sub_mst4.ven_loc     = sub_mst2.ven_loc        -- 仕入先LOC
                                         AND sub_mst4.factory_div = sub_mst2.factory_div    -- 仕入先工区
                                         AND sub_mst4.recv        = sub_mst2.recv           -- 受入
                                         AND sub_mst4.ship_loc    = sub_mst2.ship_loc       -- 出荷場
                                         AND sub_mst4.item        = sub_mst2.item           -- 品目
                                         AND sub_mst4.revision    = sub_mst2.revision       -- 版数
                                         AND sub_mst4.effbeg_date > g_peve_date             -- 適用開始日
                                         AND sub_mst4.link_date  IS NOT NULL                -- TOPICS連携開始日
                                      GROUP BY
                                          sub_mst4.ccn         -- 会社コード
                                        , sub_mst4.vendor      -- 仕入先コード
                                        , sub_mst4.ven_loc     -- 仕入先LOC
                                        , sub_mst4.factory_div -- 仕入先工区
                                        , sub_mst4.recv        -- 受入
                                        , sub_mst4.ship_loc    -- 出荷場
                                        , sub_mst4.item        -- 品目
                                        , sub_mst4.revision    -- 版数
                                    )
                   GROUP BY
                      sub_mst2.ccn
                    , sub_mst2.vendor
                    , sub_mst2.ven_loc
                    , sub_mst2.factory_div
                    , sub_mst2.recv
                    , sub_mst2.ship_loc
                    , sub_mst2.item
                    , sub_mst2.revision
                 )
             )
    );
  v_update_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■手配マスタ[C_S101D]  更新件数：' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了
    p_out_message_cd := g_msg_id('c_msg_id_E0307').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_topics_link_start;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイル作成処理
  概要   : 手配マスタから、TOPICS連携ファイルを作成する。
  名前   : pr_create_topics_link_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_create_topics_link_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  -- 変数
  v_is_true              BOOLEAN := NULL;
  v_mas_loc              c_s103d.mas_loc%TYPE;
  v_lt_text              C_S9910Q.array_bufer_type := C_S9910Q.array_bufer_type();
  v_rec                  cur_output_data%ROWTYPE;
  v_old_data             c_s101d%ROWTYPE;
  -- ファイル出力フラグ
  v_kanban_add_flg       BOOLEAN := FALSE;
  v_kanban_upd_flg       BOOLEAN := FALSE;
  v_syuyosu_flg          BOOLEAN := FALSE;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_create_topics_link_file', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- コレクションの初期化(かんばん登録分・かんばん登録変更分・収容数変更分)
  g_format_tbl1.DELETE;
  g_format_tbl2.DELETE;
  g_format_tbl3.DELETE;
  
  -- テキストファイルのフォーマット取得(かんばん登録分・かんばん登録変更分・収容数変更分)
  g_format_tbl1 := C_S9911Q.fn_get_txtfile_format(g_const_char('c_topics_file_kanban_add').val);
  g_format_tbl2 := C_S9911Q.fn_get_txtfile_format(g_const_char('c_topics_file_kanban_upd').val);
  g_format_tbl3 := C_S9911Q.fn_get_txtfile_format(g_const_char('c_topics_file_syuyosu').val);
  
  -- ①ファイル存在チェック時に取得した「cur_topics_link」(TOPICS連携対象の送信ファイルフォルダ一覧)を使用
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    
    -- ②TOPICS連携対象データを行単位で取得
    OPEN cur_output_data( g_tbl_topics_link_result(i).topics_mas_loc); 
    LOOP
      FETCH  cur_output_data INTO v_rec;
      EXIT WHEN  cur_output_data%NOTFOUND;
      
      /** 【出力対象ファイルの判定】 **/
      IF     v_rec.ment_div = c_mente_kbn_bat_add
         OR  v_rec.ment_div = c_mente_kbn_bat_del  THEN
           -- 新規追加 / 削除時はかんばん登録情報のみ
           v_kanban_add_flg := TRUE;
           v_kanban_upd_flg := FALSE;
           v_syuyosu_flg := FALSE;
      ELSE
        -- 修正時は、前回連携データを取得して変更点を確認する
        v_old_data := fn_get_old_data(   p_ccn                 --  会社コード
                                       , v_rec.vendor          --  仕入先コード
                                       , v_rec.ven_loc         --  仕入先LOC
                                       , v_rec.factory_div     --  仕入先工区
                                       , v_rec.recv            --  受入
                                       , v_rec.ship_loc        --  出荷場
                                       , v_rec.item            --  品番
                                       , v_rec.revision        --  版数
                                       , v_rec.effbeg_date     --  適用開始日
                                     );
        
        -- 【a】かんばん登録の出力判定
        --      ※即時反映項目が前回の連携結果と同じ場合は出力しない
        IF (     v_rec.tmc_unif_num      = v_old_data.tmc_unif_num       -- TMC背番号
             AND v_rec.payee             = v_old_data.payee              -- 支払先
             AND v_rec.payee_factory_div = v_old_data.payee_factory_div  -- 支払先工区
             AND TO_CHAR( NVL( v_rec.kan_adj_div, 0)) = TO_CHAR( NVL( v_old_data.kan_adj_div, 0)) -- かん調整区分
             AND v_rec.kan_adj_div       = v_old_data.kan_adj_div        -- TOPICS自支給区分
             AND v_rec.delv              = v_old_data.delv               -- 納入先
             AND v_rec.delv_factory_div  = v_old_data.delv_factory_div   -- 納入先工区
           ) THEN
          
          v_kanban_add_flg := FALSE;
        ELSE
          v_kanban_add_flg := TRUE;
        END IF;
                               
        -- 【b】かんばん変更の出力判定
        --      ※かんばん変更の予約項目が前回の連携結果と同じ場合は出力しない
        IF (     v_rec.unif_num     = v_old_data.unif_num      -- 背番号
             AND v_rec.address      = v_old_data.address       -- 所番地
             AND v_rec.item_name    = v_old_data.item_name     -- 品名
             AND v_rec.budget_group = v_old_data.budget_group  -- 新予算単位コード
           )  THEN
          v_kanban_upd_flg := FALSE;
        ELSE
          v_kanban_upd_flg := TRUE;
        END IF;
        
        -- 【c】収容数変更の出力判定
        --      ※収容数変更の予約項目が前回の連携結果と同じ場合は出力しない
        IF (     v_rec.acm_qty      = v_old_data.acm_qty          -- 収容数
             AND v_rec.box_type     = v_old_data.box_type         -- 箱種
             AND v_rec.box_capacity = v_old_data.box_capacity     -- 箱容積
           )  THEN
          v_syuyosu_flg := FALSE;
        ELSE
          v_syuyosu_flg := TRUE;
        END IF;
      END IF;
      
      IF v_kanban_add_flg THEN
        /**【③かんばん登録のテキストファイル出力】**/
        
        -- テキストファイル初期化
        v_lt_text.DELETE;
        v_lt_text.extend(g_format_tbl1.COUNT);
        
        -- A：かんばん登録のテキストデータ作成
        pr_kbn_add_output( v_rec, v_lt_text);
        
        -- B:固定長変換処理
        FOR j IN 1 .. v_lt_text.COUNT
        LOOP
          -- 雛形の桁数に揃える(空白は雛形に設定した文字で埋める）
          v_lt_text(j) := C_S9910Q.fn_text_to_format(   v_lt_text(j)                   -- 対象文字列
                                                      , g_format_tbl1(j).len           -- 桁数
                                                      , g_format_tbl1(j).dummy         -- 桁数が足りない場合は、指定した文字を挿入
                                                    );
        END LOOP;
        
        -- C:テキストファイル出力
        C_S9910Q.pr_output_text_file(   g_tbl_topics_link_result(i).send_dir          -- ディレクトリ
                                      , g_tbl_topics_link_result(i).file_name1        -- ファイル名
                                      , v_lt_text                                     -- ファイル出力する1レコード分のテキストデータ
                                      , g_const_char('c_separator_char').val          -- 囲い文字
                                      , g_const_char('c_break_char').val              -- 区切り文字
                                      , p_out_message_cd                              -- メッセージコード
                                      , p_out_result                                  -- 処理結果コード
                                    );
        
        v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
        IF NOT v_is_true THEN
           pr_del_topics_file(g_const_char('c_topics_file_kanban_add').val);
           p_out_message_cd := g_msg_id('c_msg_id_E0308').val;
           p_out_result     := g_const_char('c_result_error').val;
           RETURN;
        END IF;
      END IF;
      
      IF v_kanban_upd_flg THEN
        /** ④【かんばん変更のテキストファイル出力】 **/
        
        -- テキストファイル初期化
        v_lt_text.DELETE;
        v_lt_text.extend(g_format_tbl2.COUNT);
        
        -- A：かんばん変更のテキストデータ作成
        pr_kbn_upd_output( v_rec, v_lt_text);
        
        -- B:固定長変換処理
        FOR j IN 1 .. v_lt_text.COUNT
        LOOP
          -- 雛形の桁数に揃える(空白は雛形に設定した文字で埋める）
          v_lt_text(j) := C_S9910Q.fn_text_to_format(   v_lt_text(j)                  -- 対象文字列
                                                      , g_format_tbl2(j).len           -- 桁数
                                                      , g_format_tbl2(j).dummy         -- 桁数が足りない場合は、指定した文字を挿入
                                                    );
        END LOOP;
        
        -- C:テキストファイル出力
        C_S9910Q.pr_output_text_file(   g_tbl_topics_link_result(i).send_dir          -- ディレクトリ
                                      , g_tbl_topics_link_result(i).file_name2        -- ファイル名
                                      , v_lt_text                                     -- ファイル出力する1レコード分のテキストデータ
                                      , g_const_char('c_separator_char').val          -- 囲い文字
                                      , g_const_char('c_break_char').val              -- 区切り文字
                                      , p_out_message_cd                              -- メッセージコード
                                      , p_out_result                                  -- 処理結果コード
                                    );
        
        v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
        IF NOT v_is_true THEN
           -- ファイル削除処理
           pr_del_topics_file(g_const_char('c_topics_file_kanban_add').val);
           pr_del_topics_file(g_const_char('c_topics_file_kanban_upd').val);
           -- 戻り値
           p_out_message_cd := g_msg_id('c_msg_id_E0309').val;
           p_out_result     := g_const_char('c_result_error').val;
           RETURN;
        END IF;
      END IF;
      
      IF v_syuyosu_flg THEN
        /** ⑤【収容数変更のテキストファイル出力】 **/
        
        -- テキストファイル初期化
        v_lt_text.DELETE;
        v_lt_text.extend(g_format_tbl3.COUNT);
        
        -- A：収容数変更のテキストデータ作成
        pr_kbn_syuyosu_output( v_rec, v_lt_text);
        
        -- B:固定長変換処理
        FOR j IN 1 .. v_lt_text.COUNT
        LOOP
          -- 雛形の桁数に揃える(空白は雛形に設定した文字で埋める）
          v_lt_text(j) := C_S9910Q.fn_text_to_format(   v_lt_text(j)                   -- 対象文字列
                                                      , g_format_tbl3(j).len           -- 桁数
                                                      , g_format_tbl3(j).dummy         -- 桁数が足りない場合は、指定した文字を挿入
                                                    );
        END LOOP;
        
        -- C:テキストファイル出力
        C_S9910Q.pr_output_text_file(   g_tbl_topics_link_result(i).send_dir          -- ディレクトリ
                                      , g_tbl_topics_link_result(i).file_name3        -- ファイル名
                                      , v_lt_text                                     -- ファイル出力する1レコード分のテキストデータ
                                      , g_const_char('c_separator_char').val          -- 囲い文字
                                      , g_const_char('c_break_char').val              -- 区切り文字
                                      , p_out_message_cd                              -- メッセージコード
                                      , p_out_result                                  -- 処理結果コード
                                    );
        
        v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
        
        IF NOT v_is_true THEN
           -- ファイル削除処理
           pr_del_topics_file(g_const_char('c_topics_file_kanban_add').val);
           pr_del_topics_file(g_const_char('c_topics_file_kanban_upd').val);
           pr_del_topics_file(g_const_char('c_topics_file_syuyosu').val);
           -- 戻り値
           p_out_message_cd := g_msg_id('c_msg_id_E0310').val;
           p_out_result     := g_const_char('c_result_error').val;
           RETURN;
        END IF;
      END IF;
    END LOOP;
    CLOSE cur_output_data;
  END LOOP;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF (cur_output_data%ISOPEN) THEN  -- カーソルが開いていたら
       CLOSE cur_output_data;         -- カーソルを閉じる
    END IF;
    RAISE;
END pr_create_topics_link_file;


/*******************************************************************************
  タイプ : ファンクション
  機能   : 前回登録データの取得
  概要   : 手配マスタから、指定した手配マスタの主キーをもとに
           前回登録したレコードを取得する
  名前   : fn_get_old_data
--------------------------------------------------------------------------------
  パラメタ一覧
      p_ccn            : IN 会社コード
    , p_vendor         : IN 仕入先コード
    , p_ven_loc        : IN 仕入先LOC
    , p_factory_div    : IN 仕入先工区
    , p_recv           : IN 受入
    , p_ship_loc       : IN 出荷場
    , p_item           : IN 品番
    , p_revision       : IN 版数
    , p_effbeg_date    : IN 適用開始日
  ) RETURN c_s101d%ROWTYPE
--------------------------------------------------------------------------------
  戻り値
    前回登録した手配マスタ(取得できない場合は空値)
*******************************************************************************/
FUNCTION fn_get_old_data(
    p_ccn               IN c_s101d.ccn%TYPE
  , p_vendor            IN c_s101d.vendor%TYPE
  , p_ven_loc           IN c_s101d.ven_loc%TYPE
  , p_factory_div       IN c_s101d.factory_div%TYPE
  , p_recv              IN c_s101d.recv%TYPE
  , p_ship_loc          IN c_s101d.ship_loc%TYPE
  , p_item              IN c_s101d.item%TYPE
  , p_revision          IN c_s101d.revision%TYPE
  , p_effbeg_date       IN c_s101d.effbeg_date%TYPE
) RETURN c_s101d%ROWTYPE
IS
  v_rec  c_s101d%ROWTYPE;
BEGIN
  
  SELECT * INTO v_rec
   FROM c_s101d  mst
  WHERE
    (   mst.ccn           -- 会社コード
      , mst.vendor        -- 仕入先コード
      , mst.ven_loc       -- 仕入先LOC
      , mst.factory_div   -- 仕入先工区
      , mst.recv          -- 受入
      , mst.ship_loc      -- 出荷場
      , mst.item          -- 品目
      , mst.revision      -- 版数
      , mst.effbeg_date   -- 適用開始日
    ) =
    ( SELECT
        sub.ccn
      , sub.vendor
      , sub.ven_loc
      , sub.factory_div
      , sub.recv
      , sub.ship_loc
      , sub.item
      , sub.revision
      , MAX(sub.effbeg_date) AS effbeg_date
      FROM
        c_s101d  sub
      WHERE
             sub.ccn         = p_ccn           -- 会社コード
        AND  sub.vendor      = p_vendor        -- 仕入先コード
        AND  sub.ven_loc     = p_ven_loc       -- 仕入先LOC
        AND  sub.factory_div = p_factory_div   -- 仕入先工区
        AND  sub.recv        = p_recv          -- 受入
        AND  sub.ship_loc    = p_ship_loc      -- 出荷場
        AND  sub.item        = p_item          -- 品目
        AND  sub.revision    = p_revision      -- 版数
        AND  sub.link_date   IS NOT NULL       -- TOPICS連携済
        AND  sub.effbeg_date < p_effbeg_date   -- 適用開始日
      GROUP BY
        sub.ccn
      , sub.vendor
      , sub.ven_loc
      , sub.factory_div
      , sub.recv
      , sub.ship_loc
      , sub.item
      , sub.revision
     )
  ;
  
  RETURN v_rec;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- 前回登録されていないこともある(取得０件はOK）
    RETURN NULL;
  WHEN OTHERS THEN
    RAISE;
END fn_get_old_data;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん登録のテキストデータ作成
  概要   : 手配マスタの情報からかんばん登録のテキストデータを作成する
           ※フォーマットテーブル：g_format_tbl1
  名前   : pr_kbn_add_output
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec         : IN     カーソル「cur_output_data」のレコード
    p_lt_text     : IN OUT テキストファイルド
*******************************************************************************/
PROCEDURE pr_kbn_add_output(
    p_rec           IN     cur_output_data%ROWTYPE
  , p_lt_text       IN OUT C_S9910Q.array_bufer_type
)
IS
BEGIN
  
  /** 呼出し回数が多いのでPG開始のログは出力していない **/
  -- 取得した項目を設定(数値、日付型は文字列に変換する）
  p_lt_text(1)  := CASE p_rec.ment_div                                              -- メンテナンス区分
                      WHEN c_mente_kbn_bat_add THEN
                        c_mente_kbn_add
                      WHEN c_mente_kbn_bat_del THEN
                        c_mente_kbn_del
                      WHEN c_mente_kbn_bat_upd THEN
                        c_mente_kbn_upd
                   END;
  p_lt_text(2)  := NULL;
  p_lt_text(3)  := NULL;
  p_lt_text(4)  := NULL;
  p_lt_text(5)  := NULL;
  p_lt_text(6)  := p_rec.vendor;                                                   -- 仕入先
  p_lt_text(7)  := p_rec.factory_div;                                              -- 仕入先工区
  p_lt_text(8)  := p_rec.recv;                                                     -- 受入
  p_lt_text(9)  := p_rec.ship_loc;                                                 -- 出荷場
  p_lt_text(10) := CASE p_rec.ment_div                                             -- 背番号
                     WHEN c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(10).len , c_update_txt)
                     ELSE
                       LPAD(p_rec.unif_num ,g_format_tbl1(10).len , c_suppress_blank)
                   END;
  p_lt_text(11) := CASE WHEN p_rec.itc_cust_supplied = c_yes_flg THEN              -- 品番
                     -- 支給品
                     CASE WHEN NVL(p_rec.ruibetsu,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item || c_item_rev_connect || p_rec.ruibetsu
                     END
                   ELSE
                     -- 支給品以外(自給品)
                     CASE WHEN NVL(p_rec.revision,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item  || p_rec.revision
                     END
                   END;
  p_lt_text(12) := LPAD(p_rec.tmc_unif_num,g_format_tbl1(12).len , c_suppress_blank);   -- TMC背番号
  p_lt_text(13) := CASE WHEN p_rec.itc_cust_supplied = c_yes_flg THEN                   -- TMC品番(支給品のみ設定）
                     -- 支給品
                     REPLACE(p_lt_text(11) , c_item_rev_connect, '')
                   ELSE
                     -- 支給品以外(自給品)
                     NULL
                   END;
  p_lt_text(14) := CASE p_rec.ment_div                                                  -- 収容数
                     WHEN  c_mente_kbn_bat_upd THEN
                        LPAD(c_update_txt,g_format_tbl1(14).len , c_update_txt)
                     ELSE
                        TO_CHAR( NVL( p_rec.acm_qty, 0) )
                   END;
  p_lt_text(15) := p_rec.payee;                                                    -- 支払先
  p_lt_text(16) := p_rec.payee_factory_div;                                        -- 支払先工区
  p_lt_text(17) := CASE p_rec.ment_div                                             -- 納入区分
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(17).len , c_update_txt)
                     ELSE
                       p_rec.delv_type
                   END;
  p_lt_text(18) := TO_CHAR( NVL( p_rec.kan_adj_div, 0) );                          -- かん調整区分
  p_lt_text(19) := CASE p_rec.ment_div                                             -- 所番地
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(19).len , c_update_txt)
                     ELSE
                       p_rec.address
                   END;
  p_lt_text(20) := CASE p_rec.ment_div                                             -- 搬入コース
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(20).len , c_update_txt)
                     ELSE
                       p_rec.deliv_course
                   END;
  p_lt_text(21) := CASE p_rec.ment_div                                             -- 品名
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(21).len , c_update_txt)
                     ELSE
                       p_rec.item_name
                   END;
  p_lt_text(22) := CASE p_rec.ment_div                                             -- 箱種
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(22).len , c_update_txt)
                     ELSE
                       p_rec.box_type
                   END;
  p_lt_text(23) := CASE p_rec.ment_div                                             -- 箱容積
                     WHEN  c_mente_kbn_bat_upd THEN
                       LPAD(c_update_txt,g_format_tbl1(23).len , c_update_txt)
                     ELSE
                       TO_CHAR( NVL( p_rec.box_capacity, 0) )
                   END;
  p_lt_text(24) := NULL;                                                           -- 支給区分
  p_lt_text(25) := NULL;                                                           -- 支給先
  p_lt_text(26) := NULL;                                                           -- 支給先工区
  p_lt_text(27) := p_rec.topics_cust_supplied;                                     -- TOPICS自支給区分
  p_lt_text(28) := p_rec.delv;                                                     -- 納入先
  p_lt_text(29) := p_rec.delv_factory_div;                                         -- 納入先工区
  p_lt_text(30) := NULL;
  p_lt_text(31) := NULL;
  p_lt_text(32) := NULL;
  p_lt_text(33) := NULL;
  p_lt_text(34) := NULL;
  p_lt_text(35) := NULL;
  p_lt_text(36) := NULL;
  p_lt_text(37) := NULL;
  p_lt_text(38) := NULL;
  p_lt_text(39) := NULL;
  p_lt_text(40) := NULL;
  p_lt_text(41) := NULL;
  p_lt_text(42) := NULL;
  p_lt_text(43) := NULL;
  p_lt_text(44) := NULL;
  p_lt_text(45) := NULL;
  p_lt_text(46) := NULL;
  p_lt_text(47) := NULL;
  p_lt_text(48) := NULL;
  p_lt_text(49) := NULL;
  p_lt_text(50) := NULL;
  p_lt_text(51) := NULL;
  p_lt_text(52) := NULL;                                                       -- 支給元品番
  p_lt_text(53) := NULL;                                                       -- 支給元識別
  p_lt_text(54) := CASE p_rec.ment_div                                         -- 予算単位コード
                      WHEN c_mente_kbn_bat_upd THEN
                        LPAD(c_update_txt,g_format_tbl1(54).len , c_update_txt)
                      ELSE
                        p_rec.budget_group
                   END;
  p_lt_text(55) := CASE p_rec.ment_div                                         -- ライン名
                      WHEN c_mente_kbn_bat_upd THEN
                        LPAD(c_update_txt,g_format_tbl1(54).len , c_update_txt)
                      ELSE
                        p_rec.line_name
                   END;
  p_lt_text(56) := NULL;
  
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_kbn_add_output;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん変更のテキストデータ作成
  概要   : 手配マスタの情報からかんばん変更のテキストデータを作成する
           ※フォーマットテーブル：g_format_tbl2
  名前   : pr_kbn_upd_output
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec         : IN     カーソル「cur_output_data」のレコード
    p_lt_text     : IN OUT テキストファイルド
*******************************************************************************/
PROCEDURE pr_kbn_upd_output(
    p_rec           IN     cur_output_data%ROWTYPE
  , p_lt_text       IN OUT C_S9910Q.array_bufer_type
)
IS
BEGIN
  
  /** 呼出し回数が多いのでPG開始のログは出力していない **/
  -- 取得した項目を設定(数値、日付型は文字列に変換する）
  p_lt_text(1)  := NULL;
  p_lt_text(2)  := p_rec.vendor;                                        -- 仕入先
  p_lt_text(3)  := p_rec.factory_div;                                   -- 仕入先工区
  p_lt_text(4)  := p_rec.recv;                                          -- 受入
  p_lt_text(5)  := p_rec.ship_loc;                                      -- 出荷場
  p_lt_text(6)  := p_rec.delv;                                          -- 納入先
  p_lt_text(7)  := p_rec.delv_factory_div;                              -- 納入先工区
  p_lt_text(8)  := NULL;                                                -- 背番号
  p_lt_text(9)  := CASE WHEN p_rec.itc_cust_supplied = c_yes_flg THEN   -- 品番
                     -- 支給品
                     CASE WHEN NVL(p_rec.ruibetsu,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item || c_item_rev_connect || p_rec.ruibetsu
                     END
                   ELSE
                     -- 支給品以外（自給品）
                     CASE WHEN NVL(p_rec.revision,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item  || p_rec.revision
                     END
                   END;
  p_lt_text(10) := g_const_char('c_on_flg').val;                        -- 変更フラグ
  p_lt_text(11) := CASE WHEN p_rec.effbeg_date <= g_peve_date -1 THEN 
                        TO_CHAR(g_peve_date, g_const_char('c_topics_date_shortformat').val)
                      ELSE
                        TO_CHAR(p_rec.effbeg_date, g_const_char('c_topics_date_shortformat').val)
                   END;                                                 -- 変更開始日
  p_lt_text(12) := LPAD('1', g_format_tbl2(12).len,c_suppress_num);     -- 変更開始便
  p_lt_text(13) := p_rec.unif_num;                                      -- 新背番号
  p_lt_text(14) := p_rec.address;                                       -- 新所番地
  p_lt_text(15) := p_rec.deliv_course;                                  -- 新搬入コース
  p_lt_text(16) := p_rec.item_name;                                     -- 新品名
  p_lt_text(17) := p_rec.budget_group;                                  -- 新予算単位コード
  p_lt_text(18) := p_rec.line_name;                                     -- 新ライン名
  p_lt_text(19) := NULL;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_kbn_upd_output;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 収容数変更のテキストデータ作成
  概要   : 手配マスタの情報から収容数のテキストデータを作成する
           ※フォーマットテーブル：g_format_tbl3
  名前   : pr_kbn_syuyosu_output
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec         : IN     カーソル「cur_output_data」のレコード
    p_lt_text     : IN OUT テキストファイルド
*******************************************************************************/
PROCEDURE pr_kbn_syuyosu_output(
    p_rec           IN     cur_output_data%ROWTYPE
  , p_lt_text       IN OUT C_S9910Q.array_bufer_type
)
IS
BEGIN
  
  /** 呼出し回数が多いのでPG開始のログは出力していない **/
  -- 取得した項目を設定(数値、日付型は文字列に変換する）
  p_lt_text(1)  := NULL;
  p_lt_text(2)  := p_rec.vendor;                                        -- 仕入先
  p_lt_text(3)  := p_rec.factory_div;                                   -- 仕入先工区
  p_lt_text(4)  := p_rec.recv;                                          -- 受入
  p_lt_text(5)  := p_rec.ship_loc;                                      -- 出荷場
  p_lt_text(6)  := p_rec.delv;                                          -- 納入先
  p_lt_text(7)  := p_rec.delv_factory_div;                              -- 納入先工区
  p_lt_text(8)  := p_rec.ment_div;                                      -- 背番号
  p_lt_text(9)  := CASE WHEN p_rec.itc_cust_supplied = c_yes_flg THEN   -- 品番
                     -- 支給品
                     CASE WHEN NVL(p_rec.ruibetsu,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item || c_item_rev_connect || p_rec.ruibetsu
                     END
                   ELSE
                     -- 支給品以外(自給品)
                     CASE WHEN NVL(p_rec.revision,c_null_string) = c_null_string
                       THEN   p_rec.item
                       ELSE   p_rec.item  || p_rec.revision
                     END
                   END;
  p_lt_text(10) := NULL;
  p_lt_text(11) := NULL;
  p_lt_text(12) := NULL;
  p_lt_text(13) := g_const_char('c_on_flg').val;                        -- 新収容数変更フラグ
  p_lt_text(14) := CASE WHEN p_rec.effbeg_date <= g_peve_date -1 THEN 
                       TO_CHAR(g_peve_date, g_const_char('c_topics_date_shortformat').val)
                     ELSE
                       TO_CHAR(p_rec.effbeg_date, g_const_char('c_topics_date_shortformat').val)
                   END;                                                 -- 新収容数変更日
  p_lt_text(15) := LPAD('1' ,g_format_tbl3(15).len,c_suppress_num);     -- 新収容数変更便
  p_lt_text(16) := TO_CHAR( p_rec.acm_qty);                             -- 新収容数
  p_lt_text(17) := p_rec.box_type;                                      -- 新箱種
  p_lt_text(18) := TO_CHAR( p_rec.box_capacity);                        -- 新箱容積
  p_lt_text(19) := NULL;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_kbn_syuyosu_output;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携終了処理
  概要   : TOPICS連携終了処理をする。
  名前   : pr_topics_link_end
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_topics_link_end(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_update_count NUMBER(5) := 0;     -- 更新件数
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_topics_link_end', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  
  -- 手配マスタの更新
     UPDATE  c_s101d  mst1
     SET  mst1.ment_div       = g_const_num('c_mente_kbn_none').val            -- メンテナンス区分
        , mst1.link_date      = g_peve_date                                    -- TOPICS連携日
        , mst1.lock_date      = TRUNC(SYSDATE)                                 -- タイムスタンプ日付
        , mst1.lock_time      = TO_CHAR(SYSDATE , 'HH24MISS')                  -- タイムスタンプ時刻
        , mst1.update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')     -- データ更新日時
        , mst1.update_program = c_program_name                                 -- データ更新元プログラム
        , mst1.update_id      = g_exe_user_id                                  -- データ更新元リソース
   WHERE
     (   mst1.ccn          -- 会社コード
       , mst1.vendor       -- 仕入先コード
       , mst1.ven_loc      -- 仕入先LOC
       , mst1.factory_div  -- 仕入先工区
       , mst1.recv         -- 受入
       , mst1.ship_loc     -- 出荷場
       , mst1.item         -- 品目
       , mst1.revision     -- 版数
       , mst1.effbeg_date  -- 適用開始日
     ) IN
     ( SELECT 
           mst2.ccn           -- 会社コード
         , mst2.vendor        -- 仕入先コード
         , mst2.ven_loc       -- 仕入先LOC
         , mst2.factory_div   -- 仕入先工区
         , mst2.recv          -- 受入
         , mst2.ship_loc      -- 出荷場
         , mst2.item          -- 品目
         , mst2.revision      -- 版数
         , mst2.effbeg_date   -- 適用開始日
       FROM
         c_s101d  mst2
         INNER JOIN  -- < ①品目・版数毎に適用開始日を取得 >
           ( SELECT
               mst3.ccn                                 -- 会社コード
             , mst3.vendor                              -- 仕入先コード
             , mst3.ven_loc                             -- 仕入先LOC
             , mst3.factory_div                         -- 仕入先工区
             , mst3.recv                                -- 受入
             , mst3.ship_loc                            -- 出荷場
             , mst3.item                                -- 品目
             , mst3.revision                            -- 版数
             , MAX( mst3.effbeg_date ) AS effbeg_date   -- 適用開始日
           FROM
             c_s101d  mst3
           WHERE
                  mst3.ment_div IN (   c_mente_kbn_bat_add     -- メンテナンス区分が
                                     , c_mente_kbn_bat_del     -- バッチ処理中の追加、削除、修正のいずれか
                                     , c_mente_kbn_bat_upd
                                    ) 
           GROUP BY
              mst3.ccn
            , mst3.vendor
            , mst3.ven_loc
            , mst3.factory_div
            , mst3.recv
            , mst3.ship_loc
            , mst3.item
            , mst3.revision
         ) wk
           ON mst2.ccn         = wk.ccn         -- 会社コード
          AND mst2.vendor      = wk.vendor      -- 仕入先コード
          AND mst2.ven_loc     = wk.ven_loc     -- 仕入先LOC
          AND mst2.factory_div = wk.factory_div -- 仕入先工区
          AND mst2.recv        = wk.recv        -- 受入
          AND mst2.ship_loc    = wk.ship_loc    -- 出荷場
          AND mst2.item        = wk.item        -- 品目
          AND mst2.revision    = wk.revision    -- 版数
       WHERE
              mst2.effbeg_date <= wk.effbeg_date         -- < ②「①」で取得し適用開始日より過去のデータに対して更新 >
          AND mst2.order_type   = c_topics_order         -- 手配区分がTOPICS発注のみ
     );
  v_update_count := SQL%ROWCOUNT;    -- 更新件数
  
  -- 処理件数を出力
  g_buffer := '  ■手配マスタ[C_S101D]  更新件数：' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    p_out_message_cd := g_msg_id('c_msg_id_E0307').val;
    p_out_result     := g_const_char('c_result_error').val;
    RETURN;
END pr_topics_link_end;


/*******************************************************************************
  タイプ : プロシージャ[
  機能   : TOPICS送信バッチ起動
  概要   : TOPICS送信バッチを起動する。
  名前   : pr_call_send_topics_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn              : IN  会社コード
    p_out_message_cd   : OUT メッセージコード
    p_out_result       : OUT 処理結果コード
    p_out_exe_flg      : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_call_send_topics_file(
    p_ccn                IN  VARCHAR2
  , p_out_message_cd     OUT VARCHAR2
  , p_out_result         OUT VARCHAR2
  , p_out_exe_flg        OUT BOOLEAN
)
IS
  v_is_true      BOOLEAN   := NULL;
BEGIN
  
  -- 処理開始
  C_S9910Q.pr_call_start( g_sys_info,'pr_call_send_topics_file' , g_exe_timestamp );
  p_out_exe_flg := FALSE;

  -- TOPICS送信共通処理(かんばん登録）
  C_S0303Q.pr_main(   p_ccn
                    , g_exe_user_id
                    , g_const_char('c_topics_file_kanban_add').val
                    , g_const_char('c_topics_blank_string').val
                    , p_out_message_cd
                    , p_out_result);
  v_is_true :=  C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN
    -- 連携ファイルを削除する
    pr_del_topics_file(g_const_char('c_topics_file_kanban_add').val);
    pr_del_topics_file(g_const_char('c_topics_file_kanban_upd').val);
    pr_del_topics_file(g_const_char('c_topics_file_syuyosu').val);
    RETURN;
  END IF;
  
  -- TOPICS送信共通処理(かんばん変更）
  C_S0303Q.pr_main(   p_ccn
                    , g_exe_user_id
                    , g_const_char('c_topics_file_kanban_upd').val
                    , g_const_char('c_topics_blank_string').val
                    , p_out_message_cd
                    , p_out_result);
  v_is_true :=  C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN
    -- 連携ファイルを削除する
    pr_del_topics_file(g_const_char('c_topics_file_kanban_upd').val);
    pr_del_topics_file(g_const_char('c_topics_file_syuyosu').val);
    RETURN;
  END IF;
  
  -- TOPICS送信共通処理(収容数変更）
  C_S0303Q.pr_main(  p_ccn
                   , g_exe_user_id
                   , g_const_char('c_topics_file_syuyosu').val
                   , g_const_char('c_topics_blank_string').val
                   , p_out_message_cd
                   , p_out_result);
  v_is_true :=  C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN
    -- 連携ファイルを削除する
    pr_del_topics_file(g_const_char('c_topics_file_syuyosu').val);
    RETURN;
  END IF;
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  
  -- 処理終了
  p_out_exe_flg := TRUE;
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_call_send_topics_file;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS連携ファイルを削除する
  概要   : 作成中のTOPICS連携ファイルを削除する
  名前   : pr_del_topics_file
--------------------------------------------------------------------------------
  パラメタ一覧
    p_mst_name   : IN マスタ登録名
*******************************************************************************/
PROCEDURE pr_del_topics_file(
    p_mst_name     IN  VARCHAR2
)
IS
BEGIN
  
  g_buffer := '◆連携ファイル削除処理◆';
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);

  -- 全工場のフォルダから連携ファイルを削除する
  FOR i IN 1 .. g_tbl_topics_link_result.COUNT
  LOOP
    CASE p_mst_name
      -- かんばん登録
      WHEN  g_const_char('c_topics_file_kanban_add').val THEN
         C_S9910Q.pr_del_text_file(g_tbl_topics_link_result(i).send_dir, g_tbl_topics_link_result(i).file_name1 );
      -- かんばん変更
      WHEN  g_const_char('c_topics_file_kanban_upd').val THEN
         C_S9910Q.pr_del_text_file(g_tbl_topics_link_result(i).send_dir, g_tbl_topics_link_result(i).file_name2 );
      -- 収容数変更
      WHEN  g_const_char('c_topics_file_syuyosu').val THEN
         C_S9910Q.pr_del_text_file(g_tbl_topics_link_result(i).send_dir, g_tbl_topics_link_result(i).file_name3 );
    END CASE;
  END LOOP;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_del_topics_file;


END C_S0302Q;
/

show error

