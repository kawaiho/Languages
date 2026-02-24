CREATE OR REPLACE PACKAGE C_S0601Q AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : TOPICS受入実績受信
    概要   : 受入実績ファイルを読み込み、受入実績IFに登録する。
    名前   : C_S0601Q
    履歴   :
      2017-10-17  FW)ITO            V1.000  新規作成
      2017-10-30  FW)TATAMI Keita   V1.001  変更      入力チェックでのログメッセージが正常パターンのみだったのを修正
      2017-11-30  FW)ITO            V1.002  変更      日付値が「000000」の場合、NULLに変換するように修正
                                                      品番がG品番の場合のチェックを修正
      2017-12-04  FW)TATAMI Keita   V1.003  変更      日付値が「000000」の場合のロジックを変更
      2018-01-23  FW)TATAMI Keita   V1.004  変更      TOPICS送受信JOB実行履歴の登録を追加
      2018-02-28  FW)TATAMI Keita   V2.000  変更      納入数が0の場合にスキップするようにロジックを追加
      2018-04-11  FW)Kawai          V3.000  変更      TOPICS受信ワーク(C_S302D)の削除タイミングを変更
                                                      送受信管理Noは本機能で採番するよう変更
  *******************************************************************************/

  /*******************************************************************************
    タイプ : ファンクション
    機能   : 受入実績受信処理
    概要   : バッチログの出力と主処理の呼出しを行う。
    名前   : pr_import_to_s501d_from_ukejis
    戻り値 : なし
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_job_code          : IN  ジョブコード
      p_batch_date        : IN  バッチ実行日時
      p_log_directory     : IN  ログディレクトリ
      p_user_id           : IN  ユーザID
      p_ccn               : IN  会社コード
      --p_job_no            : IN  送受信管理No
      p_import_directory  : IN  取込ディレクトリ
      p_import_file_name  : IN  取込ファイル名
      p_result            : OUT 処理結果コード
      p_message_cd        : OUT 処理結果詳細コード
      p_ok_row_count      : OUT 正常行数
      p_ng_row_count      : OUT 異常行数
      p_total_row_count   : OUT 合計行数
  *******************************************************************************/
  PROCEDURE pr_import_to_s501d_from_ukejis(
      p_job_code          IN  VARCHAR2
    , p_batch_date        IN  VARCHAR2
    , p_log_directory     IN  VARCHAR2
    , p_user_id           IN  VARCHAR2
    , p_ccn               IN  VARCHAR2
    --, p_job_no            IN  VARCHAR2
    , p_import_directory  IN  VARCHAR2
    , p_import_file_name  IN  VARCHAR2
    , p_message_cd        OUT VARCHAR2
    , p_result            OUT VARCHAR2
    , p_ok_row_count      OUT NUMBER
    , p_ng_row_count      OUT NUMBER
    , p_total_row_count   OUT NUMBER
  );

  /*******************************************************************************
    タイプ : ファンクション
    機能   : TOPICS送受信JOB実行履歴登録
    概要   : TOPICS送受信JOB実行履歴に登録します。
    名前   : pr_insert_job_history
    戻り値 : なし
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_job_no            : IN  送受信管理No
      p_file_name         : IN  ファイル名
      p_import_directory  : IN  取込ディレクトリ
      p_import_file_name  : IN  取込ファイル名
      p_result_code       : IN  処理結果コード
      p_message_cd        : IN  処理結果詳細コード
      p_total_count       : IN  合計行数
      p_success_count     : IN  正常行数
      p_error_count       : IN  異常行数
      p_user_id           : IN  ユーザID
      p_row_count         : OUT 書込み行数
  *******************************************************************************/
  PROCEDURE pr_insert_job_history(
      p_job_no            IN  VARCHAR2
    , p_file_name         IN  VARCHAR2
    , p_result_code       IN  NUMBER
    , p_total_count       IN  NUMBER
    , p_success_count     IN  NUMBER
    , p_error_count       IN  NUMBER
    , p_user_id           IN  VARCHAR2
    , p_row_count         OUT NUMBER
  );

  -- 実行中プロシージャ名
  g_active_proc         CHAR(30);

