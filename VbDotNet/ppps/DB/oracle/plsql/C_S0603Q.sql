CREATE OR REPLACE PACKAGE C_S0603Q AS
  /*******************************************************************************
    タイプ : パッケージ
    機能   : TOPICS受入実績取込
    概要   : TOPICS受入実績IFに登録された未処理データの入庫処理を行う。
    名前   : C_S0603Q
    履歴   :
      2018-04-11  FW)Kawai          V1.000  変更      TOPICS送受信実行履歴を登録しない（TOPICS送受信管理NOの関係箇所を削除）
　　　　　　　　　　　　　　　　　　　　　　　　　　　[TOPICS受入履歴]の受入処理結果コードがエラー（="正常終了"でない）レコードに対して、受入プロセスIDをブランク更新する（リランできるように）
  *******************************************************************************/
  -- 外部呼出し口
  PROCEDURE pr_make_s203d(
      p_user_id         IN  c_s203d.insert_id%TYPE
    , p_program_id      IN  c_s203d.insert_program%TYPE
    , p_ccn             IN  c_s203d.ccn%TYPE
    , p_proc_date       IN  c_s203d.recv_process_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  );

  PROCEDURE pr_make_v604d(
      p_ccn             IN  c_s203d.ccn%TYPE
    , p_process_id      IN  c_v604d.process_id%TYPE
    , p_user_id         IN  c_v604d.insert_id%TYPE
    , p_program_id      IN  c_v604d.insert_program%TYPE
    , p_proc_date       IN  c_v604d.user_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  );

  PROCEDURE pr_set_result(
      p_process_id      IN  c_s203d.recv_process_id%TYPE
    , p_user_id         IN  c_s203d.update_id%TYPE
    , p_program_id      IN  c_s203d.update_program%TYPE
    , p_ccn             IN  c_s203d.ccn%TYPE
    , p_proc_date       IN  c_s203d.recv_process_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  );

  PROCEDURE pr_reset_s203d(
      p_user_id         IN  c_s203d.update_id%TYPE
    , p_program_id      IN  c_s203d.update_program%TYPE
    , p_ccn             IN  c_s203d.ccn%TYPE
    , p_proc_date       IN  c_s203d.recv_process_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  );

END C_S0603Q;
/


CREATE OR REPLACE PACKAGE BODY C_S0603Q AS
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT  VARCHAR2(8)   :=  'C_S0603Q';                       -- プログラムID
  c_log_ext                   CONSTANT  VARCHAR2(4)   :=  '.log';                           -- ログファイル拡張子
  c_res_code_ok               CONSTANT  NUMBER        :=  0;                                -- 処理結果コード：正常終了
  c_res_code_no_data          CONSTANT  NUMBER        :=  1;                                -- 処理結果コード：警告終了(対象データなし)
  c_res_code_warning          CONSTANT  NUMBER        :=  2;                                -- 処理結果コード：警告終了(一部エラーあり)
  c_res_code_error            CONSTANT  NUMBER        :=  100;                              -- 処理結果コード：異常終了
  c_message_ok                CONSTANT  VARCHAR2(5)   :=  'I0002';                          -- 処理結果メッセージ：正常終了
  c_message_no_data           CONSTANT  VARCHAR2(5)   :=  'W0003';                          -- 処理結果メッセージ：警告終了(対象データなし)
  c_messageid_start           CONSTANT  VARCHAR2(5)   :=  'X001I';                          -- 処理開始
  c_messageid_normal_end      CONSTANT  VARCHAR2(5)   :=  'X002I';                          -- 正常終了
  c_messageid_abort_end       CONSTANT  VARCHAR2(5)   :=  'X009E';                          -- プログラム終了(異常)
  c_messageid_syserr          CONSTANT  VARCHAR2(5)   :=  'X999E';                          -- システムエラー
  c_messageid_freemsg         CONSTANT  VARCHAR2(5)   :=  'X000I';                          -- フリーメッセージ用
  c_message_e0324             CONSTANT  VARCHAR2(5)   :=  'E0324';                          -- 処理結果メッセージ：異常終了(TOPICS受入履歴作成)
  c_message_e0325             CONSTANT  VARCHAR2(5)   :=  'E0325';                          -- 処理結果メッセージ：異常終了(TOPICS受入実績取込)
  c_message_e0326             CONSTANT  VARCHAR2(5)   :=  'E0326';                          -- 処理結果メッセージ：異常終了(TOPICS受入履歴更新)
  c_message_e0327             CONSTANT  VARCHAR2(5)   :=  'E0327';                          -- 処理結果メッセージ：警告終了(Bus＆Taskで一部エラーあり)
  c_message_e0342             CONSTANT  VARCHAR2(5)   :=  'E0342';                          -- 処理結果メッセージ：異常終了(バッチ入庫、出庫、移動)
  c_glovia_null_string        CONSTANT  VARCHAR2(1)   :=  ' ';                              -- 空値（Glovia.com仕様）
  c_glovia_null_number        CONSTANT  NUMBER        :=  0.0;                              -- 空値（Glovia.com仕様）
  c_glovia_yes                CONSTANT  VARCHAR2(1)   :=  'Y';                              -- YES（Glovia.com仕様）
  c_num_type_receipt_hwo      CONSTANT  VARCHAR2(30)  :=  'RECEIPT_HWO';                    -- 番号種別：手書注文受入
  c_proc_type_receipt         CONSTANT  VARCHAR2(30)  :=  'RECEIPT';                        -- 処理種別：受入
  c_reason_receipt_hwd        CONSTANT  VARCHAR2(4)   :=  'A101';                           -- 理由：手書受入(直材)
  c_in_out_code_input         CONSTANT  NUMBER(2,0)   :=  1;                                -- 入出庫コード：入庫
  c_transfer_div_receive      CONSTANT  VARCHAR2(1)   :=  '2';                              -- 送受信区分：受信
  c_file_name_unset           CONSTANT  VARCHAR2(50)  :=  '-';                              -- ファイル名：未設定
  c_proc_name_receive         CONSTANT  VARCHAR2(50)  :=  'TOPICS受信-2：受入処理(準備)';   -- 処理名：TOPICS受信-2：受入処理(準備)
  c_proc_name_execute         CONSTANT  VARCHAR2(50)  :=  'TOPICS受信-3：受入処理(実行)';   -- 処理名：TOPICS受信-3：受入処理(実行)
  c_proc_name_result          CONSTANT  VARCHAR2(50)  :=  'TOPICS受信-4：受入処理(結果)';   -- 処理名：TOPICS受信-4：受入処理(結果)
  c_result_code_ok            CONSTANT  VARCHAR2(6)   :=  '0';                              -- 処理結果コード(実行履歴)：正常終了
  c_result_code_no_data       CONSTANT  VARCHAR2(6)   :=  '1';                              -- 処理結果コード(実行履歴)：警告終了(対象データなし)
  c_result_code_warning       CONSTANT  VARCHAR2(6)   :=  '2';                              -- 処理結果コード(実行履歴)：警告終了(一部エラーあり)
  c_result_code_error         CONSTANT  VARCHAR2(6)   :=  '100';                            -- 処理結果コード(実行履歴)：異常終了
  c_log_null_value_str        CONSTANT  VARCHAR2(6)   := '(NULL)';
  c_dlmt                      CONSTANT  CHAR(1)       := '/';                               -- パス区切り文字
  c_tkif_max_cnt              CONSTANT  NUMBER        :=  9999;                             -- tkif作成時の限界件数

  ----------------------------
  -- グローバル変数定義
  ----------------------------
  g_active_proc               CHAR(30);                           -- 実行中プロシジャ名
  g_active_proc_backup        CHAR(30);                           -- 実行前のプロシジャ名
  g_error_message             VARCHAR2(2048);                     -- エラーメッセージ
  g_error_code                NUMBER(5);                          -- エラーコード
  g_buffer                    VARCHAR2(1024);                     -- 作業領域
  g_log_file_name             VARCHAR2(256);                      -- ログファイル名
  g_execute_datetime          VARCHAR2(14);                       -- 実行日時
  g_is_created_logfile        BOOLEAN                 := FALSE;   -- ファイル生成済み
  g_job_no                    c_s203d.job_no%TYPE;                -- ジョブ番号
  g_ccn                       c_s203d.ccn%TYPE;                   -- 会社コード

  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  -- ログファイル作成
  PROCEDURE pr_create_logfile(
      p_ccn               IN  c_s203d.ccn%TYPE
  );

  -- ログファイル存在確認
  PROCEDURE pr_existslog(
      p_ccn               IN  VARCHAR2
    , p_detail_log_dir    IN  VARCHAR2
    , p_filename          IN  VARCHAR2
    , p_result            OUT BOOLEAN
  );