END C_S0601Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0601Q AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : TOPICS受入実績受信
    概要   : 受入実績ファイルを読み込み、受入実績IFに登録する。
    名前   : C_S0601Q
    履歴   :
      2017-10-17  FW)ITO  新規作成  V1.000
  *******************************************************************************/

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  /**************************************************************************************/
    c_program_name            CONSTANT VARCHAR2(8)    := 'C_S0601Q';
    c_resource_id             CONSTANT VARCHAR2(3)    := 'BAT';
    c_log_ext                 CONSTANT VARCHAR2(4)    := '.log';
    c_log_null_value_str      CONSTANT VARCHAR2(6)    := '(NULL)';
    c_messageid_start         CONSTANT VARCHAR2(5)    := 'X001I';   -- 処理開始
    c_messageid_normal_end    CONSTANT VARCHAR2(5)    := 'X002I';   -- 正常終了
    c_messageid_abort_end     CONSTANT VARCHAR2(5)    := 'X009E';   -- 異常終了
    c_messageid_syserr        CONSTANT VARCHAR2(5)    := 'X999E';   -- システムエラー
    c_messageid_freemsg       CONSTANT VARCHAR2(5)    := 'X000I';   -- フリーメッセージ用
    -- エラーメッセージ定義
    c_messageid_E0339         CONSTANT VARCHAR2(5)    := 'E0339';
    c_message_E0339           CONSTANT VARCHAR2(200)  := '必須パラメタが設定されていません。';
    c_messageid_E0315         CONSTANT VARCHAR2(5)    := 'E0315';
    c_message_E0315           CONSTANT VARCHAR2(100)  := 'TOPICS受入実績受信処理でエラーが発生しました。';
    c_messageid_W1221         CONSTANT VARCHAR2(5)    := 'W1221';
    c_message_W1221           CONSTANT VARCHAR2(100)  := 'TOPICS受領実績データに登録するデータは、ありませんでした。';
    c_messageid_I0071         CONSTANT VARCHAR2(5)    := 'I0071';
    c_message_I0071           CONSTANT VARCHAR2(100)  := 'TOPICS受領実績データへのファイル登録が完了しました。登録件数は{0}件です。';
    c_glovia_null_string      CONSTANT VARCHAR2(1)    := ' ';       -- 空値
    c_ret_code_ok             CONSTANT NUMBER(3)      := 0;         -- 正常終了
    c_ret_code_error          CONSTANT NUMBER(3)      := 100;       -- 異常終了
    --その他
    c_date_null_value         CONSTANT VARCHAR2(8)  := '00000000';  -- 日付のNULL判定
  /**************************************************************************************/

  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  /**************************************************************************************/
    -- ワークを検索するカーソル
    CURSOR cur_work(
        x_job_no         VARCHAR2
      )
    IS
      SELECT    record_seq                                  -- 明細番号
              , trim(substr(record_data,   1,  1)) col01    -- データ識別
              , trim(substr(record_data,   2,  1)) col02    -- 発注区分
              , trim(substr(record_data,   3,  5)) col03    -- かんＳＥＬＦ ＡＤＲ
              , trim(substr(record_data,   8,  1)) col04    -- 工場コード
              , trim(substr(record_data,   9,  5)) col05    -- 仕入先
              , trim(substr(record_data,  14,  1)) col06    -- 仕入先工区
              , trim(substr(record_data,  15,  2)) col07    -- 受入
              , trim(substr(record_data,  17,  3)) col08    -- 出荷場
              , trim(substr(record_data,  20,  4)) col09    -- 納入先
              , trim(substr(record_data,  24,  1)) col10    -- 納入先工区
              , trim(substr(record_data,  25,  5)) col11    -- 支給先
              , trim(substr(record_data,  30,  1)) col12    -- 支給先工区
              , trim(substr(record_data,  31,  5)) col13    -- 支給元
              , trim(substr(record_data,  36,  1)) col14    -- チケットカード＃
              , trim(substr(record_data,  37,  4)) col15    -- 背番号
              , trim(substr(record_data,  41, 20)) col16    -- 品番
              , trim(substr(record_data,  61,  5)) col17    -- 収容数
              , trim(substr(record_data,  66,  5)) col18    -- 発注納番
              , trim(substr(record_data,  71,  2)) col19    -- 頁Ｎｏ
              , trim(substr(record_data,  73,  2)) col20    -- 行Ｎｏ
              , case
                  when trim(substr(record_data,  75,  8)) = null              then  null
                  when trim(substr(record_data,  75,  8)) = c_date_null_value then  null
                  else trim(substr(record_data,  75,  8))
                  end as col21                              -- 納入日
              , trim(substr(record_data,  83,  2)) col22    -- 納入便
              , case
                  when trim(substr(record_data,  85,  8)) = null              then  null
                  when trim(substr(record_data,  85,  8)) = c_date_null_value then  null
                  else trim(substr(record_data,  85,  8))
                  end as col23                              -- 発注日
              , trim(substr(record_data,  93,  2)) col24    -- 発注便
              , case
                  when trim(substr(record_data,  95,  8)) = null              then  null
                  when trim(substr(record_data,  95,  8)) = c_date_null_value then  null
                  else trim(substr(record_data,  95,  8))
                  end as col25                              -- 受入日
              , case
                  when trim(substr(record_data, 103,  8)) = null              then  null
                  when trim(substr(record_data, 103,  8)) = c_date_null_value then  null
                  else trim(substr(record_data, 103,  8))
                  end as col26                              -- 中継地納入日
              , trim(substr(record_data, 111,  2)) col27    -- 中継地納入便
              , trim(substr(record_data, 113,  3)) col28    -- 箱数
              , trim(substr(record_data, 116,  6)) col29    -- 納入数
              , trim(substr(record_data, 122,  1)) col30    -- 分納回数
              , trim(substr(record_data, 123,  5)) col31    -- 箱種
              , trim(substr(record_data, 128,  5)) col32    -- 箱容積
              , trim(substr(record_data, 133,  1)) col33    -- 打切フラグ
              , trim(substr(record_data, 134,  8)) col34    -- 打切残数
              , trim(substr(record_data, 142,  5)) col35    -- 受付Ｎｏ
              , trim(substr(record_data, 147,  1)) col36    -- 受給区分（TMC標準帳票フラグ))
              , trim(substr(record_data, 148,  4)) col37    -- TMC支給先
              , trim(substr(record_data, 152,  1)) col38    -- TMC支給先工区
              , trim(substr(record_data, 153,  4)) col39    -- TMC支給元1
              , trim(substr(record_data, 157,  1)) col40    -- TMC支給元1工区
              , trim(substr(record_data, 158,  4)) col41    -- TMC支給元2
              , trim(substr(record_data, 162,  1)) col42    -- TMC支給元2工区
              , trim(substr(record_data, 163,  4)) col43    -- TMC仕入先
              , trim(substr(record_data, 167,  1)) col44    -- TMC仕入先工区
              , trim(substr(record_data, 168,  2)) col45    -- TMC受入
              , trim(substr(record_data, 170,  3)) col46    -- TMC出荷場
              , trim(substr(record_data, 173,  4)) col47    -- TMC背番号
              , trim(substr(record_data, 177, 12)) col48    -- TMC品番
              , trim(substr(record_data, 189,  6)) col49    -- 購買CCN
              , trim(substr(record_data, 195, 20)) col50    -- 購買オーダ
              , trim(substr(record_data, 215,  4)) col51    -- 購買ライン
              , trim(substr(record_data, 219,  3)) col52    -- 納入ライン
              , trim(substr(record_data, 222,  3)) col53    -- 納入便
              , trim(substr(record_data, 225,  8)) col54    -- 予算単位コード
              , trim(substr(record_data, 233,  4)) col55    -- 予算単位略名
              , substr(record_data, 237, 14)       col56    -- あき
      FROM      c_s302d wk
      WHERE     wk.JOB_NO = x_job_no
      ORDER BY  wk.job_no, wk.record_seq
    ;
  /**************************************************************************************/

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  /**************************************************************************************/
    g_execute_datetime      VARCHAR2(14);
    g_buffer                VARCHAR2(1024);   -- 作業領域
    g_is_err                BOOLEAN        := FALSE;        -- エラーフラグ
  /**************************************************************************************/

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  /**************************************************************************************/
    -- 主処理
    PROCEDURE pr_main(
        p_ccn               IN  VARCHAR2
      --, p_job_no            IN  VARCHAR2
      , p_import_directory  IN  VARCHAR2
      , p_import_file_name  IN  VARCHAR2
      , p_ok_row_count      OUT NUMBER
      , p_ng_row_count      OUT NUMBER
      , p_total_row_count   OUT NUMBER
      , p_job_no            OUT VARCHAR2
    );
    -- [ワーク]を検索し、受入実績IF(C_S501D)へ登録する
    PROCEDURE pr_import_main(
        p_ccn               IN  VARCHAR2
      , p_job_no            IN  VARCHAR2
      , p_import_file_name  IN  VARCHAR2
      , p_ok_row_count      OUT NUMBER
      , p_ng_row_count      OUT NUMBER
      , p_total_row_count   OUT NUMBER
    );
    -- 属性と整合性のチェック
    FUNCTION pf_import_check(
        row_work                IN  cur_work%ROWTYPE
      , p_sel_count             IN  NUMBER
    ) RETURN BOOLEAN;
    -- ファイルが存在するかどうか
    FUNCTION pf_exists_file(
      --  p_job_no            IN  VARCHAR2
        p_import_directory  IN  VARCHAR2
      , p_import_file_name  IN  VARCHAR2
    ) RETURN BOOLEAN;
    -- 必須項目に値が存在するかどうか
    FUNCTION pf_column_value_check(
        p_value                   IN  VARCHAR2
      , p_sel_count               IN  NUMBER
      , p_col_name                IN  VARCHAR2
    ) RETURN BOOLEAN;
    -- 英数字以外が存在するかどうか
    FUNCTION pf_value_string_check(
        p_value                   IN  VARCHAR2
      , p_sel_count               IN  NUMBER
      , p_col_name                IN  VARCHAR2
      , p_add_hyphen              IN  BOOLEAN   :=  FALSE
    ) RETURN BOOLEAN;
    -- 数字以外が存在するかどうか
    FUNCTION pf_value_number_check(
        p_value                   IN  VARCHAR2
      , p_sel_count               IN  NUMBER
      , p_col_name                IN  VARCHAR2
    ) RETURN BOOLEAN;
    -- 日付に変換できない値かどうか
    FUNCTION pf_value_date_check(
        p_value                   IN  VARCHAR2
      , p_sel_count               IN  NUMBER
      , p_col_name                IN  VARCHAR2
    ) RETURN BOOLEAN;
    -- 手配マスタに存在するかどうか
    FUNCTION pf_search_s101d(
          row_work              IN  cur_work%ROWTYPE
        , p_ccn                 IN  VARCHAR2
        , p_tmp_vendor          OUT VARCHAR2
        , p_tmp_ven_loc         OUT VARCHAR2
        , p_tmp_factory_div     OUT VARCHAR2
        , p_tmp_recv            OUT VARCHAR2
        , p_tmp_ship_loc        OUT VARCHAR2
        , p_tmp_item            OUT VARCHAR2
        , p_tmp_revision        OUT VARCHAR2
        , p_tmp_effbeg_date     OUT DATE
    ) RETURN BOOLEAN;
    -- ファイルを読み込み、[ワーク]に登録する
    PROCEDURE pr_read_ukejis(
        --  p_job_no                IN  VARCHAR2
          p_ccn                   IN  VARCHAR2
        , p_import_directory      IN  VARCHAR2
        , p_import_file_name      IN  VARCHAR2
        , p_ok_row_count          OUT NUMBER
        , p_ng_row_count          OUT NUMBER
        , p_total_row_count       OUT NUMBER
        , p_job_no                OUT VARCHAR2
    );

    -- TOPICS送受信管理NOの取得
    FUNCTION pr_get_topics_job_no(
      p_ccn                IN  VARCHAR2
     ,p_job_no             OUT VARCHAR2
    ) RETURN boolean;

    -- ワーク情報削除
    PROCEDURE pr_delete_s302d(
        p_job_no            IN  VARCHAR2
    );
    -- [ワーク]に１件追加する
    PROCEDURE pr_add_s302d(
        p_s302d             IN  c_s302d%ROWTYPE
    );
    -- [受入実績IF]に１件追加する
    PROCEDURE pr_add_s501d(
        p_s501d             IN  c_s501d%ROWTYPE
    );
  /**************************************************************************************/

  --------------------------------------
  -- プロシージャ・ファンクション本体
  --------------------------------------
  /**************************************************************************************/

    /*******************************************************************************
      タイプ : ファンクション
      機能   : 受入実績受信処理
      概要   : バッチログの出力と主処理の呼出しを行う。
      名前   : pr_import_to_s501d_from_ukejis
      戻り値 : なし
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_job_code          : IN  ジョブコード
        p_batch_date        : IN  バッチ実行日時
        p_log_directory     : IN  ログディレクトリ
        p_user_id           : IN  ユーザID
        p_ccn               : IN  会社コード
        --p_job_no            : IN  送受信管理No
        p_import_directory  : IN  取込ディレクトリ
        p_import_file_name  : IN  取込ファイル名
        p_result            : OUT 処理結果コード
        p_message_cd        : OUT 処理結果詳細コード
        p_ok_row_count      : OUT 正常行数
        p_ng_row_count      : OUT 異常行数
        p_total_row_count   : OUT 合計行数
    *******************************************************************************/
    PROCEDURE pr_import_to_s501d_from_ukejis(
          p_job_code          IN  VARCHAR2
        , p_batch_date        IN  VARCHAR2
        , p_log_directory     IN  VARCHAR2
        , p_user_id           IN  VARCHAR2
        , p_ccn               IN  VARCHAR2
        --, p_job_no            IN  VARCHAR2
        , p_import_directory  IN  VARCHAR2
        , p_import_file_name  IN  VARCHAR2
        , p_message_cd        OUT VARCHAR2
        , p_result            OUT VARCHAR2
        , p_ok_row_count      OUT NUMBER
        , p_ng_row_count      OUT NUMBER
        , p_total_row_count   OUT NUMBER
      )
      IS
        v_log_file_name           VARCHAR2(512);            --  ログファイル名
        v_ret_code                NUMBER(3);                --  処理結果コード
        v_input_param_err_flg     NUMBER(1) := 0;           --  パラメタチェック用フラグ
        v_exists_log              BOOLEAN;                  --  ログファイルのチェック用
        v_history_insert_row      NUMBER := 0;              --  履歴データの追加確認用
        v_job_no                  c_s204d.job_no%TYPE;      --  送受信管理No
      BEGIN

        -- パラメータを初期化
        --BEGIN
          p_message_cd      := c_messageid_E0315;
          p_result          := c_ret_code_error;
          p_ok_row_count    := 0;
          p_ng_row_count    := 0;
          p_total_row_count := 0;
        --END;

        -- 実行中プロシージャ名を設定
        --BEGIN
          g_active_proc := 'pr_import_to_s501d_from_ukejis';
          g_execute_datetime := TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
        --END;

        -- 開始ログを出力
        --BEGIN
          v_log_file_name := SUBSTR(g_execute_datetime,1,8) || '_' || c_program_name || c_log_ext;
          C_X9141Q.pr_createlog( p_ccn, p_log_directory, v_log_file_name, 'A');
          g_buffer := '【処理開始】TOPICS受入実績受信';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer);
        --END;

        -- peve業務日付ログを出力
        --BEGIN
          g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
          c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --END;

        -- 入力引数ログを出力
        --BEGIN
          g_buffer := '【パラメータ】ジョブコード     [' || NVL(p_job_code, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】バッチ起動年月日 [' || NVL(p_batch_date, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】ログディレクトリ [' || NVL(p_log_directory, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】ログインユーザ   [' || NVL(p_user_id, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】会社コード       [' || NVL(p_ccn, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          --g_buffer := '【パラメータ】送受信管理No     [' || NVL(p_job_no, c_log_null_value_str) || ']';
          --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】取込ディレクトリ [' || NVL(p_import_directory, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '【パラメータ】取込ファイル名   [' || NVL(p_import_file_name, c_log_null_value_str) || ']';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        --END;

        -- パラメタ必須チェック
        --BEGIN
          IF p_job_code IS NULL THEN
            -- ジョブコード
            v_input_param_err_flg := 1;
          ELSIF p_batch_date IS NULL THEN
            -- バッチ起動年月日
            v_input_param_err_flg := 1;
          ELSIF p_log_directory IS NULL THEN
            -- ログディレクトリ
            v_input_param_err_flg := 1;
          ELSIF p_user_id IS NULL THEN
            -- ログインユーザ
            v_input_param_err_flg := 1;
          ELSIF p_ccn IS NULL THEN
            -- 会社コード
            v_input_param_err_flg := 1;
          --ELSIF p_job_no IS NULL THEN
            -- 送受信管理No
          --  v_input_param_err_flg := 1;
          ELSIF p_import_directory IS NULL THEN
            -- 取込ディレクトリ
            v_input_param_err_flg := 1;
          ELSIF p_import_file_name IS NULL THEN
            -- 取込ファイル名
            v_input_param_err_flg := 1;
          END IF;
          -- 結果判定
          IF v_input_param_err_flg = 1 THEN
            -- パラメタ必須エラー
            p_message_cd := c_messageid_E0339;
            p_result     := c_ret_code_error;
            -- 異常終了ログを出力
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_E0339, c_message_E0339);
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
            RETURN;
          END IF;
        --END;

        -- 主処理
        --BEGIN
          pr_main(
              p_ccn
            --, p_job_no
            , p_import_directory
            , p_import_file_name
            , p_ok_row_count
            , p_ng_row_count
            , p_total_row_count
            , v_job_no
          );
        --END;

        -- ★★終了コードなどの設定★★
        IF (0 < p_ng_row_count) THEN
          ROLLBACK;
          C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_E0315, c_message_E0315);
          C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
          p_message_cd := c_messageid_abort_end;
          p_result := c_ret_code_error;
        ELSIF (0 < p_ok_row_count) THEN
          -- 履歴の追加に成功してから、COMMITする
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_I0071, REPLACE(c_message_I0071, '{0}', p_ok_row_count));
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_normal_end, NULL);
          p_message_cd := c_messageid_normal_end;
          p_result := c_ret_code_ok;
        ELSE
          ROLLBACK;
          C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_W1221, c_message_W1221);
          C_X9141Q.PR_WRITELOG(c_program_name, g_active_proc, c_messageid_abort_end, NULL);
          p_message_cd := c_messageid_abort_end;
          p_result := c_ret_code_error;
        END IF;

        -- 履歴の追加
        --C_S0601Q.PR_INSERT_JOB_HISTORY(p_job_no, p_import_file_name, p_result, p_total_row_count, p_ok_row_count, p_ng_row_count, p_user_id, v_history_insert_row);
        C_S0601Q.PR_INSERT_JOB_HISTORY(v_job_no, p_import_file_name, p_result, p_total_row_count, p_ok_row_count, p_ng_row_count, p_user_id, v_history_insert_row);
        if (v_history_insert_row = 1) then
          COMMIT;
        else
          ROLLBACK;
          p_result := c_ret_code_error;
        end if;

        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          p_result := c_ret_code_error;
          -- システムエラーログを出力
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, NULL);
          ROLLBACK;
          RETURN;
    END pr_import_to_s501d_from_ukejis;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : 主処理
      概要   :
      名前   : pr_main
      戻り値 : なし
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_ccn               : IN  会社コード
        --p_job_no            : IN  プロセスID
        p_import_directory  : IN  ユーザID
        p_import_file_name  : IN  ユーザID
        p_result            : OUT 処理結果コード
        p_message_cd        : OUT 処理結果詳細コード
        p_ok_row_count      : OUT 正常行数
        p_ng_row_count      : OUT 異常行数
        p_total_row_count   : OUT 合計行数
    *******************************************************************************/
    PROCEDURE pr_main(
          p_ccn               IN  VARCHAR2
        --, p_job_no            IN  VARCHAR2
        , p_import_directory  IN  VARCHAR2
        , p_import_file_name  IN  VARCHAR2
        , p_ok_row_count      OUT NUMBER
        , p_ng_row_count      OUT NUMBER
        , p_total_row_count   OUT NUMBER
        , p_job_no            OUT VARCHAR2
      )
      IS
        v_peve_month          VARCHAR2(6);              -- peve業務年月
        v_year_month          VARCHAR2(6);              -- 処理対象年月 (YYYYMM)
        v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
        work_ok_count         NUMBER(4)       := 0;
        work_ng_count         NUMBER(4)       := 0;
        work_total_count      NUMBER(4)       := 0;
        v_job_no              c_s204d.job_no%TYPE;      --  送受信管理No
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        v_save_active_proc := g_active_proc;
        g_active_proc      := 'pr_main';

        -- 初期化
        p_job_no := NULL;

        -- ワークの削除は最後に実行する
        --pr_delete_s302d( p_job_no );

        -- ファイルを読んで、ワークに登録する
        --pr_read_ukejis ( p_job_no, p_import_directory, p_import_file_name, work_ok_count, work_ng_count, work_total_count );
        pr_read_ukejis ( p_ccn, p_import_directory, p_import_file_name, work_ok_count, work_ng_count, work_total_count, v_job_no );

        -- 結果確認
        IF (0 < work_ng_count) THEN
          p_ok_row_count := work_ok_count;
          p_ng_row_count := work_ng_count;
          p_total_row_count := work_total_count;
        ELSE
          -- ワークを読んで、チェックを行い、DB登録する。
          --pr_import_main( p_ccn, p_job_no, p_import_file_name, p_ok_row_count, p_ng_row_count, p_total_row_count );
          pr_import_main( p_ccn, v_job_no, p_import_file_name, p_ok_row_count, p_ng_row_count, p_total_row_count );
        END IF;

        -- 最後にワークを削除する
        pr_delete_s302d( v_job_no );
        p_job_no := v_job_no;

        -- 実行中プロシージャ名を復元
        g_active_proc := v_save_active_proc;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE;
    END pr_main;

    /*******************************************************************************
      タイプ : プロシジャ
      機能   : ファイル読み込み
      概要   : ファイルを読み込んで、[ワーク] に１レコード追加する。
      名前   : pr_read_ukejis
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_s301d : IN  [手配マスタワーク] レコード
    *******************************************************************************/
    PROCEDURE pr_read_ukejis(
        --  p_job_no                IN  VARCHAR2
          p_ccn                   IN  VARCHAR2
        , p_import_directory      IN  VARCHAR2
        , p_import_file_name      IN  VARCHAR2
        , p_ok_row_count          OUT NUMBER
        , p_ng_row_count          OUT NUMBER
        , p_total_row_count       OUT NUMBER
        , p_job_no                OUT VARCHAR2
      )
      IS
        in_handle utl_file.file_type;
        v_save_active_proc            CHAR(30);                   -- 退避実行中プロシージャ名
        v_s302d                       c_s302d%ROWTYPE;            -- 手配マスタワーク
        v_file_chk                    boolean;
        buf                           varchar2(32767);
        buf_size                      NUMBER(5)         := 32767; -- BUFサイズ
        v_getJobNo                    boolean;
        v_job_no                      c_s204d.job_no%TYPE;        --  送受信管理No
    BEGIN
        -- 実行中プロシージャ名を退避、設定
        g_active_proc := 'pr_read_ukejis';

        -- 初期化
        p_ok_row_count := 0;
        p_ng_row_count := 0;
        p_total_row_count := 0;
        v_getJobNo := FALSE;
        p_job_no := NULL;

        -- ファイルが存在するかどうか
        --BEGIN
          --v_file_chk := pf_exists_file ( p_job_no, p_import_directory, p_import_file_name );
          v_file_chk := pf_exists_file ( p_import_directory, p_import_file_name );
          IF (NOT v_file_chk) THEN
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'ファイルが見つかりませんでした。');
            RETURN;
          END IF;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'ファイルが見つかりました。');
        --END;

        -- ファイルを読み込み
        BEGIN
          -- 読み込みモードでファイルオープン
          in_handle := utl_file.fopen(p_import_directory, p_import_file_name, 'r', buf_size);
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'ファイルをオープンしました。');
          LOOP

            BEGIN
              -- ファイルを1レコード読み込み
              utl_file.get_line(in_handle, buf);
              p_total_row_count := p_total_row_count + 1;
              C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, TO_CHAR(p_total_row_count) || '行目を読み込みました。');
              -- 確認
              IF (250 <> LENGTH(buf)) THEN
                g_buffer := '' || p_total_row_count || '行目の桁数（バイト数）は「250」と等しくないため、取り込むことができません。実際の長さは「' || TO_CHAR(LENGTH(buf)) || '」です。';
                C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
                p_ng_row_count := p_ng_row_count + 1;
              ELSIF (0 = NVL(LENGTH(TRIM(buf)), 0)) THEN
                g_buffer := '' || p_total_row_count || '行目はデータが無いため、スキップします。';
                C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
              ELSE
                -- レコードを編集

                IF NOT v_getJobNo THEN
                  -- TOPICS送受信管理NOの取得
                  v_getJobNo := pr_get_topics_job_no(p_ccn, v_job_no);

                  IF NOT v_getJobNo THEN
                    RAISE_APPLICATION_ERROR(-20001, 'TOPICS送受信管理NO採番の例外');
                  END IF;

                END IF;

                v_s302d.job_no          :=  v_job_no;                                     -- プロセスID
                v_s302d.record_seq      :=  p_total_row_count;                            -- 明細番号
                v_s302d.record_data     :=  buf;                                          -- 明細データ
                v_s302d.user_alpha1     :=  ' ';                                          -- ユーザ英字１
                v_s302d.user_alpha2     :=  ' ';                                          -- ユーザ英字２
                v_s302d.user_alpha3     :=  ' ';                                          -- ユーザ英字３
                v_s302d.user_num1       :=  0;                                            -- ユーザ数字１
                v_s302d.user_num2       :=  0;                                            -- ユーザ数字２
                v_s302d.user_num3       :=  0;                                            -- ユーザ数字３
                v_s302d.user_date       :=  NULL;                                         -- ユーザ日付
                v_s302d.user_time       :=  ' ';                                          -- ユーザ時間
                v_s302d.lock_date       :=  TRUNC(SYSDATE);                               -- タイムスタンプ日付
                v_s302d.lock_time       :=  TO_CHAR(SYSDATE, 'HH24MISS');                 -- タイムスタンプ時刻
                v_s302d.insert_dtm      :=  TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS');    -- データ登録日時
                v_s302d.insert_program  :=  c_program_name;                               -- データ登録元プログラム
                v_s302d.insert_id       :=  c_resource_id;                                -- データ登録元リソース
                v_s302d.update_dtm      :=  TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS');    -- データ更新日時
                v_s302d.update_program  :=  c_program_name;                               -- データ更新元プログラム
                v_s302d.update_id       :=  c_resource_id;                                -- データ更新元リソース
                -- ワーク追加
                pr_add_s302d( v_s302d );
                -- 追加件数
                p_ok_row_count := p_ok_row_count + 1;
              END IF;
            EXCEPTION
              WHEN NO_DATA_FOUND THEN
                -- ファイルの終端に来た場合は、ループ終了
                EXIT;
              WHEN OTHERS THEN
                g_buffer := '受入実績ファイルの読み込みループでエラー発生。';
                C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
                g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
                C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
                RAISE;
            END;
          END LOOP;

          -- ファイルクローズ
          utl_file.fclose(in_handle);
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, 'ファイルをクローズしました。');

        EXCEPTION
          WHEN UTL_FILE.INVALID_PATH THEN
            g_buffer := 'ファイルのパスが正しくありません。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          WHEN UTL_FILE.INVALID_OPERATION THEN
            g_buffer := 'ファイルをオープンできないか操作に失敗しました。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          WHEN UTL_FILE.READ_ERROR THEN
            g_buffer := '読み込み中にOSエラーが発生しました。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
            utl_file.fclose(in_handle);
          WHEN UTL_FILE.INTERNAL_ERROR THEN
            g_buffer := 'ORACLEで内部エラーが発生しました。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
            utl_file.fclose(in_handle);
          WHEN UTL_FILE.INVALID_FILENAME THEN
            g_buffer := 'ファイル名が正しくありません。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          WHEN UTL_FILE.ACCESS_DENIED THEN
            g_buffer := 'ファイルにアクセス権限がありません。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          WHEN UTL_FILE.CHARSETMISMATCH THEN
            g_buffer := 'オープン時の文字コードと呼び出した読み書き関数で使用する文字コードが一致しません。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
            utl_file.fclose(in_handle);
          WHEN OTHERS THEN
            g_buffer := '受入実績ファイルの読み込みループでエラー発生。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
            RAISE;
        END;

        -- 結果ログ出力
        g_buffer := 'ワーク     登録件数: ' || TO_CHAR(p_ok_row_count) || '件';
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        p_job_no := v_job_no;

        RETURN;

      EXCEPTION
        WHEN OTHERS THEN
          g_buffer := '受入実績ファイルの読み込みでエラー発生。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          g_buffer := '明細番号: ' || TO_CHAR(p_total_row_count) || '行目';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          RAISE;
    END pr_read_ukejis;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : TOPICS送受信管理NOの取得
      概要   : TOPICS送受信管理NOを取得します
      名前   : pr_get_topics_job_no
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_ccn               : IN  会社コード
        p_job_no            : OUT 送受信管理No
    *******************************************************************************/
    FUNCTION pr_get_topics_job_no(
      p_ccn                IN  VARCHAR2
     ,p_job_no             OUT VARCHAR2
    ) RETURN boolean
      IS
        v_max_try_num      NUMBER(1) := 1;          -- 初回失敗時のみ再登録を試す
        v_job_no           c_s204d.job_no%TYPE;     -- TOPICS送受信管理NOのワーク変数
        v_wk_result        NUMBER(1) := 0;          -- 採番処理の結果
        v_save_active_proc CHAR(30);                -- 退避実行中プロシージャ名
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        v_save_active_proc := g_active_proc;
        g_active_proc := 'pr_get_topics_job_no';

        -- 初期化
        p_job_no := NULL;
        g_is_err := FALSE;

        -- セーブポイント
        SAVEPOINT RE_START;

        -- TOPICS送受信管理NOの取得
        C_X9130Q.pr_get_topics_xfer_job_no(   p_ccn           -- IN  会社コード
                                            , c_resource_id   -- IN  ユーザID
                                            , c_program_name  -- IN  プログラム名
                                            , v_wk_result     -- OUT 処理結果
                                            , v_job_no        -- OUT TOPICS送受信管理NO
                                          );
        
        -- TOPICS送受信管理NOの取得に失敗した場合は最大試行回数まで取り直す
        g_is_err := NOT ( v_wk_result= 0 );
        IF g_is_err THEN
          -- 最大試行回数までセーブポイントから再開
          IF v_max_try_num > 0 THEN
            v_max_try_num := v_max_try_num - 1;
            ROLLBACK TO SAVEPOINT RE_START;
          ELSE
            g_buffer := 'TOPICS送受信管理NOの採番に失敗しました。';
            C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_active_proc := v_save_active_proc;

            RETURN FALSE;
          END IF;
        ELSE
          -- 最大試行回数を初期化
          v_max_try_num := 1;
        END IF;
        
        p_job_no := v_job_no;

        IF p_job_no IS NULL THEN
          g_buffer := 'TOPICS送受信管理NOの採番に失敗しました。';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
	        g_active_proc := v_save_active_proc;
          RETURN FALSE;
        ELSE
          g_buffer := 'TOPICS送受信管理NOが採番されました。（' || p_job_no || '）';
          C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
	        g_active_proc := v_save_active_proc;
          RETURN TRUE;
        END IF;

    END pr_get_topics_job_no;

    /*******************************************************************************
      タイプ : プロシージャ
      機能   : TOPICS受入実績受信
      概要   : ワークから受信データを取得し、受入実績IFへ登録する
      名前   : pr_import_main
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_ccn               : IN  会社コード
        p_job_no            : IN  送受信管理No
        p_import_file_name  : IN  取込ファイル名
        p_ok_row_count      : OUT 正常行数
        p_ng_row_count      : OUT 異常行数
        p_total_row_count   : OUT 合計行数
    *******************************************************************************/
    PROCEDURE pr_import_main(
          p_ccn               IN  VARCHAR2
        , p_job_no            IN  VARCHAR2
        , p_import_file_name  IN  VARCHAR2
        , p_ok_row_count      OUT NUMBER
        , p_ng_row_count      OUT NUMBER
        , p_total_row_count   OUT NUMBER
      )
      IS
        v_save_active_proc    CHAR(30);         -- 退避実行中プロシージャ名
        v_s501d               c_s501d%ROWTYPE;  -- 受入実績IF
        v_check_result        BOOLEAN := TRUE;  -- チェック結果
        v_tmp_vendor          VARCHAR2(5);
        v_tmp_ven_loc         VARCHAR2(6);
        v_tmp_factory_div     VARCHAR2(1);
        v_tmp_recv            VARCHAR2(2);
        v_tmp_ship_loc        VARCHAR2(3);
        v_tmp_item            VARCHAR2(20);
        v_tmp_revision        VARCHAR2(6);
        v_tmp_effbeg_date     DATE;
      BEGIN

        -- 実行中プロシージャ名を退避、設定
        --BEGIN
          v_save_active_proc := g_active_proc;
          g_active_proc := 'pr_import_main';
        --END;

        -- ワークを検索する
        BEGIN
          -- 初期化
          p_ok_row_count := 0;
          p_ng_row_count := 0;
          p_total_row_count := 0;

          FOR rec IN cur_work ( p_job_no ) LOOP
            -- 購買数が0件？
            IF (rec.col29 IS NULL OR rec.col29= 0) THEN
              g_buffer := '納入数が0だったため、スキップします。';
            ELSE
              -- 検索件数
              p_total_row_count := p_total_row_count + 1;
              -- 属性チェック
              v_check_result := pf_import_check(rec, p_total_row_count);
              -- 整合性チェック
              IF (v_check_result) THEN
                v_check_result := pf_search_s101d(
                    rec
                  , p_ccn
                  , v_tmp_vendor
                  , v_tmp_ven_loc
                  , v_tmp_factory_div
                  , v_tmp_recv
                  , v_tmp_ship_loc
                  , v_tmp_item
                  , v_tmp_revision
                  , v_tmp_effbeg_date);
                IF (NOT v_check_result) THEN
                  g_buffer := TO_CHAR(p_total_row_count) || '行目で、手配マスタに該当するデータがありませんでした。';
                  g_buffer := g_buffer || '（品番 = ' || rec.col16 || '/仕入先-工区-出荷場 = ' || rec.col05 || '-' || rec.col06 || '-' || rec.col08 ||  '/予算単位(受入) = ' || rec.col54 || '(' || rec.col07 || ') /対象日付 = '|| rec.col25 || ')';
                  C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
                END IF;
              END IF;
              -- 登録処理
              IF (v_check_result) THEN
                -- レコードを編集
                v_s501d.job_no                :=  p_job_no;                                   -- 送受信管理No
                v_s501d.file_name             :=  p_import_file_name;                         -- ファイル名
                v_s501d.record_seq            :=  rec.record_seq;                             -- 明細番号
                -- 属性
                v_s501d.CCN                   :=  p_ccn;
                v_s501d.VENDOR                :=  v_tmp_vendor;
                v_s501d.VEN_LOC               :=  v_tmp_ven_loc;
                v_s501d.FACTORY_DIV           :=  v_tmp_factory_div;
                v_s501d.RECV                  :=  v_tmp_recv;
                v_s501d.SHIP_LOC              :=  v_tmp_ship_loc;
                v_s501d.ITEM                  :=  v_tmp_item;
                v_s501d.REVISION              :=  v_tmp_revision;
                v_s501d.EFFBEG_DATE           :=  v_tmp_effbeg_date;
                v_s501d.UKEJIS_COL01          :=  rec.col01;
                v_s501d.UKEJIS_COL02          :=  rec.col02;
                v_s501d.UKEJIS_COL03          :=  rec.col03;
                v_s501d.UKEJIS_COL04          :=  rec.col04;
                v_s501d.UKEJIS_COL05          :=  rec.col05;
                v_s501d.UKEJIS_COL06          :=  rec.col06;
                v_s501d.UKEJIS_COL07          :=  rec.col07;
                v_s501d.UKEJIS_COL08          :=  rec.col08;
                v_s501d.UKEJIS_COL09          :=  rec.col09;
                v_s501d.UKEJIS_COL10          :=  rec.col10;
                v_s501d.UKEJIS_COL11          :=  rec.col11;
                v_s501d.UKEJIS_COL12          :=  rec.col12;
                v_s501d.UKEJIS_COL13          :=  rec.col13;
                v_s501d.UKEJIS_COL14          :=  rec.col14;
                v_s501d.UKEJIS_COL15          :=  rec.col15;
                v_s501d.UKEJIS_COL16          :=  rec.col16;
                v_s501d.UKEJIS_COL17          :=  rec.col17;
                v_s501d.UKEJIS_COL18          :=  rec.col18;
                v_s501d.UKEJIS_COL19          :=  rec.col19;
                v_s501d.UKEJIS_COL20          :=  rec.col20;
                v_s501d.UKEJIS_COL21          :=  rec.col21;
                v_s501d.UKEJIS_COL22          :=  rec.col22;
                v_s501d.UKEJIS_COL23          :=  rec.col23;
                v_s501d.UKEJIS_COL24          :=  rec.col24;
                v_s501d.UKEJIS_COL25          :=  rec.col25;
                v_s501d.UKEJIS_COL26          :=  rec.col26;
                v_s501d.UKEJIS_COL27          :=  rec.col27;
                v_s501d.UKEJIS_COL28          :=  rec.col28;
                v_s501d.UKEJIS_COL29          :=  rec.col29;
                v_s501d.UKEJIS_COL30          :=  rec.col30;
                v_s501d.UKEJIS_COL31          :=  rec.col31;
                v_s501d.UKEJIS_COL32          :=  rec.col32;
                v_s501d.UKEJIS_COL33          :=  rec.col33;
                v_s501d.UKEJIS_COL34          :=  rec.col34;
                v_s501d.UKEJIS_COL35          :=  rec.col35;
                v_s501d.UKEJIS_COL36          :=  rec.col36;
                v_s501d.UKEJIS_COL37          :=  rec.col37;
                v_s501d.UKEJIS_COL38          :=  rec.col38;
                v_s501d.UKEJIS_COL39          :=  rec.col39;
                v_s501d.UKEJIS_COL40          :=  rec.col40;
                v_s501d.UKEJIS_COL41          :=  rec.col41;
                v_s501d.UKEJIS_COL42          :=  rec.col42;
                v_s501d.UKEJIS_COL43          :=  rec.col43;
                v_s501d.UKEJIS_COL44          :=  rec.col44;
                v_s501d.UKEJIS_COL45          :=  rec.col45;
                v_s501d.UKEJIS_COL46          :=  rec.col46;
                v_s501d.UKEJIS_COL47          :=  rec.col47;
                v_s501d.UKEJIS_COL48          :=  rec.col48;
                v_s501d.PUR_CCN               :=  rec.col49;
                v_s501d.PO_NUM                :=  rec.col50;
                v_s501d.PO_LINE               :=  rec.col51;
                v_s501d.PO_DEL_NUM            :=  rec.col52;
                v_s501d.DELV_NUM              :=  rec.col53;
                v_s501d.BUDGET_GROUP          :=  rec.col54;
                v_s501d.BUDGET_GROUP_SHORT    :=  rec.col55;
                v_s501d.FREE_SPACE            :=  rec.col56;
                -- その他
                v_s501d.user_alpha1           :=  ' ';                                        -- ユーザ英字１
                v_s501d.user_alpha2           :=  ' ';                                        -- ユーザ英字２
                v_s501d.user_alpha3           :=  ' ';                                        -- ユーザ英字３
                v_s501d.user_num1             :=  0;                                          -- ユーザ数字１
                v_s501d.user_num2             :=  0;                                          -- ユーザ数字２
                v_s501d.user_num3             :=  0;                                          -- ユーザ数字３
                v_s501d.user_date             :=  NULL;                                       -- ユーザ日付
                v_s501d.user_time             :=  ' ';                                        -- ユーザ時間
                v_s501d.lock_date             :=  TRUNC(SYSDATE);                             -- タイムスタンプ日付
                v_s501d.lock_time             :=  TO_CHAR(SYSDATE, 'HH24MISS');               -- タイムスタンプ時刻
                v_s501d.insert_dtm            :=  TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ登録日時
                v_s501d.insert_program        :=  c_program_name;                             -- データ登録元プログラム
                v_s501d.insert_id             :=  c_resource_id;                              -- データ登録元リソース
                v_s501d.update_dtm            :=  TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS');  -- データ更新日時
                v_s501d.update_program        :=  c_program_name;                             -- データ更新元プログラム
                v_s501d.update_id             :=  c_resource_id;                              -- データ更新元リソース
                -- ワーク追加
                pr_add_s501d( v_s501d );
                p_ok_row_count := p_ok_row_count + 1;
              ELSE
                g_buffer := TO_CHAR(p_total_row_count) || '行目の入力チェックで不備を検知しました。';
                C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
                p_ng_row_count := p_ng_row_count + 1;
              END IF;
            END IF;
          END LOOP;
        END;
        -- 処理結果ログ出力
        --BEGIN
          IF (p_ng_row_count = 0) THEN
            g_buffer := 'ワーク     検索件数: ' || TO_CHAR(p_total_row_count) || '件';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := '受入実績IF 追加件数: ' || TO_CHAR(p_ok_row_count) || '件';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          ELSE
            g_buffer := 'ワーク     検索件数: ' || TO_CHAR(p_total_row_count) || '件';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := 'ワーク     正常件数: ' || TO_CHAR(p_ok_row_count) || '件';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
            g_buffer := 'ワーク     異常件数: ' || TO_CHAR(p_ng_row_count) || '件';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          END IF;
        --END;
        -- 実行中プロシージャ名を復元
        g_active_proc := v_save_active_proc;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          g_buffer := '受入実績IF登録処理でエラー発生: ' || TO_CHAR(p_total_row_count) || '件目';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          RAISE;
    END pr_import_main;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : TOPICS受入実績受信データチェック
      概要   : データの属性と整合性をチェックします
      名前   : pf_import_check
      ------------------------------------------------------------------------------
      パラメタ一覧
        row_work             : IN  チェック対象行
        p_sel_count          : IN  行番号
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_import_check(
          row_work                IN  cur_work%ROWTYPE
        , p_sel_count             IN  NUMBER
      ) RETURN BOOLEAN
      IS
        v_save_active_proc        CHAR(30);   -- 退避実行中プロシージャ名
        v_result                  BOOLEAN := TRUE;
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        v_save_active_proc := g_active_proc;
        g_active_proc := 'pf_import_check';

        --BEGIN -- 必須項目チェック
          IF (NOT pf_column_value_check( row_work.col01, p_sel_count, 'データ識別' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col02, p_sel_count, '発注区分' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col03, p_sel_count, 'かんＳＥＬＦ　ＡＤＲ' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col04, p_sel_count, '工場コード' )) THEN
        --  v_result := FALSE;
        --END IF;
          IF (NOT pf_column_value_check( row_work.col05, p_sel_count, '仕入先' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col06, p_sel_count, '仕入先工区' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col07, p_sel_count, '受入' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col08, p_sel_count, '出荷場' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col09, p_sel_count, '納入先' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col10, p_sel_count, '納入先工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col11, p_sel_count, '支給先' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col12, p_sel_count, '支給先工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col13, p_sel_count, '支給元' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col14, p_sel_count, 'チケットカード＃' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col15, p_sel_count, '背番号' )) THEN
        --  v_result := FALSE;
        --END IF;
          IF (NOT pf_column_value_check( row_work.col16, p_sel_count, '品番' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col17, p_sel_count, '収容数' )) THEN
        --  v_result := FALSE;
        --END IF;
          IF (NOT pf_column_value_check( row_work.col18, p_sel_count, '発注納番' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col19, p_sel_count, '頁Ｎｏ' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col20, p_sel_count, '行Ｎｏ' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col21, p_sel_count, '納入日' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col22, p_sel_count, '納入便' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col23, p_sel_count, '発注日' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col24, p_sel_count, '発注便' )) THEN
        --  v_result := FALSE;
        --END IF;
          IF (NOT pf_column_value_check( row_work.col25, p_sel_count, '受入日' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col26, p_sel_count, '中継地納入日' )) THEN
        --  v_result := FALSE;
        --END IF;
          -- col27
          IF (NOT pf_column_value_check( row_work.col28, p_sel_count, '箱数' )) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_column_value_check( row_work.col29, p_sel_count, '納入数' )) THEN
            v_result := FALSE;
          END IF;
        --IF (NOT pf_column_value_check( row_work.col30, p_sel_count, '分納回数' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col31, p_sel_count, '箱種' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col32, p_sel_count, '箱容積' )) THEN
        --  v_result := FALSE;
        --END IF;
          -- col33
          -- col34
        --IF (NOT pf_column_value_check( row_work.col35, p_sel_count, '受付Ｎｏ' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col36, p_sel_count, '受給区分（TMC標準帳票フラグ）' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col37, p_sel_count, 'TMC支給先' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col38, p_sel_count, 'TMC支給先工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col39, p_sel_count, 'TMC支給元1' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col40, p_sel_count, 'TMC支給元2' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col41, p_sel_count, 'TMC支給元2工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col42, p_sel_count, 'TMC仕入先' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col43, p_sel_count, 'TMC仕入先工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col44, p_sel_count, 'TMC受入' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col45, p_sel_count, 'TMC出荷場' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col46, p_sel_count, 'TMC支給先工区' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col47, p_sel_count, 'TMC背番号' )) THEN
        --  v_result := FALSE;
        --END IF;
        --IF (NOT pf_column_value_check( row_work.col48, p_sel_count, 'TMC品番' )) THEN
        --  v_result := FALSE;
        --END IF;
          IF (NOT pf_column_value_check( row_work.col54, p_sel_count, '予算単位コード' )) THEN
            v_result := FALSE;
          END IF;
        --END

        --BEGIN -- 数値項目チェック
          IF (NOT pf_value_number_check(row_work.col28, p_sel_count, '箱数')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_number_check(row_work.col29, p_sel_count, '納入数')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_number_check(row_work.col30, p_sel_count, '分納回数')) THEN
            v_result := FALSE;
          END IF;
        --END

        --BEGIN -- 日付項目チェック
          IF (NOT pf_value_date_check(row_work.col21, p_sel_count, '納入日')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_date_check(row_work.col23, p_sel_count, '発注日')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_date_check(row_work.col25, p_sel_count, '受入日')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_date_check(row_work.col26, p_sel_count, '中継地納入日')) THEN
            v_result := FALSE;
          END IF;
        --END

        --BEGIN -- 英数字以外
          IF (NOT pf_value_string_check(row_work.col01, p_sel_count, 'データ識別')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col04, p_sel_count, '工場コード')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col05, p_sel_count, '仕入先')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col06, p_sel_count, '仕入先工区')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col07, p_sel_count, '受入')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col08, p_sel_count, '出荷場')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col09, p_sel_count, '納入先')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col10, p_sel_count, '納入先工区')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col11, p_sel_count, '支給先')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col12, p_sel_count, '支給先工区')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col13, p_sel_count, '支給元')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col14, p_sel_count, 'チケットカード＃')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col15, p_sel_count, '背番号')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col16, p_sel_count, '品番', TRUE)) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col18, p_sel_count, '発注納番')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col31, p_sel_count, '箱種')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col36, p_sel_count, '受給区分（TMC標準帳票フラグ）')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col37, p_sel_count, 'ＴＭＣ支給先')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col38, p_sel_count, 'ＴＭＣ支給先工区')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col39, p_sel_count, 'ＴＭＣ支給元１')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col40, p_sel_count, 'ＴＭＣ支給元工区１')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col41, p_sel_count, 'ＴＭＣ支給元２')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col42, p_sel_count, 'ＴＭＣ支給元工区２')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col43, p_sel_count, 'ＴＭＣ仕入先')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col44, p_sel_count, 'ＴＭＣ仕入先工区')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col45, p_sel_count, 'ＴＭＣ受入')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col46, p_sel_count, 'ＴＭＣ出荷場')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col47, p_sel_count, 'ＴＭＣ背番号')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col48, p_sel_count, 'ＴＭＣ品番')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col49, p_sel_count, '購買ＣＣＮ')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col50, p_sel_count, '購買オーダ')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col51, p_sel_count, '購買ライン')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col52, p_sel_count, '納入ライン')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col53, p_sel_count, '納入便')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col54, p_sel_count, '予算単位コード')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col55, p_sel_count, '予算単位略名')) THEN
            v_result := FALSE;
          END IF;
          IF (NOT pf_value_string_check(row_work.col56, p_sel_count, 'あき')) THEN
            v_result := FALSE;
          END IF;
        --END

        --BEGIN -- 特定項目
          IF (row_work.col01 IS NOT NULL AND row_work.col01 <> 'B') THEN
            v_result := FALSE;
            g_buffer := '' || TO_CHAR(p_sel_count) || '行目の「データ識別」に、「B」以外の値「' || row_work.col01 || '」が設定されています。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          END IF;
          IF (row_work.col02 IS NOT NULL AND row_work.col02 NOT IN ('1', '2', '3', '5')) THEN
            v_result := FALSE;
            g_buffer := '' || TO_CHAR(p_sel_count) || '行目の「発注区分」に、「1」「2」「3」「5」以外の値「' || row_work.col02 || '」が設定されています。';
            C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          END IF;
        --END

        g_active_proc := v_save_active_proc;
        RETURN v_result;
    END pf_import_check;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : データ設定確認
      概要   : データに値が設定されているかをチェックします
      名前   : pf_column_value_check
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_value             : IN  チェック対象の値
        p_sel_count         : IN  行番号
        p_col_name          : IN  列名
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_column_value_check(
          p_value                   IN  VARCHAR2
        , p_sel_count               IN  NUMBER
        , p_col_name                IN  VARCHAR2
      ) RETURN BOOLEAN
      IS
        v_result                      BOOLEAN :=  TRUE;
      BEGIN
        IF (TRIM(p_value) IS NULL) THEN
          v_result := FALSE;
          g_buffer := '' || TO_CHAR(p_sel_count) || '行目の必須項目「' || p_col_name || '」に値が設定されていません。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        END IF;
        RETURN v_result;
    END pf_column_value_check;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : データ設定確認
      概要   : データに英数字が設定されているかをチェックします
      名前   : pf_value_string_check
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_value             : IN  チェック対象の値
        p_sel_count         : IN  行番号
        p_col_name          : IN  列名
        p_add_hyphen        : IN  ハイフンを許可する（デフォルト : FALSE）
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_value_string_check(
          p_value                   IN  VARCHAR2
        , p_sel_count               IN  NUMBER
        , p_col_name                IN  VARCHAR2
        , p_add_hyphen              IN  BOOLEAN       :=  FALSE
      ) RETURN BOOLEAN
      IS
        v_result                        BOOLEAN       :=  TRUE;
        v_check_format                  VARCHAR2(14);
        v_message_option                VARCHAR2(16);
      BEGIN
        IF p_add_hyphen THEN
          v_check_format    := '[^0-9A-Za-z\-]';
          v_message_option  := '英数字とハイフン';
        ELSE
          v_check_format  := '[^0-9A-Za-z]';
          v_message_option  := '英数字';
        END IF;
        IF (TRIM(p_value) IS NOT NULL AND REGEXP_LIKE(TRIM(p_value), v_check_format, 'x')) THEN
          v_result := FALSE;
          g_buffer := '' || TO_CHAR(p_sel_count) || '行目の「' || p_col_name || '」に、' || v_message_option || '以外の値「' || p_value || '」が設定されています。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        END IF;
        RETURN v_result;
    END pf_value_string_check;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : データ設定確認
      概要   : データに数字が設定されているかをチェックします
      名前   : pf_value_number_check
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_value             : IN  チェック対象の値
        p_sel_count         : IN  行番号
        p_col_name          : IN  列名
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_value_number_check(
          p_value                   IN  VARCHAR2
        , p_sel_count               IN  NUMBER
        , p_col_name                IN  VARCHAR2
      ) RETURN BOOLEAN
      IS
        v_result                      BOOLEAN :=  TRUE;
      BEGIN
        IF (TRIM(p_value) IS NOT NULL AND REGEXP_LIKE(TRIM(p_value), '[^0-9]', 'x')) THEN
          v_result := FALSE;
          g_buffer := '' || TO_CHAR(p_sel_count) || '行目の「' || p_col_name || '」に、数字以外の値「' || p_value || '」が設定されています。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        END IF;
        RETURN v_result;
    END pf_value_number_check;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : データ設定確認
      概要   : データに日付に変換可能な数字が設定されているかをチェックします
      名前   : pf_value_date_check
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_value             : IN  チェック対象の値
        p_sel_count         : IN  行番号
        p_col_name          : IN  列名
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_value_date_check(
          p_value                   IN  VARCHAR2
        , p_sel_count               IN  NUMBER
        , p_col_name                IN  VARCHAR2
      ) RETURN BOOLEAN
      IS
        v_date                        DATE;
      BEGIN
        IF (TRIM(p_value) IS NOT NULL) THEN
          v_date := TO_DATE(p_value, 'YYYYMMDD');
        END IF;
        RETURN TRUE;
      EXCEPTION
        WHEN OTHERS THEN
          g_buffer := '' || TO_CHAR(p_sel_count) || '行目の「' || p_col_name || '」に、日付に変換できない値「' || p_value || '」が設定されています。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          RETURN FALSE;
    END pf_value_date_check;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : ファイルがあるか
      概要   : ファイルが存在するかどうか
      名前   : pf_read_ukejis
      ------------------------------------------------------------------------------
      パラメタ一覧
        --p_job_no           : IN  送受信管理No
        p_import_directory : IN  ディレクトリ
        p_import_file_name : IN  ファイル名
      戻り値
        BOOLEAN TRUE:ファイルが存在する/FALSE: ファイルが存在しない
    *******************************************************************************/
    FUNCTION pf_exists_file(
        --  p_job_no                IN  VARCHAR2
          p_import_directory      IN  VARCHAR2
        , p_import_file_name      IN  VARCHAR2
      ) RETURN BOOLEAN
      IS
        v_save_active_proc        CHAR(30);   -- 退避実行中プロシージャ名
        v_file_chk                boolean;
        v_file_size               number;
        v_block_size              number;
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        v_save_active_proc := g_active_proc;
        g_active_proc := 'pr_exists_file';
        -- ファイル属性の取得
        utl_file.fgetattr( p_import_directory, p_import_file_name, v_file_chk , v_file_size , v_block_size);
        g_active_proc := v_save_active_proc;
        RETURN v_file_chk;
    END pf_exists_file;

    /*******************************************************************************
      タイプ : ファンクション
      機能   : 手配マスタチェック
      概要   : 手配マスタにデータが存在するか確認します
      名前   : pf_search_s101d
      ------------------------------------------------------------------------------
      パラメタ一覧
        row_work             : IN  チェック対象行
        p_sel_count          : IN  行番号
      戻り値
        TRUE = チェックOK / FALSE = チェックNG
    *******************************************************************************/
    FUNCTION pf_search_s101d(
          row_work              IN  cur_work%ROWTYPE
        , p_ccn                 IN  VARCHAR2
        , p_tmp_vendor          OUT VARCHAR2
        , p_tmp_ven_loc         OUT VARCHAR2
        , p_tmp_factory_div     OUT VARCHAR2
        , p_tmp_recv            OUT VARCHAR2
        , p_tmp_ship_loc        OUT VARCHAR2
        , p_tmp_item            OUT VARCHAR2
        , p_tmp_revision        OUT VARCHAR2
        , p_tmp_effbeg_date     OUT DATE
      ) RETURN BOOLEAN
      IS
        TYPE tS101D IS TABLE OF C_S101D%ROWTYPE;
        v_save_active_proc          CHAR(30);         -- 退避実行中プロシージャ名
        vS101D                      tS101D;
        v_result                    BOOLEAN;
        v_max_effbeg_date           DATE;
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        --BEGIN
          v_save_active_proc := g_active_proc;
          g_active_proc := 'pf_search_s101d';
        --END;

        -- 検索
        --BEGIN
--          SELECT    dt.* BULK COLLECT
--          INTO      vS101D
          SELECT    MAX(EFFBEG_DATE)
          INTO      v_max_effbeg_date
          FROM      C_S101D dt
          INNER JOIN ITCCNADD itmadd
             ON itmadd.CCN  = dt.CCN
            AND itmadd.ITEM = dt.ITEM
            AND itmadd.REVISION = dt.REVISION
          WHERE     dt.CCN          = p_ccn
                AND dt.VENDOR       = row_work.col05
                AND dt.VEN_LOC      = ' '
                AND dt.FACTORY_DIV  = row_work.col06
                AND dt.RECV         = row_work.col07
                AND dt.SHIP_LOC     = NVL(row_work.col08, ' ')
--                AND dt.EFFBEG_DATE  <=  row_work.col25
--                AND dt.EFFEND_DATE  >=  row_work.col25
                AND dt.EFFBEG_DATE  <=  row_work.col25
                AND ( CASE itmadd.CUST_SUPPLIED WHEN 'Y'
                      THEN TRIM(REPLACE(dt.ITEM, '-', '') || dt.RUIBETSU) -- 支給品：TMC品番体系の品番
                      ELSE TRIM(REPLACE(dt.ITEM || dt.REVISION, '-', '')) -- 自給品：PEVE自給品品番体系の品番
                      END = REPLACE(row_work.col16, '-', '')
                    ) ;
        --END

        -- 結果を設定