/*
  -- 実行履歴登録
  PROCEDURE pr_create_job_history(
      p_job_no            IN  c_s204d.job_no%TYPE
    , p_proc_name         IN  c_s204d.proc_name%TYPE
    , p_user_id           IN  c_s204d.insert_id%TYPE
    , p_program_id        IN  c_s204d.insert_program%TYPE
    , p_res_code          IN  c_s204d.result_code%TYPE
    , p_total_count       IN  c_s204d.total_count%TYPE
    , p_success_count     IN  c_s204d.success_count%TYPE
    , p_error_count       IN  c_s204d.error_count%TYPE
  );
*/

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : TOPICS受入履歴作成
    概要   : TOPICSから取り込んだ[TOPICS受入実績IF]から[TOPICS受入履歴]を生成する。
    名前   : pr_make_s203d
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_user_id     : IN  ユーザID
      p_program_id  : IN  プログラムID
      p_ccn         : IN  会社コード
      p_proc_date   : IN  処理日時
      p_message     : OUT 処理結果メッセージ
                        （I0002: 正常終了、W0003: データなし、E0324: 異常終了）
      p_res_code    : OUT 処理結果コード
                        （0: 正常終了、1: データなし、100: 異常終了）
  *******************************************************************************/
  PROCEDURE pr_make_s203d(
      p_user_id           IN  c_s203d.insert_id%TYPE
    , p_program_id        IN  c_s203d.insert_program%TYPE
    , p_ccn               IN  c_s203d.ccn%TYPE
    , p_proc_date         IN  c_s203d.recv_process_date%TYPE
    , p_message           OUT VARCHAR2
    , p_res_code          OUT VARCHAR2
  )
  IS
    CURSOR cu_s501d IS
      SELECT
                  s501.job_no             as job_no             -- [TOPICS受入実績IF]TOPICS送受信管理NO
                , s501.file_name          as file_name          -- [TOPICS受入実績IF]ファイル名
                , s501.record_seq         as record_seq         -- [TOPICS受入実績IF]明細番号
                , s501.ccn                as ccn                -- [TOPICS受入実績IF]会社コード
                , x113.mas_loc            as mas_loc            -- [予算単位マスタ]マスタLOC
                , x113.recv_loc           as location           -- [予算単位マスタ]受入ロケーション
                , x113.recv_bin           as bin                -- [予算単位マスタ]受入棚
                , s101.budget_group       as budget_group       -- [手配マスタ]予算単位
                , s501.recv               as recv               -- [TOPICS受入実績IF]受入
                , s501.item               as item               -- [TOPICS受入実績IF]品番
                , s501.revision           as revision           -- [TOPICS受入実績IF]版数
                , s501.vendor             as vendor             -- [TOPICS受入実績IF]仕入先
                , s501.ven_loc            as ven_loc            -- [TOPICS受入実績IF]仕入先LOC
                , itmccn.pur_loc          as pur_loc            -- [品目マスタ]購買LOC
                , s501.ukejis_col25       as posting_date       -- [TOPICS受入実績IF]受入日
                , s501.ukejis_col29       as buy_qty            -- [TOPICS受入実績IF]納入数
                , itmccn.buy_um           as buy_um             -- [品目マスタ]購買単位
                , itmccn.stock_um         as stock_um           -- [品目マスタ]在庫単位
                , s501.ukejis_col18       as peve_order_num     -- [TOPICS受入実績IF]発注納番
                , s501.pur_ccn            as pur_ccn            -- [TOPICS受入実績IF]購買CCN
                , s501.po_num             as po_num             -- [TOPICS受入実績IF]購買オーダ
                , s501.po_line            as po_line            -- [TOPICS受入実績IF]購買ライン
                , s501.po_del_num         as po_del_num         -- [TOPICS受入実績IF]納入ライン
                , s501.delv_num           as delv_num           -- [TOPICS受入実績IF]納入便
      FROM        c_s501d s501                                  -- [TOPICS受入実績IF]
      -- 結合条件
      INNER JOIN  c_s101d s101                                  -- [手配マスタ]
        ON        s501.ccn          = s101.ccn
              AND s501.vendor       = s101.vendor
              AND s501.ven_loc      = s101.ven_loc
              AND s501.factory_div  = s101.factory_div
              AND s501.recv         = s101.recv
              AND s501.ship_loc     = s101.ship_loc
              AND s501.item         = s101.item
              AND s501.revision     = s101.revision
              AND s501.ukejis_col25 BETWEEN s101.effbeg_date AND s101.effend_date
      INNER JOIN  item_ccn itmccn                               -- [品目マスタ]
        ON        s501.ccn          = itmccn.ccn
              AND s501.item         = itmccn.item
              AND s501.revision     = itmccn.revision
      INNER JOIN  c_x113d x113                                  -- [予算単位マスタ]
        ON        s101.ccn          = x113.ccn
              AND s101.budget_group = x113.budget_group
      -- 検索条件
      WHERE
            NOT EXISTS (
                          SELECT    1
                          FROM      c_s203d s203d
                          WHERE     s203d.job_no      = s501.job_no
                                AND s203d.file_name   = s501.file_name
                                AND s203d.record_seq  = s501.record_seq
            )
      -- ソート順
      ORDER BY
                  s501.job_no
                , s501.file_name
                , s501.record_seq
    ;

    v_job_no          c_s501d.job_no%TYPE;            -- ジョブNo
    v_file_name       c_s501d.file_name%TYPE;         -- ファイル名
    v_record_seq      c_s501d.record_seq%TYPE;        -- 明細番号
    v_item            c_s501d.item%TYPE;              -- 品番
    v_revision        c_s501d.revision%TYPE;          -- 版数
    -- v_seq_num         c_s203d.recv_record_seq%TYPE;   -- 順序番号
    v_seq_num         c_s204d.success_count%TYPE;     -- 成功件数
    v_total_count     c_s204d.total_count%TYPE;       -- 総件数
    v_success_count   c_s204d.success_count%TYPE;     -- 成功件数
    v_error_count     c_s204d.error_count%TYPE;       -- 失敗件数
    v_result_code     c_s204d.result_code%TYPE;       -- 処理結果

  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc_backup  :=  g_active_proc;
    g_active_proc         :=  'pr_make_s203d';
    --g_job_no              :=  p_job_no;
    g_ccn                 :=  p_ccn;

    -- ログファイル作成
    --pr_create_logfile( p_ccn, p_job_no );
    pr_create_logfile( p_ccn );

    -- 開始ログを出力
    --BEGIN
      g_buffer := '【処理開始】TOPICS受入履歴作成';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer );
    --END;

    -- peve業務日付ログを出力
    --BEGIN
      g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD' );
      c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    --END;

    -- 入力引数ログを出力
    --BEGIN
      --g_buffer := '【パラメータ】送受信管理No     [' || NVL( p_job_no, c_log_null_value_str ) || ']';
      --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】ログインユーザ   [' || NVL( p_user_id, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】プログラムＩＤ   [' || NVL( p_program_id, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】会社コード       [' || NVL( p_ccn, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】処理日時         [' || NVL( TO_CHAR( p_proc_date, 'YYYY/MM/DD HH24:MI:SS' ), c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    --END;

    -- デフォールトの処理結果としてデータなしを設定
    p_message     := c_message_no_data;
    p_res_code    := c_res_code_no_data;
    v_result_code := c_result_code_no_data;

    -- 処理対象件数を取得
    SELECT      COUNT( 1 )
    INTO        v_total_count
    FROM        c_s501d s501
    INNER JOIN  c_s101d s101
      ON        s501.ccn          = s101.ccn
            AND s501.vendor       = s101.vendor
            AND s501.ven_loc      = s101.ven_loc
            AND s501.factory_div  = s101.factory_div
            AND s501.recv         = s101.recv
            AND s501.ship_loc     = s101.ship_loc
            AND s501.item         = s101.item
            AND s501.revision     = s101.revision
            AND s501.ukejis_col25 BETWEEN s101.effbeg_date AND s101.effend_date
    INNER JOIN  item_ccn itmccn
      ON        s501.ccn          = itmccn.ccn
            AND s501.item         = itmccn.item
            AND s501.revision     = itmccn.revision
    INNER JOIN c_x113d x113
      ON        s101.ccn          = x113.ccn
            AND s101.budget_group = x113.budget_group
    WHERE
          NOT EXISTS(
                      SELECT    1
                      FROM      c_s203d s203d
                      WHERE     s203d.job_no      = s501.job_no
                            AND s203d.file_name   = s501.file_name
                            AND s203d.record_seq  = s501.record_seq
          )
    ;

    -- 順序番号を初期化
    v_seq_num := 0;

    -- [TOPICS受入実績IF]から受入対象データを取得
    FOR rec IN cu_s501d LOOP

      -- ログ出力用にキー情報を退避
      v_job_no     := rec.job_no;
      v_file_name  := rec.file_name;
      v_record_seq := rec.record_seq;
      v_item       := rec.item;
      v_revision   := rec.revision;

      -- 順序番号を加算
      v_seq_num := v_seq_num + 1;

      -- [TOPICS受入履歴]へレコード追加
      -- 10000件目以降は処理しない
      INSERT
      INTO    c_s203d
              (
                  job_no                -- TOPICS送受信管理NO
                , file_name             -- ファイル名
                , record_seq            -- 明細番号
                , ccn                   -- 会社コード
                , mas_loc               -- マスタLOC
                , location              -- 受入ロケーション
                , bin                   -- 受入棚
                , budget_group          -- 予算単位
                , recv                  -- 受入
                , item                  -- 品番
                , revision              -- 版数
                , vendor                -- 仕入先
                , ven_loc               -- 仕入先LOC
                , pur_loc               -- 購買LOC
                , peve_order_num        -- 伝票番号
                , posting_date          -- 受入日
                , buy_qty               -- 購買数
                , buy_um                -- 購買単位
                , stock_um              -- 在庫単位
                , recv_process_date     -- 受入処理日付
                , recv_process_id       -- 受入プロセスID
                , recv_seq_no           -- 受入明細番号
                , recv_res_code         -- 受入処理結果コード
                , recv_no               -- 受入No
                , recv_job_no           -- ジョブNo
                , recv_record_seq       -- 順序番号
                , pur_ccn               -- 購買CCN
                , po_num                -- 購買オーダ
                , po_line               -- 購買ライン
                , po_del_num            -- 納入ライン
                , delv_num              -- 納入便
                , lock_date             -- タイムスタンプ日付
                , lock_time             -- タイムスタンプ時刻
                , insert_dtm            -- データ登録日時
                , insert_program        -- データ登録プログラム
                , insert_id             -- データ登録ID
                ,  update_dtm           -- データ更新日時
                , update_program        -- データ更新プログラム
                , update_id             -- データ更新ID
              )
      VALUES  (
                  rec.job_no
                , rec.file_name
                , rec.record_seq
                , rec.ccn
                , rec.mas_loc
                , rec.location
                , rec.bin
                , rec.budget_group
                , rec.recv
                , rec.item
                , rec.revision
                , rec.vendor
                , rec.ven_loc
                , rec.pur_loc
                , rec.peve_order_num
                , rec.posting_date
                , rec.buy_qty
                , rec.buy_um
                , rec.stock_um
                , NULL
                , c_glovia_null_string
                , c_glovia_null_number
                , c_glovia_null_string
                , c_glovia_null_string
                --, p_job_no
                , c_glovia_null_string
                , v_seq_num
                , rec.pur_ccn
                , rec.po_num
                , rec.po_line
                , rec.po_del_num
                , rec.delv_num
                , TRUNC( SYSDATE )
                , TO_CHAR( SYSDATE, 'HH24MISS' )
                , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
                , p_program_id
                , p_user_id
                , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
                , p_program_id
                , p_user_id
              );

    END LOOP;

    -- コミット
    COMMIT;

    IF v_seq_num > 0 THEN
      -- 正常終了を設定
      p_message     := c_message_ok;
      p_res_code    := c_res_code_ok;
      v_result_code := c_result_code_ok;
    END IF;

    -- 成功件数を設定
    v_success_count := v_seq_num;
    -- 失敗件数を設定
    v_error_count := v_total_count - v_seq_num;

/*
    -- 実行履歴(受入実績取込)を登録
    pr_create_job_history(
        p_job_no
      , c_proc_name_receive
      , p_user_id
      , p_program_id
      , v_result_code
      , v_total_count
      , v_success_count
      , v_error_count
    );
*/

    IF v_seq_num > 0 AND v_error_count = 0 THEN
        g_buffer := '【処理終了】TOPICS受入履歴作成 正常終了';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_normal_end, NULL );
    ELSIF v_error_count = 0 THEN
        g_buffer := '【処理終了】TOPICS受入履歴作成 警告終了（件数０件）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    ELSE
        g_buffer := '【処理終了】TOPICS受入履歴作成 警告終了（エラーあり）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    END IF;

    g_active_proc := g_active_proc_backup;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      -- エラー時はロールバック
      ROLLBACK;

      -- エラーログ出力
      g_buffer := 'TOPICS受入履歴作成でエラー発生';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := TO_CHAR( NVL( v_seq_num, 0 ) ) || '件目';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := 'ジョブNo：' ||  v_job_no;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := 'ファイル名：' ||  v_file_name;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '明細番号：' || TO_CHAR( v_record_seq );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '品番：' ||  v_item;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '版数：' ||  v_revision;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      -- 異常終了(TOPICS受入履歴作成)を設定
      p_message  := c_message_e0324;
      p_res_code := c_res_code_error;
      v_result_code := c_result_code_error;

      -- 成功件数を設定
      v_success_count := v_seq_num;
      -- 失敗件数を設定
      v_error_count := v_total_count - v_seq_num;

/*
      -- 実行履歴(受入実績取込)を登録
      pr_create_job_history(
          p_job_no
        , c_proc_name_receive
        , p_user_id
        , p_program_id
        , v_result_code
        , v_total_count
        , v_success_count
        , v_error_count
      );
*/

      g_buffer := '【処理終了】TOPICS受入履歴作成 異常終了（システムエラー）';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL );

      g_active_proc := g_active_proc_backup;
      RETURN;

  END pr_make_s203d;

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 入庫、出庫、移動TKIF（入庫）作成
    概要   : [TOPICS受入履歴]から[入庫、出庫、移動TKIF]を生成する。
    名前   : pr_make_v604d
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn         : IN  会社コード
      p_process_id  : IN  プロセスID
      p_user_id     : IN  ユーザID
      p_program_id  : IN  プログラムID
      p_proc_date   : IN  実行日
      p_message     : OUT 処理結果メッセージ
                        （I0002: 正常終了、W0003: データなし、E0324: 異常終了）
      p_res_code    : OUT 処理結果コード
                        （0: 正常終了、1: データなし、100: 異常終了）
  *******************************************************************************/
  PROCEDURE pr_make_v604d(
    p_ccn             IN  c_s203d.ccn%TYPE,
    p_process_id      IN  c_v604d.process_id%TYPE,
    p_user_id         IN  c_v604d.insert_id%TYPE,
    p_program_id      IN  c_v604d.insert_program%TYPE,
    p_proc_date       IN  c_v604d.user_date%TYPE,
    p_message         OUT VARCHAR2,
    p_res_code        OUT VARCHAR2
  )
  IS
    -- 自律型トランザクションを定義
    PRAGMA AUTONOMOUS_TRANSACTION;

    -- [TOPICS受入履歴]から受入対象データを抽出するカーソル
    CURSOR cu_s203d IS
      SELECT
                        s203.job_no                                                                             AS job_no
                      , s203.file_name                                                                          AS file_name
                      , s203.record_seq                                                                         AS record_seq
                      , s203.ccn                                                                                AS ccn
                      , s203.mas_loc                                                                            AS mas_loc
                      , s203.item                                                                               AS item
                      , s203.revision                                                                           AS revision
                      , s203.location                                                                           AS location
                      , s203.bin                                                                                AS bin
                      , s203.budget_group                                                                       AS budget_group
                      , s203.posting_date                                                                       AS posting_date
                      , s203.stock_um                                                                           AS stock_um
                      , ABS( s203.buy_qty ) * C_X9110Q.fn_get_um_scalar( s203.buy_um, s203.stock_um, -1 )       AS stock_qty
                      , s203.peve_order_num                                                                     AS peve_order_num
                      , s203.vendor                                                                             AS vendor
                      , s203.pur_loc                                                                            AS pur_loc
                      , s203.buy_um                                                                             AS buy_um
                      , s203.buy_qty                                                                            AS buy_qty
                      , NVL( ivpq.unit_price, 0 )                                                               AS buy_unit_price
                      , ABS( s203.buy_qty ) * NVL( ivpq.unit_price, 0 )                                         AS buy_amt
      FROM              c_s203d s203
      LEFT OUTER JOIN   iven_pq ivpq
        ON              ivpq.ccn              = s203.ccn
                    AND ivpq.item             = s203.item
                    AND ivpq.revision         = s203.revision
                    AND ivpq.vendor           = s203.vendor
                    AND ivpq.pur_loc          = s203.pur_loc
                    AND s203.posting_date BETWEEN ivpq.user_date AND ivpq.iven_pd_date
      WHERE             s203.recv_process_id  = c_glovia_null_string
      ORDER BY
                        s203.job_no
                      , s203.file_name
                      , s203.record_seq
    ;

    v_ret_code        NUMBER;
    v_peve_order_num  c_v604d.peve_order_num%TYPE;
    v_recv_no         c_v604d.recv_no%TYPE;
    v_seq             c_v604d.seq%TYPE;
    v_seq_num         NUMBER;
    v_rec_v604d       c_v604d%ROWTYPE;
    v_total_count     c_s204d.total_count%TYPE;      -- 総件数
    v_success_count   c_s204d.success_count%TYPE;    -- 成功件数
    v_error_count     c_s204d.error_count%TYPE;      -- 失敗件数
    v_result_code     c_s204d.result_code%TYPE;      -- 処理結果
    v_job_no          c_s203d.job_no%TYPE;           -- ジョブNo
    v_file_name       c_s203d.file_name%TYPE;        -- ファイル名
    v_record_seq      c_s203d.record_seq%TYPE;       -- 明細番号
    v_item            c_s203d.item%TYPE;             -- 品番
    v_revision        c_s203d.revision%TYPE;         -- 版数

  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc_backup  :=  g_active_proc;
    g_active_proc         := 'pr_make_v604d';
    --g_job_no              :=  p_job_no;
    g_ccn                 :=  p_ccn;

    -- ログファイル作成
    pr_create_logfile( p_ccn );

    -- 開始ログを出力
    --BEGIN
      g_buffer := '【処理開始】入庫、出庫、移動TKIF（入庫）作成';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer );
    --END;

    -- peve業務日付ログを出力
    --BEGIN
      g_buffer := '【起動日】' || TO_CHAR( SYSDATE, 'YYYY-MM-DD' );
      c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    --END;

    -- 入力引数ログを出力
    --BEGIN
      g_buffer := '【パラメータ】会社コード       [' || NVL( p_ccn, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      --g_buffer := '【パラメータ】送受信管理No     [' || NVL( p_job_no, c_log_null_value_str ) || ']';
      --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】プロセスＩＤ     [' || NVL( p_process_id, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】ログインユーザ   [' || NVL( p_user_id, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】プログラムＩＤ   [' || NVL( p_program_id, c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      g_buffer := '【パラメータ】処理日時         [' || NVL( TO_CHAR( p_proc_date, 'YYYY/MM/DD HH24:MI:SS' ), c_log_null_value_str ) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    --END;

    -- デフォールトの処理結果としてデータなしを設定
    p_message     := c_message_no_data;
    p_res_code    := c_res_code_no_data;
    v_result_code := c_result_code_no_data;

    -- 処理対象件数を取得
    SELECT            COUNT(1) AS total_count
    INTO              v_total_count
    FROM              c_s203d s203
    LEFT OUTER JOIN   iven_pq ivpq
      ON              ivpq.ccn              = s203.ccn
                  AND ivpq.item             = s203.item
                  AND ivpq.revision         = s203.revision
                  AND ivpq.vendor           = s203.vendor
                  AND ivpq.pur_loc          = s203.pur_loc
                  AND s203.posting_date BETWEEN ivpq.user_date AND ivpq.iven_pd_date
    WHERE             s203.recv_process_id  = c_glovia_null_string;

    -- 指定されたプロセスIDに一致する[入庫、出庫、移動TKIF]を削除
    DELETE
    FROM    c_v604d v
    WHERE   v.process_id = p_process_id;

    -- 順序番号を初期化
    v_seq_num := 0;

    -- [TOPICS受入履歴]から受入対象データを取得
    FOR rec IN cu_s203d LOOP

      -- ログ出力用にキー情報を退避
      v_job_no     := rec.job_no;
      v_file_name  := rec.file_name;
      v_record_seq := rec.record_seq;
      v_item       := rec.item;
      v_revision   := rec.revision;

      -- 順序番号を加算
      v_seq_num := v_seq_num + 1;
      v_seq := LPAD( TO_CHAR( v_seq_num ), 4, ' ' );

      -- 受入Noを採番
      c_x9122q.pr_get_recv_no(
          rec.ccn
        , rec.mas_loc
        , c_num_type_receipt_hwo
        , p_proc_date
        , v_ret_code
        , v_recv_no
        , p_user_id
        , p_program_id
      );
        
      IF v_ret_code <> 0 THEN
        -- 採番できなかった場合は異常終了
        GOTO abend_proc;
      END IF;

      -- [TOPICS受入履歴]から[入庫、出庫、移動TKIF]を生成
      INSERT INTO c_v604d
        (
            process_id              -- プロセスID
          , ccn                     -- 会社コード
          , mas_loc                 -- マスタLOC
          , seq                     -- 順序番号
          , proc_type               -- 処理種別
          , item                    -- 品目
          , revision                -- 版数
          , location                -- ロケーション
          , bin                     -- 棚
          , budget_group            -- 予算単位
          , posting_date            -- 処理日
          , reason                  -- 理由
          , in_out_code             -- 入出庫コード
          , stock_um                -- 在庫単位
          , stock_qty               -- 入出庫数
          , operator                -- 処理担当
          , peve_order_num          -- 伝票番号
          , note                    -- 備考
          , xfer_ccn                -- 移動先会社コード
          , xfer_mas_loc            -- 移動先マスタLOC
          , xfer_budget_group       -- 移動先予算単位
          , xfer_location           -- 移動先ロケーション
          , xfer_bin                -- 移動先棚
          , vendor                  -- 仕入先
          , pur_loc                 -- 購買LOC
          , buy_um                  -- 購買単位
          , buy_qty                 -- 購買数
          , buy_unit_price          -- 購買単価
          , buy_amt                 -- 購買金額
          , rec_iss_no              -- 入出庫No
          , recv_no                 -- 受入No
          , issue_report_flg        -- 出庫明細書対象フラグ
          , lot_no                  -- ロットNo
          , res_code                -- 処理結果コード
          , project_cd              -- プロジェクトコード
          , xfer_project_cd         -- 相手先プロジェクトコード
          , lock_date               -- タイムスタンプ日付
          , lock_time               -- タイムスタンプ時刻
          , insert_dtm              -- データ登録日時
          , insert_program          -- データ登録プログラム
          , insert_id               -- データ登録ID
          , update_dtm              -- データ更新日時
          , update_program          -- データ更新プログラム
          , update_id                -- データ更新ID
        )
      VALUES
        (
            p_process_id
          , rec.ccn
          , rec.mas_loc
          , v_seq
          , c_proc_type_receipt
          , rec.item
          , rec.revision
          , rec.location
          , rec.bin
          , rec.budget_group
          , rec.posting_date
          , c_reason_receipt_hwd
          , c_in_out_code_input
          , rec.stock_um
          , rec.stock_qty
          , p_user_id
          , rec.peve_order_num
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , rec.vendor
          , rec.pur_loc
          , rec.buy_um
          , rec.buy_qty
          , rec.buy_unit_price
          , rec.buy_amt
          , c_glovia_null_string
          , v_recv_no
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , c_glovia_null_string
          , TRUNC( SYSDATE )
          , TO_CHAR( SYSDATE, 'HH24MISS' )
          , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
          , p_program_id
          , p_user_id
          , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
          , p_program_id
          , p_user_id
        )
      ;

      -- [TOPICS受入履歴]の受入プロセスID更新
      UPDATE  c_s203d c
      SET     c.recv_process_date = p_proc_date
            , c.recv_process_id   = p_process_id
            , c.recv_seq_no       = v_seq
            , c.lock_date         = TRUNC( SYSDATE )
            , c.lock_time         = TO_CHAR( SYSDATE, 'HH24MISS' )
            , c.update_dtm        = TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
            , c.update_program    = p_program_id
            , c.update_id         = p_user_id
      WHERE   c.job_no            = rec.job_no
          AND c.file_name         = rec.file_name
          AND c.record_seq        = rec.record_seq
      ;

    -- 10000件目以降は処理しない
    EXIT WHEN v_seq_num = c_tkif_max_cnt;

    END LOOP;

    COMMIT;

    IF v_seq_num > 0 THEN
      -- 正常終了を設定
      p_message     := c_message_ok;
      p_res_code    := c_res_code_ok;
      v_result_code := c_result_code_ok;
    END IF;

    -- 成功件数を設定
    v_success_count := v_seq_num;
    -- 失敗件数を設定
    --v_error_count   := v_total_count - v_seq_num;
    IF v_total_count > c_tkif_max_cnt THEN
      v_error_count := c_tkif_max_cnt - v_seq_num;
    ELSE
      v_error_count := v_total_count - v_seq_num;
    END IF;

/*
    -- 実行履歴(受入処理実行)を登録
    pr_create_job_history(
        p_job_no
      , c_proc_name_execute
      , p_user_id
      , p_program_id
      , v_result_code
      , v_total_count
      , v_success_count
      , v_error_count
    );
*/

    IF v_seq_num > 0 AND v_error_count = 0 THEN
        g_buffer := '【処理終了】入庫、出庫、移動TKIF（入庫）作成 正常終了';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_normal_end, NULL );
    ELSIF v_error_count = 0 THEN
        g_buffer := '【処理終了】入庫、出庫、移動TKIF（入庫）作成 警告終了（件数０件）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    ELSE
        g_buffer := '【処理終了】入庫、出庫、移動TKIF（入庫）作成 警告終了（エラーあり）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    END IF;

    g_active_proc := g_active_proc_backup;
    RETURN;

    <<abend_proc>>
    ROLLBACK;

    -- エラーログ出力
    g_buffer := '入庫、出庫、移動TKIF（入庫）作成でエラー発生';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := '受入Noの採番に失敗しました。';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := TO_CHAR( v_seq_num ) || '件目';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := 'ジョブNo：' ||  v_job_no;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := 'ファイル名：' ||  v_file_name;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := '明細番号：' ||  TO_CHAR( v_record_seq );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := '品番：' ||  v_item;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    g_buffer := '版数：' ||  v_revision;
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

    -- 異常終了を設定
    p_message       := c_message_e0325;
    p_res_code      := c_res_code_error;
    v_result_code   := c_result_code_error;

    -- 成功件数を設定
    v_success_count := v_seq_num;

    -- 失敗件数を設定
    --v_error_count   := v_total_count - v_seq_num;
    IF v_total_count > c_tkif_max_cnt THEN
      v_error_count := c_tkif_max_cnt - v_seq_num;
    ELSE
      v_error_count := v_total_count - v_seq_num;
    END IF;

/*
    -- 実行履歴(受入処理実行)を登録
    pr_create_job_history(
        p_job_no
      , c_proc_name_execute
      , p_user_id
      , p_program_id
      , v_result_code
      , v_total_count
      , v_success_count
      , v_error_count
    );
*/

    g_buffer := '【処理終了】入庫、出庫、移動TKIF（入庫） 異常終了（システムエラー）';
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
    C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL );

    g_active_proc := g_active_proc_backup;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      g_error_message := SQLERRM;
      g_error_code := SQLCODE;
      ROLLBACK;

      -- エラーログ出力
      g_buffer := '入庫、出庫、移動TKIF（入庫）作成でエラー発生';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := TO_CHAR( NVL( v_seq_num, 0 ) ) || '件目';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := 'ジョブNo：' ||  v_job_no;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := 'ファイル名：' ||  v_file_name;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '明細番号：' ||  TO_CHAR( v_record_seq );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '品番：' ||  v_item;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '版数：' ||  v_revision;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      -- 異常終了を設定
      p_message     := c_message_e0325;
      p_res_code    := c_res_code_error;
      v_result_code := c_result_code_error;

      -- 成功件数を設定
      v_success_count := v_seq_num;
      -- 失敗件数を設定
      --v_error_count   := v_total_count - v_seq_num;
      IF v_total_count > c_tkif_max_cnt THEN
        v_error_count := c_tkif_max_cnt - v_seq_num;
      ELSE
        v_error_count := v_total_count - v_seq_num;
      END IF;

/*
      -- 実行履歴(受入処理実行)を登録
      pr_create_job_history(
          p_job_no
        , c_proc_name_execute
        , p_user_id
        , p_program_id
        , v_result_code
        , v_total_count
        , v_success_count
        , v_error_count
      );
*/

      g_buffer := '【処理終了】入庫、出庫、移動TKIF（入庫） 異常終了（システムエラー）';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL );

      g_active_proc := g_active_proc_backup;
      RETURN;

  END pr_make_v604d;

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : TOPICS受入履歴入庫結果更新
    概要   : 入庫、出庫、移動TKIFの処理結果コードを元に[TOPICS受入履歴]に
            処理結果コードを設定する。
    名前   : pr_set_result
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_process_id  : IN  プロセスID
      p_user_id     : IN  ユーザID
      p_program_id  : IN  プログラムID
      p_ccn         : IN  会社コード
      p_proc_date   : IN  実行日
      p_message     : OUT 処理結果メッセージ
                        （I0002: 正常終了、W0003: データなし、E0324: 異常終了）
      p_res_code    : OUT 処理結果コード
                        （0: 正常終了、1: データなし、100: 異常終了）
  *******************************************************************************/
  PROCEDURE pr_set_result(
      p_process_id      IN  c_s203d.recv_process_id%TYPE
    , p_user_id         IN  c_s203d.update_id%TYPE
    , p_program_id      IN  c_s203d.update_program%TYPE
    , p_ccn             IN  c_s203d.ccn%TYPE
    , p_proc_date       IN  c_s203d.recv_process_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  )
  IS
    -- [入庫、出庫、移動TKIF]から受入データを抽出するカーソル
    CURSOR cu_v604d IS
      SELECT
                    v604.process_id       AS process_id         -- [入庫、出庫、移動TKIF]プロセスID
                  , v604.seq              AS seq                -- [入庫、出庫、移動TKIF]順序番号
                  , v604.peve_order_num   AS peve_order_num     -- [入庫、出庫、移動TKIF]伝票番号
                  , v604.posting_date     AS posting_date       -- [入庫、出庫、移動TKIF]処理日
                  , v604.vendor           AS vendor             -- [入庫、出庫、移動TKIF]仕入先
                  , v604.budget_group     AS budget_group       -- [入庫、出庫、移動TKIF]予算単位
                  , v604.mas_loc          AS mas_loc            -- [入庫、出庫、移動TKIF]マスタLOC
                  , v604.location         AS location           -- [入庫、出庫、移動TKIF]ロケーション
                  , v604.bin              AS bin                -- [入庫、出庫、移動TKIF]棚
                  , v604.item             AS item               -- [入庫、出庫、移動TKIF]品番
                  , v604.revision         AS revision           -- [入庫、出庫、移動TKIF]版数
                  , v604.buy_qty          AS buy_qty            -- [入庫、出庫、移動TKIF]購買数
                  , v604.buy_um           AS buy_um             -- [入庫、出庫、移動TKIF]購買単位
                  , v604.res_code         AS res_code           -- [入庫、出庫、移動TKIF]処理結果コード
                  , x108.message          AS message            -- [メッセージマスタ]メッセージ
      FROM          c_v604d v604                                -- 入庫、出庫、移動TKIF
      INNER JOIN    c_x108d x108                                -- メッセージマスタ
        ON          v604.res_code = x108.message_cd
      WHERE         v604.process_id = p_process_id
      ORDER BY      v604.seq
    ;

    v_rec_cnt         NUMBER;
    v_total_count     c_s204d.total_count%TYPE;      -- 総件数
    v_success_count   c_s204d.success_count%TYPE;    -- 成功件数
    v_error_count     c_s204d.error_count%TYPE;      -- 失敗件数
    v_result_code     c_s204d.result_code%TYPE;      -- 処理結果
    v_recv_proc_id    c_s203d.recv_process_id%TYPE;  -- 受入プロセスID
    v_recv_seq_no     c_s203d.recv_seq_no%TYPE;      -- 受入明細番号

  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc_backup  :=  g_active_proc;
    g_active_proc         := 'pr_set_result';
    --g_job_no              :=  p_job_no;
    g_ccn                 :=  p_ccn;

    -- ログファイル作成
    --pr_create_logfile( p_ccn, p_job_no );
    pr_create_logfile( p_ccn );

    -- 開始ログを出力
    --BEGIN
      g_buffer := '【処理開始】TOPICS受入履歴入庫結果更新';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer );
    --END;

    -- peve業務日付ログを出力
    --BEGIN
      g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
      c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --END;

    -- 入力引数ログを出力
    --BEGIN
      --g_buffer := '【パラメータ】送受信管理No     [' || NVL(p_job_no, c_log_null_value_str) || ']';
      --C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】プロセスＩＤ     [' || NVL(p_process_id, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】ログインユーザ   [' || NVL(p_user_id, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】プログラムＩＤ   [' || NVL(p_program_id, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】会社コード       [' || NVL(p_ccn, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】処理日時         [' || NVL( TO_CHAR( p_proc_date, 'YYYY/MM/DD HH24:MI:SS' ), c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --END;

    -- デフォールトの処理結果としてデータなしを設定
    p_message     := c_message_no_data;
    p_res_code    := c_res_code_no_data;
    v_result_code := c_result_code_no_data;

    -- 処理対象件数を取得
    SELECT  COUNT(1) AS total_count
    INTO    v_total_count
    FROM    c_v604d v604
    WHERE   v604.process_id = p_process_id;

    -- レコード件数を初期化
    v_rec_cnt       := 0;
    v_success_count := 0;
    v_error_count   := 0;

    FOR rec IN cu_v604d LOOP

      -- ログ出力用にキー情報を退避
      v_recv_proc_id := rec.process_id;
      v_recv_seq_no  := rec.seq;

      -- レコード件数を加算
      v_rec_cnt := v_rec_cnt + 1;

      -- [TOPICS受入履歴]に処理結果コードを設定
      UPDATE    c_s203d c
      SET       recv_res_code       = rec.res_code
              , lock_date           = TRUNC(SYSDATE)
              , lock_time           = TO_CHAR(SYSDATE,'HH24MISS')
              , update_dtm          = TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
              , update_program      = p_program_id
              , update_id           = p_user_id
      WHERE     c.recv_process_id   = rec.process_id
            AND c.recv_seq_no       = rec.seq
      ;

      -- 成功件数、失敗件数を加算
      IF rec.res_code = c_message_ok THEN
        v_success_count := v_success_count + 1;
      ELSE
        v_error_count := v_error_count + 1;
        -- エラーデータをログに出力
        g_buffer := '【入庫処理エラー】';
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := 'プロセスID    ：' ||  rec.process_id;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '順序番号      ：' ||  rec.seq;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '伝票番号      ：' ||  rec.peve_order_num;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '処理日        ：' ||  TO_CHAR( rec.posting_date, 'YYYY/MM/DD' );
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '仕入先        ：' ||  rec.vendor;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '予算単位      ：' ||  rec.budget_group;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := 'マスタLOC     ：' ||  rec.mas_loc;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := 'ロケーション  ：' ||  rec.location;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '棚            ：' ||  rec.bin;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '品番          ：' ||  rec.item;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '版数          ：' ||  rec.revision;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '購買数        ：' ||  TO_CHAR( rec.buy_qty );
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '購買単位      ：' ||  rec.buy_um;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := '処理結果コード：' ||  rec.res_code;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
        g_buffer := 'メッセージ    ：' ||  rec.message;
        C_X9141Q.pr_writelog(c_program_name, g_active_proc, c_message_e0342, g_buffer);
      END IF;

    END LOOP;

    -- 入庫、出庫、移動TKIFから処理対象レコードを削除
    DELETE
    FROM    c_v604d
    WHERE   process_id = p_process_id;

    COMMIT;

    -- 処理結果を設定
    IF v_total_count > 0 THEN
      IF v_total_count = v_success_count THEN
        -- 正常終了
        p_res_code := c_res_code_ok;
        p_message := c_message_ok;
        v_result_code := c_result_code_ok;
      ELSE
        -- 警告終了(一部エラーあり)
        p_res_code := c_res_code_warning;
        p_message := c_message_e0327;
        v_result_code := c_result_code_warning;
      END IF;
    END IF;

/*
    -- 実行履歴(受入処理実行)を登録
    pr_create_job_history(
        p_job_no
      , c_proc_name_result
      , p_user_id
      , p_program_id
      , v_result_code
      , v_total_count
      , v_success_count
      , v_error_count
    );
*/

    IF v_success_count > 0 AND v_error_count = 0 THEN
        g_buffer := '【処理終了】TOPICS受入履歴入庫結果更新 正常終了';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_normal_end, NULL );
    ELSIF v_error_count = 0 THEN
        g_buffer := '【処理終了】TOPICS受入履歴入庫結果更新 警告終了（件数０件）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    ELSE
        g_buffer := '【処理終了】TOPICS受入履歴入庫結果更新 警告終了（エラーあり）';
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
        C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, NULL );
    END IF;

    g_active_proc := g_active_proc_backup;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      g_error_message := SQLERRM;
      g_error_code := SQLCODE;
      ROLLBACK;

      -- エラーログ出力
      g_buffer := 'TOPICS受入履歴入庫結果更新でエラー発生';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := TO_CHAR(v_rec_cnt) || '件目';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '受入プロセスID：' ||  v_recv_proc_id;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '受入明細番号：' ||  v_recv_seq_no;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      p_message  := c_message_e0326;
      p_res_code := c_res_code_error;
      v_result_code := c_result_code_error;

      -- 失敗件数を設定
      v_error_count := v_total_count - v_success_count;

/*
      -- 実行履歴(受入処理実行)を登録
      pr_create_job_history(
          p_job_no
        , c_proc_name_result
        , p_user_id
        , p_program_id
        , v_result_code
        , v_total_count
        , v_success_count
        , v_error_count
      );
*/

      g_buffer := '【処理終了】TOPICS受入履歴入庫結果更新 異常終了（システムエラー）';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL );

      g_active_proc := g_active_proc_backup;
      RETURN;

  END pr_set_result;

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : 実行履歴登録
    概要   : TOPICS受入実績の取込結果元に[TOPICS送受信実行履歴]に
            処理結果を設定する。
    名前   : pr_create_job_history
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_job_no        : IN  ジョブNo
      p_proc_name     : IN  処理名
      p_user_id       : IN  ユーザID
      p_program_id    : IN  プログラムID
      p_res_code      : IN  処理結果コード
                        （0: 正常終了、1: データなし、100: 異常終了）
      p_total_count   : IN  総件数
      p_success_count : IN  成功件数
      p_total_count   : IN  失敗件数
  *******************************************************************************/
  /*
  PROCEDURE pr_create_job_history(
    p_job_no            IN  c_s204d.job_no%TYPE,
    p_proc_name         IN  c_s204d.proc_name%TYPE,
    p_user_id           IN  c_s204d.insert_id%TYPE,
    p_program_id        IN  c_s204d.insert_program%TYPE,
    p_res_code          IN  c_s204d.result_code%TYPE,
    p_total_count       IN  c_s204d.total_count%TYPE,
    p_success_count     IN  c_s204d.success_count%TYPE,
    p_error_count       IN  c_s204d.error_count%TYPE)
  IS
  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc_backup  :=  g_active_proc;
    g_active_proc         := 'pr_create_job_history';

    -- 実行履歴レコードを追加
      INSERT INTO c_s204d
        (
            job_no                  -- ジョブNo
          , proc_name               -- 処理名
          , file_name               -- ファイル名
          , transfer_div            -- 受送信区分
          , result_code             -- 処理結果
          , total_count             -- 総件数
          , success_count           -- 成功件数
          , error_count             -- 失敗件数
          , lock_date               -- タイムスタンプ日付
          , lock_time               -- タイムスタンプ時刻
          , insert_dtm              -- データ登録日時
          , insert_program          -- データ登録プログラム
          , insert_id               -- データ登録ID
          , update_dtm              -- データ更新日時
          , update_program          -- データ更新プログラム
          , update_id               -- データ更新ID
        )
      VALUES
        (
            p_job_no
          , p_proc_name
          , c_file_name_unset
          , c_transfer_div_receive
          , p_res_code
          , p_total_count
          , p_success_count
          , p_error_count
          , TRUNC( SYSDATE )
          , TO_CHAR( SYSDATE, 'HH24MISS' )
          , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
          , p_program_id
          , p_user_id
          , TO_CHAR( SYSDATE, 'YYYY/MM/DD HH24:MI:SS' )
          , p_program_id
          , p_user_id
        );

    COMMIT;

    g_active_proc := g_active_proc_backup;
    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      g_error_message := SQLERRM;
      g_error_code := SQLCODE;
      ROLLBACK;

      -- エラーログ出力
      g_buffer := '実行履歴登録でエラー発生';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := 'ジョブNo：' ||  p_job_no;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '処理名：' ||  p_proc_name;
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_active_proc := g_active_proc_backup;
      RETURN;

  END pr_create_job_history;
  */

  /*******************************************************************************
    タイプ : プロシジャ
    機能   : ログファイル作成
    概要   : ログファイルを作成します。
    名前   : pr_create_logfile
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_ccn           : IN  会社コード
  *******************************************************************************/
  PROCEDURE pr_create_logfile(
      p_ccn               IN  c_s203d.ccn%TYPE
  )
  IS
      v_log_dir           VARCHAR2(512);            -- ログディレクトリ
      v_log_file_name     VARCHAR2(512);            -- ログファイル名
      v_result            BOOLEAN;                  -- ログ確認結果
  BEGIN
    if g_is_created_logfile = FALSE THEN

      g_execute_datetime := TO_CHAR( SYSDATE, 'YYYYMMDDHH24MISS' );

      SELECT    x107.characters_long1
      INTO      v_log_dir
      FROM      c_x107d x107
      WHERE     x107.ccn        = p_ccn
            AND x107.mas_loc    = 'ALL'
            AND x107.code_key1  = 'LOG_PATH';

      --if g_job_no IS NULL THEN
        --v_log_file_name :=  g_execute_datetime || '_' || c_program_name || c_log_ext;
      v_log_file_name :=  SUBSTR(g_execute_datetime,1,8) || '_' || c_program_name || c_log_ext;
      --else
      --  v_log_file_name := '20' || g_job_no || '00_' || c_program_name || c_log_ext;
      --end if;

      --pr_existslog( p_ccn, v_log_dir, v_log_file_name, v_result );

      --if v_result = FALSE THEN
      --  C_X9141Q.pr_createlog( p_ccn, v_log_dir, v_log_file_name );
      --end if;

      --C_X9141Q.pr_createlog( p_ccn, v_log_dir, v_log_file_name);
      C_X9141Q.pr_createlog( p_ccn, v_log_dir, v_log_file_name, 'A');
      g_is_created_logfile := TRUE;

    end if;
  END pr_create_logfile;

  /*******************************************************************************
    タイプ ： プロシジャ
    機能   ： ログファイルの確認
    概要   ： ログファイルにログを確認する
    名前   ： PR_EXISTSLOG
    ------------------------------------------------------------------------------
    パラメタ一覧
    p_ccn             ： ccn
    p_detil_log_dir   ： ログファイル名
    p_filename        ： ファイル名
    p_result          ： 結果（TRUE = ファイルあり / FALSE = ファイルなし）
  *******************************************************************************/
  PROCEDURE pr_existslog(
      p_ccn             IN  VARCHAR2
    , p_detail_log_dir  IN  VARCHAR2
    , p_filename        IN  VARCHAR2
    , p_result          OUT BOOLEAN
  )
  IS
      v_file_size   NUMBER;
      v_block_size  NUMBER;
      v_filedir     VARCHAR2(1024);
  BEGIN
    IF SUBSTR( p_detail_log_dir, LENGTH( p_detail_log_dir ), 1 ) = c_dlmt THEN
      v_filedir  := p_detail_log_dir || p_ccn;
    ELSE
      v_filedir  := p_detail_log_dir || c_dlmt || p_ccn;
    END IF;
    utl_file.FGETATTR( v_filedir, p_filename, p_result, v_file_size, v_block_size );
  END pr_existslog;


  /*******************************************************************************
    タイプ : プロシジャ
    機能   : [TOPICS受入履歴]のプロセスIDクリア
    概要   : [TOPICS受入履歴]のプロセスIDクリアする。
    名前   : pr_reset_s203d
    ------------------------------------------------------------------------------
    パラメタ一覧
      p_user_id     : IN  ユーザID
      p_program_id  : IN  プログラムID
      p_ccn         : IN  会社コード
      p_proc_date   : IN  実行日
      p_message     : OUT 処理結果メッセージ
                        （I0002: 正常終了、E0324: 異常終了）
      p_res_code    : OUT 処理結果コード
                        （0: 正常終了、100: 異常終了）
  *******************************************************************************/
  PROCEDURE pr_reset_s203d(
      p_user_id         IN  c_s203d.update_id%TYPE
    , p_program_id      IN  c_s203d.update_program%TYPE
    , p_ccn             IN  c_s203d.ccn%TYPE
    , p_proc_date       IN  c_s203d.recv_process_date%TYPE
    , p_message         OUT VARCHAR2
    , p_res_code        OUT VARCHAR2
  )
  IS

  BEGIN
    -- 実行中プロシジャ名を退避、設定
    g_active_proc_backup  :=  g_active_proc;
    g_active_proc         := 'pr_reset_s203d';

    -- ログファイル作成
    pr_create_logfile( p_ccn );

    -- 開始ログを出力
    --BEGIN
      g_buffer := '【処理開始】TOPICS受入履歴プロセスIDクリア';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_start, g_buffer );
    --END;

    -- peve業務日付ログを出力
    --BEGIN
      g_buffer := '【起動日】' || TO_CHAR(SYSDATE, 'YYYY-MM-DD');
      c_x9141q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --END;

    -- 入力引数ログを出力
    --BEGIN
      g_buffer := '【パラメータ】ログインユーザ   [' || NVL(p_user_id, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】プログラムＩＤ   [' || NVL(p_program_id, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】会社コード       [' || NVL(p_ccn, c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
      g_buffer := '【パラメータ】処理日時         [' || NVL( TO_CHAR( p_proc_date, 'YYYY/MM/DD HH24:MI:SS' ), c_log_null_value_str) || ']';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer);
    --END;

    -- デフォールトの処理結果としてデータなしを設定
    p_res_code    := c_res_code_error;
    p_message     := c_message_e0326;

    -- [TOPICS受入履歴]のエラーレコードの受入プロセスIDをブランクに更新（リランできるように）
    UPDATE    c_s203d c
    SET       recv_process_id     = c_glovia_null_string
            , lock_date           = TRUNC(SYSDATE)
            , lock_time           = TO_CHAR(SYSDATE,'HH24MISS')
            , update_dtm          = TO_CHAR(SYSDATE,'YYYY/MM/DD HH24:MI:SS')
            , update_program      = p_program_id
            , update_id           = p_user_id
    WHERE     c.recv_res_code    != c_message_ok
    ;

    COMMIT;

    -- 正常終了
    p_res_code := c_res_code_ok;
    p_message := c_message_ok;

    g_active_proc := g_active_proc_backup;

    RETURN;

  EXCEPTION
    WHEN OTHERS THEN
      g_error_message := SQLERRM;
      g_error_code := SQLCODE;
      ROLLBACK;

      -- エラーログ出力
      g_buffer := 'TOPICS受入履歴プロセスIDクリアでエラー発生';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_abort_end, g_buffer );

      g_buffer := '【処理終了】TOPICS受入履歴プロセスIDクリア 異常終了（システムエラー）';
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_freemsg, g_buffer );
      C_X9141Q.pr_writelog( c_program_name, g_active_proc, c_messageid_syserr, NULL );

      g_active_proc := g_active_proc_backup;
      RETURN;

  END pr_reset_s203d;

END C_S0603Q;
/