--        IF (vS101D.COUNT = 0) THEN
        IF v_max_effbeg_date IS NULL THEN
          v_result          :=  FALSE;
          p_tmp_vendor      :=  NULL;
          p_tmp_ven_loc     :=  NULL;
          p_tmp_factory_div :=  NULL;
          p_tmp_recv        :=  NULL;
          p_tmp_ship_loc    :=  NULL;
          p_tmp_item        :=  NULL;
          p_tmp_revision    :=  NULL;
          p_tmp_effbeg_date :=  NULL;
        ELSE
          BEGIN

            SELECT    dt.* BULK COLLECT
            INTO      vS101D
            FROM      C_S101D dt
            INNER JOIN ITCCNADD itmadd
               ON itmadd.CCN  = dt.CCN
              AND itmadd.ITEM = dt.ITEM
              AND itmadd.REVISION = dt.REVISION
            WHERE     dt.CCN          = p_ccn
                  AND dt.VENDOR       = row_work.col05
                  AND dt.VEN_LOC      = ' '
                  AND dt.FACTORY_DIV  = row_work.col06
                  AND dt.RECV         = row_work.col07
                  AND dt.SHIP_LOC     = NVL(row_work.col08, ' ')
                  AND dt.EFFBEG_DATE  =  v_max_effbeg_date
                  AND ( CASE itmadd.CUST_SUPPLIED WHEN 'Y'
                        THEN TRIM(REPLACE(dt.ITEM, '-', '') || dt.RUIBETSU) -- 支給品：TMC品番体系の品番
                        ELSE TRIM(REPLACE(dt.ITEM || dt.REVISION, '-', '')) -- 自給品：PEVE自給品品番体系の品番
                        END = REPLACE(row_work.col16, '-', '')
                      ) ;

            v_result          :=  TRUE;
            p_tmp_vendor      :=  vS101D(1).VENDOR;
            p_tmp_ven_loc     :=  vS101D(1).VEN_LOC;
            p_tmp_factory_div :=  vS101D(1).FACTORY_DIV;
            p_tmp_recv        :=  vS101D(1).RECV;
            p_tmp_ship_loc    :=  vS101D(1).SHIP_LOC;
            p_tmp_item        :=  vS101D(1).ITEM;
            p_tmp_revision    :=  vS101D(1).REVISION;
            p_tmp_effbeg_date :=  vS101D(1).EFFBEG_DATE;

          -- 後始末
          vS101D.DELETE;

          END;
        END IF;

        g_active_proc := v_save_active_proc;
        RETURN v_result;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE;
    END pf_search_s101d;

    /*******************************************************************************
      タイプ : プロシージャ
      機能   : ワーク削除
      概要   : ワークテーブルデータを削除する
      名前   : pr_delete_s302d
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_job_no : IN  ﾌﾟﾛｾｽID
    *******************************************************************************/
    PROCEDURE pr_delete_s302d(
        p_job_no  IN  VARCHAR2
      )
      IS
        v_save_active_proc    CHAR(30);                 -- 退避実行中プロシージャ名
        v_del_count           NUMBER;                   -- 削除件数
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        v_save_active_proc := g_active_proc;
        g_active_proc := 'pr_delete_s302d';
        -- [手配マスタワーク情報]を削除
        BEGIN
          DELETE
          FROM    c_s302d
          WHERE   job_no  = p_job_no  -- ジョブNo
          ;
        END;
        -- 処理結果ログ出力
        BEGIN
          v_del_count := SQL%ROWCOUNT;
          g_buffer := '受入実績受信ワーク 削除件数: ' || TO_CHAR( v_del_count) || '件';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
        END;
        -- 実行中プロシージャ名を復元
        g_active_proc := v_save_active_proc;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          -- ワーク削除エラー
          g_buffer := '受入実績受信ワーク[C_S302D]の削除でエラーが発生しました。(ジョブNo:' || p_job_no || ')';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          RAISE;
    END pr_delete_s302d;

    /*******************************************************************************
      タイプ : プロシジャ
      機能   : [ワーク] を追加
      概要   : [ワーク] に１レコード追加する。
      名前   : pr_add_s302d
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_s302d : IN  [ワーク] レコード
    *******************************************************************************/
    PROCEDURE pr_add_s302d(
        p_s302d         IN c_s302d%ROWTYPE
      )
      IS
        v_save_active_proc    CHAR(30);       -- 退避実行中プロシージャ名
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        g_active_proc := 'pr_add_s302d';

        -- [ワーク] に１レコード追加
        --BEGIN
          INSERT
            INTO c_s302d
              (
                  job_no                   -- ジョブNo
                , record_seq                -- 明細番号
                , record_data               -- 明細データ
                , user_alpha1               -- ユーザ英字１
                , user_alpha2               -- ユーザ英字２
                , user_alpha3               -- ユーザ英字３
                , user_num1                 -- ユーザ数字１
                , user_num2                 -- ユーザ数字２
                , user_num3                 -- ユーザ数字３
                , user_date                 -- ユーザ日付
                , user_time                 -- ユーザ時間
                , lock_date                 -- タイムスタンプ日付
                , lock_time                 -- タイムスタンプ時刻
                , insert_dtm                -- データ登録日時
                , insert_program            -- データ登録元プログラム
                , insert_id                 -- データ登録元リソース
                , update_dtm                -- データ更新日時
                , update_program            -- データ更新元プログラム
                , update_id                 -- データ更新元リソース
              )
            VALUES
              (
                  p_s302d.job_no            -- プロセスID
                , p_s302d.record_seq        -- 明細番号
                , p_s302d.record_data       -- 明細データ
                , p_s302d.user_alpha1       -- ユーザ英字１
                , p_s302d.user_alpha2       -- ユーザ英字２
                , p_s302d.user_alpha3       -- ユーザ英字３
                , p_s302d.user_num1         -- ユーザ数字１
                , p_s302d.user_num2         -- ユーザ数字２
                , p_s302d.user_num3         -- ユーザ数字３
                , p_s302d.user_date         -- ユーザ日付
                , p_s302d.user_time         -- ユーザ時間
                , p_s302d.lock_date         -- タイムスタンプ日付
                , p_s302d.lock_time         -- タイムスタンプ時刻
                , p_s302d.insert_dtm        -- データ登録日時
                , p_s302d.insert_program    -- データ登録元プログラム
                , p_s302d.insert_id         -- データ登録元リソース
                , p_s302d.update_dtm        -- データ更新日時
                , p_s302d.update_program    -- データ更新元プログラム
                , p_s302d.update_id         -- データ更新元リソース
              );
        --END;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          -- インサート時のエラーログを出力
          g_buffer := '受入実績受信ワークへの追加でエラー発生。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '送受信管理No: ' || p_s302d.job_no;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '明細番号: ' || p_s302d.record_seq;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          RAISE;
    END pr_add_s302d;

    /*******************************************************************************
      タイプ : プロシジャ
      機能   : [受入実績IF] に追加
      概要   : [受入実績IF] に１レコード追加する。
      名前   : pr_add_s501d
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_s501d : IN  [ワーク] レコード
    *******************************************************************************/
    PROCEDURE pr_add_s501d(
          p_s501d           IN  c_s501d%ROWTYPE
        )
      IS
        v_save_active_proc  CHAR(30);   -- 退避実行中プロシージャ名
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        g_active_proc := 'pr_add_s501d';
        -- [ワーク] に１レコード追加
        --BEGIN
          INSERT
            INTO c_s501d
              (
                  JOB_NO                                --  ジョブNo
                , FILE_NAME                             --  ファイル名
                , RECORD_SEQ                            --  明細番号
                , CCN                                   --  会社コード
                , VENDOR                                --  仕入先コード
                , VEN_LOC                               --  仕入先LOC
                , FACTORY_DIV                           --  仕入先工区
                , RECV                                  --  受入
                , SHIP_LOC                              --  出荷場
                , ITEM                                  --  品番
                , REVISION                              --  版数
                , EFFBEG_DATE                           --  適用開始日
                , UKEJIS_COL01                          --  データ識別
                , UKEJIS_COL02                          --  発注区分
                , UKEJIS_COL03                          --  かんＳＥＬＦ　ＡＤＲ
                , UKEJIS_COL04                          --  工場コード
                , UKEJIS_COL05                          --  仕入先
                , UKEJIS_COL06                          --  仕入先工区
                , UKEJIS_COL07                          --  受入
                , UKEJIS_COL08                          --  出荷場
                , UKEJIS_COL09                          --  納入先
                , UKEJIS_COL10                          --  納入先工区
                , UKEJIS_COL11                          --  支給先
                , UKEJIS_COL12                          --  支給先工区
                , UKEJIS_COL13                          --  支給元
                , UKEJIS_COL14                          --  チケットカード＃
                , UKEJIS_COL15                          --  背番号
                , UKEJIS_COL16                          --  品番
                , UKEJIS_COL17                          --  収容数
                , UKEJIS_COL18                          --  発注納番
                , UKEJIS_COL19                          --  頁Ｎｏ
                , UKEJIS_COL20                          --  行Ｎｏ
                , UKEJIS_COL21                          --  納入日
                , UKEJIS_COL22                          --  納入便
                , UKEJIS_COL23                          --  発注日
                , UKEJIS_COL24                          --  発注便
                , UKEJIS_COL25                          --  受入日
                , UKEJIS_COL26                          --  中継地納入日
                , UKEJIS_COL27                          --  中継地納入便
                , UKEJIS_COL28                          --  箱数
                , UKEJIS_COL29                          --  納入数
                , UKEJIS_COL30                          --  分納回数
                , UKEJIS_COL31                          --  箱種
                , UKEJIS_COL32                          --  箱容積
                , UKEJIS_COL33                          --  打切フラグ
                , UKEJIS_COL34                          --  打切残数
                , UKEJIS_COL35                          --  受付Ｎｏ
                , UKEJIS_COL36                          --  需給区分（TMC標準帳票フラグ）
                , UKEJIS_COL37                          --  TMC支給先
                , UKEJIS_COL38                          --  TMC支給先工区
                , UKEJIS_COL39                          --  TMC支給元1
                , UKEJIS_COL40                          --  TMC支給元1工区
                , UKEJIS_COL41                          --  TMC支給元2
                , UKEJIS_COL42                          --  TMC支給元2工区
                , UKEJIS_COL43                          --  TMC仕入先
                , UKEJIS_COL44                          --  TMC仕入先工区
                , UKEJIS_COL45                          --  TMC受入
                , UKEJIS_COL46                          --  TMC出荷場
                , UKEJIS_COL47                          --  TMC背番号
                , UKEJIS_COL48                          --  TMC品番
                , PUR_CCN                               --  購買CCN
                , PO_NUM                                --  購買オーダ
                , PO_LINE                               --  購買ライン
                , PO_DEL_NUM                            --  納入ライン
                , DELV_NUM                              --  納入便
                , BUDGET_GROUP                          --  予算単位
                , BUDGET_GROUP_SHORT                    --  予算単位略名
                , FREE_SPACE                            --  あき
                , USER_ALPHA1                           --  ユーザ英字１
                , USER_ALPHA2                           --  ユーザ英字２
                , USER_ALPHA3                           --  ユーザ英字３
                , USER_NUM1                             --  ユーザ数字１
                , USER_NUM2                             --  ユーザ数字２
                , USER_NUM3                             --  ユーザ数字３
                , USER_DATE                             --  ユーザ日付
                , USER_TIME                             --  ユーザ時間
                , LOCK_DATE                             --  タイムスタンプ日付
                , LOCK_TIME                             --  タイムスタンプ時刻
                , INSERT_DTM                            --  データ登録日時
                , INSERT_PROGRAM                        --  データ登録元プログラム
                , INSERT_ID                             --  データ登録元リソース
                , UPDATE_DTM                            --  データ更新日時
                , UPDATE_PROGRAM                        --  データ更新元プログラム
                , UPDATE_ID                             --  データ更新元リソース
              )
            VALUES
              (
                  p_s501d.job_no                        --  プロセスID
                , p_s501d.file_name                     --  ファイル名
                , p_s501d.record_seq                    --  明細番号
                , p_s501d.CCN                           --  会社コード
                , p_s501d.VENDOR                        --  仕入先コード
                , p_s501d.VEN_LOC                       --  仕入先LOC
                , p_s501d.FACTORY_DIV                   --  仕入先工区
                , p_s501d.RECV                          --  受入
                , p_s501d.SHIP_LOC                      --  出荷場
                , p_s501d.ITEM                          --  品番
                , p_s501d.REVISION                      --  版数
                , p_s501d.EFFBEG_DATE                   --  適用開始日
                , p_s501d.UKEJIS_COL01                  --  データ識別                    英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL02                  --  発注区分                      数字              VARCHAR2(1)
                , p_s501d.UKEJIS_COL03                  --  かんＳＥＬＦ　ＡＤＲ          数字              NUMBER(5)
                , p_s501d.UKEJIS_COL04                  --  工場コード                    英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL05                  --  仕入先                        英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL06                  --  仕入先工区                    英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL07                  --  受入                          英数字            VARCHAR2(2)
                , p_s501d.UKEJIS_COL08                  --  出荷場                        英数字            VARCHAR2(3)
                , p_s501d.UKEJIS_COL09                  --  納入先                        英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL10                  --  納入先工区                    英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL11                  --  支給先                        英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL12                  --  支給先工区                    英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL13                  --  支給元                        英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL14                  --  チケットカード＃              英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL15                  --  背番号                        英数字            VARCHAR2(4)
                , p_s501d.UKEJIS_COL16                  --  品番                          英数字            VARCHAR2(20)
                , p_s501d.UKEJIS_COL17                  --  収容数                        数字              NUMBER(5)
                , p_s501d.UKEJIS_COL18                  --  発注納番                      英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL19                  --  頁Ｎｏ                        数字              NUMBER(2)
                , p_s501d.UKEJIS_COL20                  --  行Ｎｏ                        数字              NUMBER(2)
                , p_s501d.UKEJIS_COL21                  --  納入日                        数字              DATE
                , p_s501d.UKEJIS_COL22                  --  納入便                        数字              VARCHAR2(10)
                , p_s501d.UKEJIS_COL23                  --  発注日                        数字              DATE
                , p_s501d.UKEJIS_COL24                  --  発注便                        数字              VARCHAR2(30)
                , p_s501d.UKEJIS_COL25                  --  受入日                        数字              DATE
                , p_s501d.UKEJIS_COL26                  --  中継地納入日                  数字              DATE
                , p_s501d.UKEJIS_COL27                  --  中継地納入便                  数字              NUMBER(2)
                , p_s501d.UKEJIS_COL28                  --  箱数                          数字              NUMBER(3)
                , p_s501d.UKEJIS_COL29                  --  納入数                        数字              NUMBER(6)
                , p_s501d.UKEJIS_COL30                  --  分納回数                      数字              NUMBER(1)
                , p_s501d.UKEJIS_COL31                  --  箱種                          英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL32                  --  箱容積                        数字              NUMBER(5)
                , p_s501d.UKEJIS_COL33                  --  打切フラグ                    数字              NUMBER(30)
                , p_s501d.UKEJIS_COL34                  --  打切残数                      数字              NUMBER(20)
                , p_s501d.UKEJIS_COL35                  --  受付Ｎｏ                      数字              NUMBER(5)
                , p_s501d.UKEJIS_COL36                  --  需給区分（TMC標準帳票フラグ） 英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL37                  --  TMC支給先                     英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL38                  --  TMC支給先工区                 英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL39                  --  TMC支給元1                    英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL40                  --  TMC支給元1工区                英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL41                  --  TMC支給元2                    英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL42                  --  TMC支給元2工区                英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL43                  --  TMC仕入先                     英数字            VARCHAR2(5)
                , p_s501d.UKEJIS_COL44                  --  TMC仕入先工区                 英数字            VARCHAR2(1)
                , p_s501d.UKEJIS_COL45                  --  TMC受入                       英数字            VARCHAR2(2)
                , p_s501d.UKEJIS_COL46                  --  TMC出荷場                     英数字            VARCHAR2(3)
                , p_s501d.UKEJIS_COL47                  --  TMC背番号                     英数字            VARCHAR2(4)
                , p_s501d.UKEJIS_COL48                  --  TMC品番                       英数字            VARCHAR2(12)
                , nvl(p_s501d.PUR_CCN,            ' ')  --  購買CCN                       英数字            VARCHAR2(6)
                , nvl(p_s501d.PO_NUM,             ' ')  --  購買オーダ                    英数字            VARCHAR2(20)
                , nvl(p_s501d.PO_LINE,            ' ')  --  購買ライン                    英数字            VARCHAR2(4)
                , nvl(p_s501d.PO_DEL_NUM,         ' ')  --  納入ライン                    英数字            VARCHAR2(3)
                , nvl(p_s501d.DELV_NUM,           ' ')  --  納入便                        英数字            VARCHAR2(3)
                , nvl(p_s501d.BUDGET_GROUP,       ' ')  --  予算単位                      英数字            VARCHAR2(8)
                , nvl(p_s501d.BUDGET_GROUP_SHORT, ' ')  --  予算単位略名                  英数字            VARCHAR2(4)
                , nvl(p_s501d.FREE_SPACE,         ' ')  --  あき                          英数字            VARCHAR2(13)
                , p_s501d.USER_ALPHA1                   --  ユーザ英字１
                , p_s501d.USER_ALPHA2                   --  ユーザ英字２
                , p_s501d.USER_ALPHA3                   --  ユーザ英字３
                , p_s501d.USER_NUM1                     --  ユーザ数字１
                , p_s501d.USER_NUM2                     --  ユーザ数字２
                , p_s501d.USER_NUM3                     --  ユーザ数字３
                , p_s501d.USER_DATE                     --  ユーザ日付
                , p_s501d.USER_TIME                     --  ユーザ時間
                , p_s501d.LOCK_DATE                     --  タイムスタンプ日付
                , p_s501d.LOCK_TIME                     --  タイムスタンプ時刻
                , p_s501d.INSERT_DTM                    --  データ登録日時
                , p_s501d.INSERT_PROGRAM                --  データ登録元プログラム
                , p_s501d.INSERT_ID                     --  データ登録元リソース
                , p_s501d.UPDATE_DTM                    --  データ更新日時
                , p_s501d.UPDATE_PROGRAM                --  データ更新元プログラム
                , p_s501d.UPDATE_ID                     --  データ更新元リソース
              );
        --END;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          g_buffer := '受入実績受信ワークへの追加でエラー発生。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '送受信管理No: ' || p_s501d.job_no;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := 'ファイル名: ' || p_s501d.file_name;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '明細番号: ' || p_s501d.record_seq;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          RAISE;
    END pr_add_s501d;

  
    /*******************************************************************************
      タイプ : ファンクション
      機能   : TOPICS送受信JOB実行履歴登録
      概要   : TOPICS送受信JOB実行履歴に登録します。
      名前   : pr_insert_job_history
      戻り値 : なし
      ------------------------------------------------------------------------------
      パラメタ一覧
        p_job_no            : IN  送受信管理No
        p_file_name         : IN  ファイル名
        p_import_directory  : IN  取込ディレクトリ
        p_import_file_name  : IN  取込ファイル名
        p_result_code       : IN  処理結果コード
        p_message_cd        : IN  処理結果詳細コード
        p_total_count       : IN  合計行数
        p_success_count     : IN  正常行数
        p_error_count       : IN  異常行数
        p_user_id           : IN  ユーザID
        p_row_count         : OUT 書込み行数
    *******************************************************************************/
    PROCEDURE pr_insert_job_history(
          p_job_no            IN  VARCHAR2
        , p_file_name         IN  VARCHAR2
        , p_result_code       IN  NUMBER
        , p_total_count       IN  NUMBER
        , p_success_count     IN  NUMBER
        , p_error_count       IN  NUMBER
        , p_user_id           IN  VARCHAR2
        , p_row_count         OUT NUMBER
      )
      IS
        v_save_active_proc  CHAR(30);   -- 退避実行中プロシージャ名
      BEGIN
        -- 実行中プロシージャ名を退避、設定
        g_active_proc := 'pr_add_s501d';
        p_row_count := 0;
        --BEGIN
          insert
            into  C_S204D
              (
                      JOB_NO
                  ,   PROC_NAME
                  ,   FILE_NAME
                  ,   TRANSFER_DIV
                  ,   RESULT_CODE
                  ,   TOTAL_COUNT
                  ,   SUCCESS_COUNT
                  ,   ERROR_COUNT
                  ,   LOCK_DATE
                  ,   LOCK_TIME
                  ,   INSERT_DTM
                  ,   INSERT_PROGRAM
                  ,   INSERT_ID
                  ,   UPDATE_DTM
                  ,   UPDATE_PROGRAM
                  ,   UPDATE_ID
              )
            values
              (
                      p_job_no
                  ,   'TOPICS受信-1：ファイル取込'
                  ,   p_file_name
                  ,   '2'
                  ,   p_result_code
                  ,   p_total_count
                  ,   p_success_count
                  ,   p_error_count
                  ,   trunc(sysdate)
                  ,   to_char(sysdate, 'HH24MISS')
                  ,   to_char(sysdate,'yyyy/mm/dd hh24:mi:ss')
                  ,   c_program_name
                  ,   p_user_id
                  ,   to_char(sysdate,'yyyy/mm/dd hh24:mi:ss')
                  ,   c_program_name
                  ,   p_user_id
              );
        --END;
        p_row_count := SQL%ROWCOUNT;
        g_active_proc := v_save_active_proc;
        RETURN;
      EXCEPTION
        WHEN OTHERS THEN
          g_buffer := 'TOPICS送受信JOB実行履歴への追加でエラー発生。';
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := '送受信管理No: ' || p_job_no;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := 'ファイル名: ' || p_file_name;
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
          g_buffer := NVL(SUBSTR(SQLERRM(SQLCODE), 0, 1024), ' ');
          C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_messageid_syserr, g_buffer);
          g_active_proc := v_save_active_proc;
          RAISE;
    END pr_insert_job_history;

  /**************************************************************************************/

END C_S0601Q;
/
