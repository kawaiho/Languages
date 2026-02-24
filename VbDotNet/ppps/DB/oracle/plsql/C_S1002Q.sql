CREATE OR REPLACE PACKAGE C_S1002Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : TOPICS後工程発注実績取込バッチ
  概要   : TOPICS後工程納品書発行IFとTOPICS後工程かんばん発行IFから 
           処理結果が未処理または警告終了のデータを納品書単位で読込み
           それぞれTOPICS品書発行IFとTOPICSかんばん発行テーブルに追加する
           マスタ存在チェックで存在しない場合は処理結果を警告終了として
           次回の処理で再取込できるようにする。
  名前   : C_S1002Q
  履歴   :
    2018-02-21  FJ)M.HATTORI      新規作成  V1.000
    2018-04-13  FJ)M.HATTORI      更新      V1.001
        ・TOPICS受信ファイルのIF項目(前工程発行区分)追加対応
*******************************************************************************/

  -- TOPICS後工程発注実績取込バッチ(コミットあり)
  PROCEDURE pr_s1002q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
  );


  -- TOPICS後工程発注実績取込バッチ(コミットなし)
  PROCEDURE pr_s1002q_sub_main(
        p_job_code               IN  VARCHAR2                   -- ジョブコード
      , p_batch_date             IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
      , p_log_directory          IN  VARCHAR2                   -- ログディレクトリ
      , p_user_id                IN  VARCHAR2                   -- ユーザID
      , p_ccn                    IN  VARCHAR2                   -- 会社コード
      , p_out_message_cd         OUT VARCHAR2                   -- メッセージコード
      , p_out_result             OUT VARCHAR2                   -- 処理結果コード
  );

END C_S1002Q;
/


CREATE OR REPLACE PACKAGE BODY C_S1002Q AS

  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name              CONSTANT VARCHAR2(8)   := 'C_S1002Q';             -- PG名称

  /** PACKAGEに記述したプロシージャ名を設定する **/
  c_call_procedure_name       CONSTANT VARCHAR2(30)  := 'pr_s1002q_main';       -- コミットあり
  c_call_procedure_sub_name   CONSTANT VARCHAR2(30)  := 'pr_s1002q_sub_main';   -- コミットなし
  
  -- TOPICS後工程納品書/かんばんIFのメッセージ文字最大
  c_add_message_max           CONSTANT NUMBER(3)     := 50;
  -- TOPICS後工程納品書/かんばんIFの処理結果「警告」の値
  c_result_cd_if_warning      CONSTANT VARCHAR2(4)   := '2';   -- 警告

  ----------------------------
  -- グローバル型定義
  ----------------------------
  -- 【納品書IFレコードキー/チェック結果】
  TYPE rec_nou_if_type IS RECORD (
      ccn                c_s503d.ccn%TYPE             -- 会社コード
    , job_no             c_s503d.job_no%TYPE          -- TOPICS送受信管理NO
    , file_name          c_s503d.file_name%TYPE       -- ファイル名
    , record_seq         c_s503d.record_seq%TYPE      -- 明細番号
    , order_delv_no      c_s503d.order_delv_no%TYPE   -- 発注納番
    , edi_delv_date      c_s503d.edi_delv_date%TYPE   -- EDI納入日名
    , page_no            c_s503d.page_no%TYPE         -- 頁番号
    , message_cd         c_s503d.message_cd%TYPE      -- メッセージコード
  );
  -- 【納品書IFレコードキー/チェック結果テーブル】
  TYPE tbl_nou_if_type IS TABLE OF rec_nou_if_type INDEX BY BINARY_INTEGER;

  -- 【納品書明細テーブル】
  TYPE tbl_nou_dtl_type IS TABLE OF C_S9910Q.rec_nou_dtl_type INDEX BY BINARY_INTEGER;
 
  ----------------------------
  -- グローバル変数定義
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
  /**/ g_exe_user_id               c_s304d.insert_id%TYPE := NULL; -- ユーザID
  /**/ g_is_err                    BOOLEAN        := FALSE;        -- エラーフラグ
  /**/ 
  /**/ --【インプットパラメタを設定する変数】
  /**/ g_tbl_input_param           C_S9910Q.tbl_input_param;       -- インプットパラメタテーブル
  /**/
  /***************************************************************************************************************/

  ------------------------------------
  -- グローバル定数定義 （個別)
  -----------------------------------
  
  ----------------------------
  -- グローバルカーソル定義
  ----------------------------
  -- TOPICS納品書発行IFから指定された発注納番のレコードを取得
  CURSOR cur_c_s503d(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
    , p_order_delv_no    IN  c_s503d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s503d.edi_delv_date%TYPE -- EDI納入日
  )
  IS
    SELECT
        NVL(TRIM(c_s503d.ccn), ' ')                    AS ccn                      -- 会社コード
      , c_s503d.job_no
      , c_s503d.file_name
      , c_s503d.record_seq
      , NVL(RTRIM(c_s503d.ven_office), ' ')            AS ven_office               -- 工場コード
      , NVL(RTRIM(c_s503d.vendor), ' ')                AS vendor                   -- 仕入先
      , NVL(RTRIM(c_s503d.factory_div), ' ')           AS factory_div              -- 仕入先工区
      , NVL(RTRIM(c_s503d.recv), ' ')                  AS recv                     -- 受入
      , NVL(RTRIM(c_s503d.ship_loc), ' ')              AS ship_loc                 -- 出荷場
      , NVL(RTRIM(c_s503d.delv_date), ' ')             AS delv_date                -- 納入日
      , NVL(RTRIM(c_s503d.delv_num), ' ')              AS delv_num                 -- 納入便
      , NVL(RTRIM(c_s503d.order_delv_no), ' ')         AS order_delv_no            -- 発注納番
      , NVL(RTRIM(c_s503d.delv), ' ')                  AS delv                     -- 納入先
      , NVL(RTRIM(c_s503d.delv_ven_office), ' ')       AS delv_ven_office          -- 納入先工区
      , NVL(RTRIM(c_s503d.order_date), ' ')            AS order_date               -- 発注日
      , NVL(RTRIM(c_s503d.kanban_issue_flg), ' ')      AS kanban_issue_flg         -- かんばん発行フラグ
      , NVL(RTRIM(c_s503d.org_company), ' ')           AS org_company              -- EDI発注元企業コード
      , NVL(RTRIM(c_s503d.org_ven_office), ' ')        AS org_ven_office           -- EDI発注元工区コード
      , NVL(RTRIM(c_s503d.dest_company), ' ')          AS dest_company             -- EDI納入先企業コード
      , NVL(RTRIM(c_s503d.dest_ven_office), ' ')       AS dest_ven_office          -- EDI納入先工区コード
      , NVL(RTRIM(c_s503d.dest_delv_loc), ' ')         AS dest_delv_loc            -- EDI納入場所
      , NVL(RTRIM(c_s503d.src_company), ' ')           AS src_company              -- EDI出荷元企業コード
      , NVL(RTRIM(c_s503d.src_ven_office), ' ')        AS src_ven_office           -- EDI出荷元工区コード
      , NVL(RTRIM(c_s503d.src_ship_loc), ' ')          AS src_ship_loc             -- EDI出荷場所
      , NVL(RTRIM(c_s503d.org_company_name), ' ')      AS org_company_name         -- EDI発注元企業名称
      , NVL(RTRIM(c_s503d.org_ven_office_name), ' ')   AS org_ven_office_name      -- EDI発注元工場名称
      , NVL(RTRIM(c_s503d.dest_company_name), ' ')     AS dest_company_name        -- EDI納入先企業名称
      , NVL(RTRIM(c_s503d.dest_ven_office_name), ' ')  AS dest_ven_office_name     -- EDI納入先工場名称
      , NVL(RTRIM(c_s503d.src_company_name), ' ')      AS src_company_name         -- EDI出荷元企業名称
      , NVL(RTRIM(c_s503d.src_ven_office_name), ' ')   AS src_ven_office_name      -- EDI出荷元工場名称
      , NVL(RTRIM(c_s503d.src_ship_loc_name), ' ')     AS src_ship_loc_name        -- EDI出荷場所名称
      , NVL(RTRIM(c_s503d.buyer), ' ')                 AS buyer                    -- EDI手配担当
      , NVL(RTRIM(c_s503d.regular_div_name), ' ')      AS regular_div_name         -- EDI定期不定期区分名
      , NVL(RTRIM(c_s503d.edi_delv_date), ' ')         AS edi_delv_date            -- EDI納入日
      , NVL(RTRIM(c_s503d.edi_delv_num), ' ')          AS edi_delv_num             -- EDI納入便
      , NVL(RTRIM(c_s503d.delv_no), ' ')               AS delv_no                  -- 納品書番号
      , NVL(RTRIM(c_s503d.car_maker1), ' ')            AS car_maker1               -- 納品書カーメーカエリアヘッダー１
      , NVL(RTRIM(c_s503d.car_maker2), ' ')            AS car_maker2               -- 納品書カーメーカエリアヘッダー２
      , NVL(RTRIM(c_s503d.car_maker3), ' ')            AS car_maker3               -- 納品書カーメーカエリアヘッダー３
      , NVL(RTRIM(c_s503d.car_maker4), ' ')            AS car_maker4               -- 納品書カーメーカエリアヘッダー４
      , NVL(RTRIM(c_s503d.slip_div), ' ')              AS slip_div                 -- EDI帳票区分
      , NVL(RTRIM(c_s503d.appl_div), ' ')              AS appl_div                 -- EDI適用業務区分
      , NVL(RTRIM(c_s503d.regular_div), ' ')           AS regular_div              -- EDI定期不定期区分
      , NVL(RTRIM(c_s503d.issue_date), ' ')            AS issue_date               -- EDI発行日
      , TO_NUMBER(c_s503d.total_box_qty)               AS total_box_qty            -- 総箱数
      , TO_NUMBER(c_s503d.page_no)                     AS page_no                  -- 頁No
      , TO_NUMBER(c_s503d.total_page_no)               AS total_page_no            -- 総頁No
      , NVL(RTRIM(c_s503d.end_comment), ' ')           AS end_comment              -- ENDコメント
      , TO_NUMBER(c_s503d.d01_dtl_no)                  AS d01_dtl_no               -- 明細01明細行No
      , NVL(RTRIM(c_s503d.d01_item), ' ')              AS d01_item                 -- 明細01EDI表示用品番
      , NVL(RTRIM(c_s503d.d01_unif_num), ' ')          AS d01_unif_num             -- 明細01EDI背番号
      , NVL(RTRIM(c_s503d.d01_delv_req_no), ' ')       AS d01_delv_req_no          -- 明細01EDI納入指示明細
      , TO_NUMBER(c_s503d.d01_acm_qty )                AS d01_acm_qty              -- 明細01EDI収容数
      , TO_NUMBER(c_s503d.d01_box_qty)                 AS d01_box_qty              -- 明細01箱数
      , TO_NUMBER(c_s503d.d01_delv_qty)                AS d01_delv_qty             -- 明細01EDI納入数
      , NVL(RTRIM(c_s503d.d01_item_name), ' ')         AS d01_item_name            -- 明細01EDI品名
      , NVL(RTRIM(c_s503d.d01_delv_dtl_area), ' ')     AS d01_delv_dtl_area        -- 明細01EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d01_cut_div), ' ')           AS d01_cut_div              -- 明細01EDI打切区分
      , NVL(RTRIM(c_s503d.d01_budget_group), ' ')      AS d01_budget_group         -- 明細01予算単位コード
      , NVL(RTRIM(c_s503d.d01_budget_group_name), ' ') AS d01_budget_group_name    -- 明細01予算単位名称
      , TO_NUMBER(c_s503d.d02_dtl_no)                  AS d02_dtl_no               -- 明細02明細行No
      , NVL(RTRIM(c_s503d.d02_item), ' ')              AS d02_item                 -- 明細02EDI表示用品番
      , NVL(RTRIM(c_s503d.d02_unif_num), ' ')          AS d02_unif_num             -- 明細02EDI背番号
      , NVL(RTRIM(c_s503d.d02_delv_req_no), ' ')       AS d02_delv_req_no          -- 明細02EDI納入指示明細
      , TO_NUMBER(c_s503d.d02_acm_qty )                AS d02_acm_qty              -- 明細02EDI収容数
      , TO_NUMBER(c_s503d.d02_box_qty)                 AS d02_box_qty              -- 明細02箱数
      , TO_NUMBER(c_s503d.d02_delv_qty)                AS d02_delv_qty             -- 明細02EDI納入数
      , NVL(RTRIM(c_s503d.d02_item_name), ' ')         AS d02_item_name            -- 明細02EDI品名
      , NVL(RTRIM(c_s503d.d02_delv_dtl_area), ' ')     AS d02_delv_dtl_area        -- 明細02EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d02_cut_div), ' ')           AS d02_cut_div              -- 明細02EDI打切区分
      , NVL(RTRIM(c_s503d.d02_budget_group), ' ')      AS d02_budget_group         -- 明細02予算単位コード
      , NVL(RTRIM(c_s503d.d02_budget_group_name), ' ') AS d02_budget_group_name    -- 明細02予算単位名称
      , TO_NUMBER(c_s503d.d03_dtl_no)                  AS d03_dtl_no               -- 明細03明細行No
      , NVL(RTRIM(c_s503d.d03_item), ' ')              AS d03_item                 -- 明細03EDI表示用品番
      , NVL(RTRIM(c_s503d.d03_unif_num), ' ')          AS d03_unif_num             -- 明細03EDI背番号
      , NVL(RTRIM(c_s503d.d03_delv_req_no), ' ')       AS d03_delv_req_no          -- 明細03EDI納入指示明細
      , TO_NUMBER(c_s503d.d03_acm_qty )                AS d03_acm_qty              -- 明細03EDI収容数
      , TO_NUMBER(c_s503d.d03_box_qty)                 AS d03_box_qty              -- 明細03箱数
      , TO_NUMBER(c_s503d.d03_delv_qty)                AS d03_delv_qty             -- 明細03EDI納入数
      , NVL(RTRIM(c_s503d.d03_item_name), ' ')         AS d03_item_name            -- 明細03EDI品名
      , NVL(RTRIM(c_s503d.d03_delv_dtl_area), ' ')     AS d03_delv_dtl_area        -- 明細03EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d03_cut_div), ' ')           AS d03_cut_div              -- 明細03EDI打切区分
      , NVL(RTRIM(c_s503d.d03_budget_group), ' ')      AS d03_budget_group         -- 明細03予算単位コード
      , NVL(RTRIM(c_s503d.d03_budget_group_name), ' ') AS d03_budget_group_name    -- 明細03予算単位名称
      , TO_NUMBER(c_s503d.d04_dtl_no)                  AS d04_dtl_no               -- 明細04明細行No
      , NVL(RTRIM(c_s503d.d04_item), ' ')              AS d04_item                 -- 明細04EDI表示用品番
      , NVL(RTRIM(c_s503d.d04_unif_num), ' ')          AS d04_unif_num             -- 明細04EDI背番号
      , NVL(RTRIM(c_s503d.d04_delv_req_no), ' ')       AS d04_delv_req_no          -- 明細04EDI納入指示明細
      , TO_NUMBER(c_s503d.d04_acm_qty )                AS d04_acm_qty              -- 明細04EDI収容数
      , TO_NUMBER(c_s503d.d04_box_qty)                 AS d04_box_qty              -- 明細04箱数
      , TO_NUMBER(c_s503d.d04_delv_qty)                AS d04_delv_qty             -- 明細04EDI納入数
      , NVL(RTRIM(c_s503d.d04_item_name), ' ')         AS d04_item_name            -- 明細04EDI品名
      , NVL(RTRIM(c_s503d.d04_delv_dtl_area), ' ')     AS d04_delv_dtl_area        -- 明細04EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d04_cut_div), ' ')           AS d04_cut_div              -- 明細04EDI打切区分
      , NVL(RTRIM(c_s503d.d04_budget_group), ' ')      AS d04_budget_group         -- 明細04予算単位コード
      , NVL(RTRIM(c_s503d.d04_budget_group_name), ' ') AS d04_budget_group_name    -- 明細04予算単位名称
      , TO_NUMBER(c_s503d.d05_dtl_no)                  AS d05_dtl_no               -- 明細05明細行No
      , NVL(RTRIM(c_s503d.d05_item), ' ')              AS d05_item                 -- 明細05EDI表示用品番
      , NVL(RTRIM(c_s503d.d05_unif_num), ' ')          AS d05_unif_num             -- 明細05EDI背番号
      , NVL(RTRIM(c_s503d.d05_delv_req_no), ' ')       AS d05_delv_req_no          -- 明細05EDI納入指示明細
      , TO_NUMBER(c_s503d.d05_acm_qty )                AS d05_acm_qty              -- 明細05EDI収容数
      , TO_NUMBER(c_s503d.d05_box_qty)                 AS d05_box_qty              -- 明細05箱数
      , TO_NUMBER(c_s503d.d05_delv_qty)                AS d05_delv_qty             -- 明細05EDI納入数
      , NVL(RTRIM(c_s503d.d05_item_name), ' ')         AS d05_item_name            -- 明細05EDI品名
      , NVL(RTRIM(c_s503d.d05_delv_dtl_area), ' ')     AS d05_delv_dtl_area        -- 明細05EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d05_cut_div), ' ')           AS d05_cut_div              -- 明細05EDI打切区分
      , NVL(RTRIM(c_s503d.d05_budget_group), ' ')      AS d05_budget_group         -- 明細05予算単位コード
      , NVL(RTRIM(c_s503d.d05_budget_group_name), ' ') AS d05_budget_group_name    -- 明細05予算単位名称
      , TO_NUMBER(c_s503d.d06_dtl_no)                  AS d06_dtl_no               -- 明細06明細行No
      , NVL(RTRIM(c_s503d.d06_item), ' ')              AS d06_item                 -- 明細06EDI表示用品番
      , NVL(RTRIM(c_s503d.d06_unif_num), ' ')          AS d06_unif_num             -- 明細06EDI背番号
      , NVL(RTRIM(c_s503d.d06_delv_req_no), ' ')       AS d06_delv_req_no          -- 明細06EDI納入指示明細
      , TO_NUMBER(c_s503d.d06_acm_qty )                AS d06_acm_qty              -- 明細06EDI収容数
      , TO_NUMBER(c_s503d.d06_box_qty)                 AS d06_box_qty              -- 明細06箱数
      , TO_NUMBER(c_s503d.d06_delv_qty)                AS d06_delv_qty             -- 明細06EDI納入数
      , NVL(RTRIM(c_s503d.d06_item_name), ' ')         AS d06_item_name            -- 明細06EDI品名
      , NVL(RTRIM(c_s503d.d06_delv_dtl_area), ' ')     AS d06_delv_dtl_area        -- 明細06EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d06_cut_div), ' ')           AS d06_cut_div              -- 明細06EDI打切区分
      , NVL(RTRIM(c_s503d.d06_budget_group), ' ')      AS d06_budget_group         -- 明細06予算単位コード
      , NVL(RTRIM(c_s503d.d06_budget_group_name), ' ') AS d06_budget_group_name    -- 明細06予算単位名称
      , TO_NUMBER(c_s503d.d07_dtl_no)                  AS d07_dtl_no               -- 明細07明細行No
      , NVL(RTRIM(c_s503d.d07_item), ' ')              AS d07_item                 -- 明細07EDI表示用品番
      , NVL(RTRIM(c_s503d.d07_unif_num), ' ')          AS d07_unif_num             -- 明細07EDI背番号
      , NVL(RTRIM(c_s503d.d07_delv_req_no), ' ')       AS d07_delv_req_no          -- 明細07EDI納入指示明細
      , TO_NUMBER(c_s503d.d07_acm_qty )                AS d07_acm_qty              -- 明細07EDI収容数
      , TO_NUMBER(c_s503d.d07_box_qty)                 AS d07_box_qty              -- 明細07箱数
      , TO_NUMBER(c_s503d.d07_delv_qty)                AS d07_delv_qty             -- 明細07EDI納入数
      , NVL(RTRIM(c_s503d.d07_item_name), ' ')         AS d07_item_name            -- 明細07EDI品名
      , NVL(RTRIM(c_s503d.d07_delv_dtl_area), ' ')     AS d07_delv_dtl_area        -- 明細07EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d07_cut_div), ' ')           AS d07_cut_div              -- 明細07EDI打切区分
      , NVL(RTRIM(c_s503d.d07_budget_group), ' ')      AS d07_budget_group         -- 明細07予算単位コード
      , NVL(RTRIM(c_s503d.d07_budget_group_name), ' ') AS d07_budget_group_name    -- 明細07予算単位名称
      , TO_NUMBER(c_s503d.d08_dtl_no)                  AS d08_dtl_no               -- 明細08明細行No
      , NVL(RTRIM(c_s503d.d08_item), ' ')              AS d08_item                 -- 明細08EDI表示用品番
      , NVL(RTRIM(c_s503d.d08_unif_num), ' ')          AS d08_unif_num             -- 明細08EDI背番号
      , NVL(RTRIM(c_s503d.d08_delv_req_no), ' ')       AS d08_delv_req_no          -- 明細08EDI納入指示明細
      , TO_NUMBER(c_s503d.d08_acm_qty )                AS d08_acm_qty              -- 明細08EDI収容数
      , TO_NUMBER(c_s503d.d08_box_qty)                 AS d08_box_qty              -- 明細08箱数
      , TO_NUMBER(c_s503d.d08_delv_qty)                AS d08_delv_qty             -- 明細08EDI納入数
      , NVL(RTRIM(c_s503d.d08_item_name), ' ')         AS d08_item_name            -- 明細08EDI品名
      , NVL(RTRIM(c_s503d.d08_delv_dtl_area), ' ')     AS d08_delv_dtl_area        -- 明細08EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d08_cut_div), ' ')           AS d08_cut_div              -- 明細08EDI打切区分
      , NVL(RTRIM(c_s503d.d08_budget_group), ' ')      AS d08_budget_group         -- 明細08予算単位コード
      , NVL(RTRIM(c_s503d.d08_budget_group_name), ' ') AS d08_budget_group_name    -- 明細08予算単位名称
      , TO_NUMBER(c_s503d.d09_dtl_no)                  AS d09_dtl_no               -- 明細09明細行No
      , NVL(RTRIM(c_s503d.d09_item), ' ')              AS d09_item                 -- 明細09EDI表示用品番
      , NVL(RTRIM(c_s503d.d09_unif_num), ' ')          AS d09_unif_num             -- 明細09EDI背番号
      , NVL(RTRIM(c_s503d.d09_delv_req_no), ' ')       AS d09_delv_req_no          -- 明細09EDI納入指示明細
      , TO_NUMBER(c_s503d.d09_acm_qty )                AS d09_acm_qty              -- 明細09EDI収容数
      , TO_NUMBER(c_s503d.d09_box_qty)                 AS d09_box_qty              -- 明細09箱数
      , TO_NUMBER(c_s503d.d09_delv_qty)                AS d09_delv_qty             -- 明細09EDI納入数
      , NVL(RTRIM(c_s503d.d09_item_name), ' ')         AS d09_item_name            -- 明細09EDI品名
      , NVL(RTRIM(c_s503d.d09_delv_dtl_area), ' ')     AS d09_delv_dtl_area        -- 明細09EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d09_cut_div), ' ')           AS d09_cut_div              -- 明細09EDI打切区分
      , NVL(RTRIM(c_s503d.d09_budget_group), ' ')      AS d09_budget_group         -- 明細09予算単位コード
      , NVL(RTRIM(c_s503d.d09_budget_group_name), ' ') AS d09_budget_group_name    -- 明細09予算単位名称
      , TO_NUMBER(c_s503d.d10_dtl_no)                  AS d10_dtl_no               -- 明細10明細行No
      , NVL(RTRIM(c_s503d.d10_item), ' ')              AS d10_item                 -- 明細10EDI表示用品番
      , NVL(RTRIM(c_s503d.d10_unif_num), ' ')          AS d10_unif_num             -- 明細10EDI背番号
      , NVL(RTRIM(c_s503d.d10_delv_req_no), ' ')       AS d10_delv_req_no          -- 明細10EDI納入指示明細
      , TO_NUMBER(c_s503d.d10_acm_qty )                AS d10_acm_qty              -- 明細10EDI収容数
      , TO_NUMBER(c_s503d.d10_box_qty)                 AS d10_box_qty              -- 明細10箱数
      , TO_NUMBER(c_s503d.d10_delv_qty)                AS d10_delv_qty             -- 明細10EDI納入数
      , NVL(RTRIM(c_s503d.d10_item_name), ' ')         AS d10_item_name            -- 明細10EDI品名
      , NVL(RTRIM(c_s503d.d10_delv_dtl_area), ' ')     AS d10_delv_dtl_area        -- 明細10EDI納品明細ｴﾘｱ
      , NVL(RTRIM(c_s503d.d10_cut_div), ' ')           AS d10_cut_div              -- 明細10EDI打切区分
      , NVL(RTRIM(c_s503d.d10_budget_group), ' ')      AS d10_budget_group         -- 明細10予算単位コード
      , NVL(RTRIM(c_s503d.d10_budget_group_name), ' ') AS d10_budget_group_name    -- 明細10予算単位名称
      , NVL(RTRIM(c_s503d.bef_issue_div), ' ')         AS bef_issue_div            -- 前工程発行区分         V1.001 Add
      , NVL(RTRIM(c_s503d.free_space), ' ')            AS free_space               -- あき
      , c_a107d.cust_supplied                                                      -- 自支給区分             V1.001 Add
    FROM
        c_s503d                                      -- TOPICS後工程納品書発行IF
    LEFT OUTER JOIN c_a107d                          -- 外付け仕入先マスタ                V1.001 Add
      ON c_a107d.vendor = RTRIM(c_s503d.vendor)
    WHERE
          c_s503d.ccn           = p_ccn              -- 会社コード
      AND c_s503d.job_no        = p_job_no           -- TOPICS送受信管理NO
      AND c_s503d.order_delv_no = p_order_delv_no    -- 発注納番
      AND c_s503d.edi_delv_date = p_edi_delv_date    -- EDI納入日
      AND NVL(TRIM(c_s503d.result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
    ORDER BY
        c_s503d.page_no                              -- 頁番号
  ;
  
  --------------------------------------
  -- プロシージャ・ファンクション定義
  --------------------------------------
  
  -- 主処理
  PROCEDURE pr_main(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  );

  -- 納品書取込処理メイン
  PROCEDURE pr_nou_main(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  -- 納品書の指定発注納番の取込処理
  PROCEDURE pr_nou_input_proc(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
    , p_order_delv_no    IN  c_s503d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s503d.edi_delv_date%TYPE -- EDI納入日
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  -- 納品書明細品番のマスタチェック
  PROCEDURE pr_nou_mst_chk(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_vendor           IN  c_s503d.vendor%TYPE        -- 仕入先
    , p_factory_div      IN  c_s503d.factory_div%TYPE   -- 仕入先工区
    , p_recv             IN  c_s503d.recv%TYPE          -- 受入
    , p_ship_loc         IN  c_s503d.ship_loc%TYPE      -- 出荷場
    , p_edi_delv_date    IN  c_s503d.edi_delv_date%TYPE -- EDI納入日
    , p_topics_item      IN  c_s503d.d01_item%TYPE      -- 表示品番
    , p_unit_price       OUT iven_pq.unit_price%TYPE    -- 単価
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );
  
  -- TOPICS納品書発行テーブル事前重複検査
  PROCEDURE pr_check_c_s208d(
      p_rec              IN  cur_c_s503d%ROWTYPE      -- TOPICS後工程納品書発行IF
    , p_out_count        OUT NUMBER                   -- 登録済み件数
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  -- TOPICS納品書発行テーブル追加
  PROCEDURE pr_insert_c_s208d(
      p_rec              IN  cur_c_s503d%ROWTYPE      -- TOPICS後工程納品書発行IF
    , p_nou_dtl_wk       IN  tbl_nou_dtl_type             -- 納品書明細
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  -- TOPICS納品書発行IFの納品書単位の更新
  PROCEDURE pr_update_nou_c_s503d(
      p_nou_if_wk        IN  tbl_nou_if_type         -- TOPICS納品書発行IFキー/チェック結果テーブル
    , p_job_no           IN  c_s503d.job_no%TYPE     -- TOPICS送受信管理NO
    , p_nou_result       IN  VARCHAR2                -- 納品書取込結果
    , p_err_message_cd   IN  VARCHAR2                -- エラー時メッセージコード
    , p_cnt              IN  NUMBER                  -- 納品書明細
    , p_out_message_cd   OUT VARCHAR2                -- メッセージコード
    , p_out_result       OUT VARCHAR2                -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                 -- 処理継続フラグ
  );

  -- かんばん発行取込処理メイン
  PROCEDURE pr_kan_main(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  -- かんばんの指定発注納番の取込処理
  PROCEDURE pr_kan_input_proc(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
    , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  PROCEDURE pr_check_c_s209d(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
    , p_out_count        OUT NUMBER                     -- 登録済み件数
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );


  -- TOPICSかんばん発行テーブル追加
  PROCEDURE pr_insert_c_s209d(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
    , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

  --TOPICSかんばん発行IFの処理結果の更新
  PROCEDURE pr_update_kan_c_s504d(
      p_ccn              IN  VARCHAR2                   -- 会社コード
    , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
    , p_message_cd       IN  VARCHAR2                   -- メッセージコード
    , p_kan_result       IN  VARCHAR2                   -- かんばん取込結果
    , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
    , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
    , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
    , p_out_result       OUT VARCHAR2                   -- 処理結果コード
    , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
  );

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ未設定データ作成
  概要   : サブメイン処理の呼出しとコミットを行う。
  名前   : pr_s1002q_main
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
PROCEDURE pr_s1002q_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
) 
IS
  v_is_true    BOOLEAN := FALSE;
BEGIN
  
  -- 実行中のプログラム設定
  g_sub_program_name := c_call_procedure_name;
  
  -- サブメイン処理の呼出
  pr_s1002q_sub_main(    p_job_code
                       , p_batch_date
                       , p_log_directory
                       , p_user_id
                       , p_ccn
                       , p_out_message_cd
                       , p_out_result
                    );
  
  -- 処理結果のチェック
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF NOT v_is_true THEN  ROLLBACK;
                   ELSE  COMMIT;
  END IF;
  
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_s1002q_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 手配マスタ未設定データ作成
  概要   : 主処理の呼出しを行う。
  名前   : pr_s1002q_sub_main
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
PROCEDURE pr_s1002q_sub_main(
      p_job_code                 IN  VARCHAR2                   -- ジョブコード
    , p_batch_date               IN  VARCHAR2                   -- バッチ起動年月日(YYYYMMMDDHH24MISS)
    , p_log_directory            IN  VARCHAR2                   -- ログディレクトリ
    , p_user_id                  IN  VARCHAR2                   -- ユーザID
    , p_ccn                      IN  VARCHAR2                   -- 会社コード
    , p_out_message_cd           OUT VARCHAR2                   -- メッセージコード
    , p_out_result               OUT VARCHAR2                   -- 処理結果コード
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
  g_tbl_input_param(1).key          := 'ジョブコード  [p_job_code]';
  g_tbl_input_param(1).value        := p_job_code;
  g_tbl_input_param(1).not_null_flg := TRUE;
  
  g_tbl_input_param(2).key          := 'バッチ起動年月日 [p_batch_date]';
  g_tbl_input_param(2).value        := p_batch_date;
  g_tbl_input_param(2).not_null_flg := TRUE;
  
  g_tbl_input_param(3).key          := 'ログディレクトリ [p_log_directory]';
  g_tbl_input_param(3).value        := p_log_directory;
  g_tbl_input_param(3).not_null_flg := TRUE;
  
  g_tbl_input_param(4).key          := 'ユーザID  [p_user_id]';
  g_tbl_input_param(4).value        := p_user_id;
  g_tbl_input_param(4).not_null_flg := TRUE;
  
  g_tbl_input_param(5).key          := '会社コード [p_ccn]';
  g_tbl_input_param(5).value        := p_ccn;
  g_tbl_input_param(5).not_null_flg := TRUE;
  
  -- パラメタ必須チェック
  C_S9910Q.pr_chk_param( g_sys_info, g_tbl_input_param, p_out_message_cd, p_out_result);
  
  -- パラメタ必須チェックがOKならmain処理をする
  v_is_true := C_S9910Q.fn_is_result_ok(p_out_result);
  IF  v_is_true THEN
    -- 主処理
    pr_main(
              p_ccn                -- 会社コード
            , p_out_message_cd     -- メッセージコード
            , p_out_result         -- 処理結果コード
           );

  END IF;
  
  -- 処理終了呼出
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result, g_peve_date);

  
EXCEPTION
  WHEN OTHERS THEN
    -- 共通のシステムエラー処理
    C_S9910Q.pr_call_syserr( g_sys_info, p_out_message_cd, p_out_result);
    RETURN;
END pr_s1002q_sub_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 主処理
  概要   : 納品書発行取込処理を実行する
           かんばん発行取込処理を実行する
  名前   : pr_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
*******************************************************************************/
PROCEDURE pr_main(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_result        VARCHAR2(5);
  v_message_cd    VARCHAR2(6);
BEGIN
  p_out_result := g_const_char('c_result_normal').val;

  -- 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_main', g_exe_timestamp);
  
  -- ■TOPICS納品書発行IF取込処理
  pr_nou_main( p_ccn, v_message_cd, v_result, v_exe_flg);
  IF v_result != g_const_char('c_result_normal').val THEN
    p_out_result     := v_result;
    p_out_message_cd := v_message_cd;
  END IF;
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  -- ■TOPICSかんばん発行IF取込処理
  pr_kan_main( p_ccn, v_message_cd, v_result, v_exe_flg);
  IF v_result != g_const_char('c_result_normal').val THEN
    p_out_result := v_result;
    p_out_message_cd := v_message_cd;
  END IF;
  IF NOT v_exe_flg THEN
    RETURN;
  END IF;
  
  IF p_out_result != g_const_char('c_result_normal').val THEN
    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
  END IF;
  
  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  -- 処理終了( 変更不要 )
  --C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 納品書発行取込処理メイン
  概要   : TOPICS納品書発行IFから未処理と警告終了の発注納番を取得して
           発注納番毎の取込処理を実行する
  名前   : pr_nou_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_nou_main(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_cnt           NUMBER(5)   := 0;  -- 処理件数カウンタ
  v_result        VARCHAR2(5);
  v_message_cd    VARCHAR2(6);
  --------------
  -- カーソル --
  --------------
  -- TOPICS納品書発行IFから対象の発注納番を取得するカーソル
  CURSOR cur_nou_order_delv_no
  IS
    SELECT DISTINCT
        job_no           -- TOPICS送受信管理NO
      , order_delv_no    -- 発注納番
      , edi_delv_date    -- EDI納入日
    FROM
      c_s503d            -- TOPICS後工程納品書発行IF
    WHERE
        NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
    ORDER BY
        edi_delv_date    -- EDI納入日
      , job_no           -- TOPICS送受信管理NO
      , order_delv_no    -- 発注納番
  ;
    
BEGIN
  p_out_result := g_const_char('c_result_normal').val;

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_nou_main', g_exe_timestamp);
  
  -- ■ TOPICS納品書発行IFから処理対象(未処理又は警告終了)の発注納番を取得する
  FOR rec IN cur_nou_order_delv_no()
  LOOP  
    g_debug_buffer :=  '  ■Deb：job_no[' || rec.job_no         ||
                        ']order_delv_no[' || rec.order_delv_no  ||
                        ']edi_delv_date[' || rec.edi_delv_date  ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    -- ■ 納品書の指定発注納番の取込処理
    pr_nou_input_proc( p_ccn, rec.job_no, rec.order_delv_no, rec.edi_delv_date, v_message_cd, v_result, v_exe_flg);
    IF NOT v_exe_flg THEN
      p_out_exe_flg := FALSE;
      RETURN;
    END IF;
    IF v_result != g_const_char('c_result_normal').val THEN
      -- 正常以外を保持する(異常が優先されるように)
      IF p_out_result != g_const_char('c_result_error').val THEN
        p_out_result     := v_result;
        p_out_message_cd := v_message_cd;
      END IF;
    END IF;
    
    
    v_cnt := v_cnt + 1;
  END LOOP;
  
  IF v_cnt = 0 THEN
    -- 対象データなし
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_I0072').val);
  END IF;

  p_out_exe_flg := TRUE;
  
  IF p_out_result != g_const_char('c_result_normal').val THEN
    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
  END IF;
  
  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);


  -- ■ 処理終了
  --C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_nou_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : 納品書の指定発注納番の取込処理
  概要   : TOPICS納品書発行IFを読み込みTOPICS納品書発行に登録する
  名前   : pr_nou_input_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_job_no              : IN  TOPICS送受信管理NO
    p_order_delv_no       : IN  発注納番
    p_edi_delv_date       : IN  EDI納入日
    p_out_message_cd      : IN OUT メッセージコード
    p_out_result          : IN OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_nou_input_proc(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
  , p_order_delv_no    IN  c_s503d.order_delv_no%TYPE -- 発注納番
  , p_edi_delv_date    IN  c_s503d.edi_delv_date%TYPE -- EDI納入日
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_exe_flg         BOOLEAN := FALSE;        -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_nou_dtl_wk      tbl_nou_dtl_type;        -- 納品書明細部格納テーブル
  v_nou_if_wk       tbl_nou_if_type;         -- TOPICS納品書発行IFキー/チェック結果テーブル
  v_cnt             NUMBER(5) := 0;          -- 納品書行カウンタ
  v_nou_result      VARCHAR(10);             -- 納品書の取込結果
  v_item_message_cd VARCHAR(10);             -- 品番のチェックメッセージ
  v_err_message_cd  VARCHAR(10) := NULL;     -- 「異常終了」のメッセージ
  v_item_result     VARCHAR(10);             -- 品番のチェック結果
  v_exist_nou_cnt   NUMBER(5) := 0;          -- レコード追加の事前重複チェック キー項目登録済み件数
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_nou_input_proc', g_exe_timestamp);
  
  v_nou_if_wk.DELETE;
  v_nou_result := g_const_char('c_result_normal').val;
  -- ■ TOPICS納品書発行IFから処理対象の発注納番を取得する
  FOR rec IN cur_c_s503d(p_ccn, p_job_no, p_order_delv_no, p_edi_delv_date)
  LOOP  
    g_debug_buffer := '  ■Deb：v_cnt['    || v_cnt             ||
                        '] job_no['        || rec.job_no        ||
                        '] order_delv_no[' || rec.order_delv_no ||
                        '] edi_delv_date[' || rec.edi_delv_date ||
                        '] vendor['        || rec.vendor        ||
                        '] factory_div['   || rec.factory_div   ||
                        '] recv['          || rec.recv          ||
                        '] ship_loc['      || rec.ship_loc      ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    -- 納品書IFキーを設定する
    v_nou_if_wk(v_cnt).ccn           := rec.ccn;             -- 会社コード
    v_nou_if_wk(v_cnt).job_no        := rec.job_no;          -- TOPICS送受信管理NO
    v_nou_if_wk(v_cnt).file_name     := rec.file_name;       -- ファイル名
    v_nou_if_wk(v_cnt).record_seq    := rec.record_seq;      -- 明細番号
    v_nou_if_wk(v_cnt).order_delv_no := rec.order_delv_no;   -- 発注納番
    v_nou_if_wk(v_cnt).edi_delv_date := rec.edi_delv_date;   -- EDI納入日名
    v_nou_if_wk(v_cnt).page_no       := rec.page_no;         -- 頁番号
    
    -- ■ 納品書の指定発注納番の取込処理
    
    -- マスタ存在チェック(外付け仕入先マスタ)    V1.001 Add
    IF rec.cust_supplied IS NULL THEN
      -- 外付け仕入先マスタに仕入先が登録されていない場合 納品書の処理結果を「警告」にする
      C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1303').val, rec.vendor);
      v_nou_if_wk(v_cnt).message_cd := SUBSTRB(v_nou_if_wk(v_cnt).message_cd || g_msg_id('c_msg_id_W1303').val || ',', 1, c_add_message_max);
      v_nou_result := g_const_char('c_result_warning').val;
    END IF;
    
    -- 明細部をレコード型に設定する
    v_nou_dtl_wk.DELETE;
    -- 明細・明細番号
    v_nou_dtl_wk(1).dtl_no := rec.d01_dtl_no;
    v_nou_dtl_wk(2).dtl_no := rec.d02_dtl_no;
    v_nou_dtl_wk(3).dtl_no := rec.d03_dtl_no;
    v_nou_dtl_wk(4).dtl_no := rec.d04_dtl_no;
    v_nou_dtl_wk(5).dtl_no := rec.d05_dtl_no;
    v_nou_dtl_wk(6).dtl_no := rec.d06_dtl_no;
    v_nou_dtl_wk(7).dtl_no := rec.d07_dtl_no;
    v_nou_dtl_wk(8).dtl_no := rec.d08_dtl_no;
    v_nou_dtl_wk(9).dtl_no := rec.d09_dtl_no;
    v_nou_dtl_wk(10).dtl_no:= rec.d10_dtl_no;

    -- 明細・品名
    v_nou_dtl_wk(1).item := rec.d01_item;
    v_nou_dtl_wk(2).item := rec.d02_item;
    v_nou_dtl_wk(3).item := rec.d03_item;
    v_nou_dtl_wk(4).item := rec.d04_item;
    v_nou_dtl_wk(5).item := rec.d05_item;
    v_nou_dtl_wk(6).item := rec.d06_item;
    v_nou_dtl_wk(7).item := rec.d07_item;
    v_nou_dtl_wk(8).item := rec.d08_item;
    v_nou_dtl_wk(9).item := rec.d09_item;
    v_nou_dtl_wk(10).item:= rec.d10_item;

    -- 明細・納入数
    v_nou_dtl_wk(1).delv_qty := rec.d01_delv_qty;
    v_nou_dtl_wk(2).delv_qty := rec.d02_delv_qty;
    v_nou_dtl_wk(3).delv_qty := rec.d03_delv_qty;
    v_nou_dtl_wk(4).delv_qty := rec.d04_delv_qty;
    v_nou_dtl_wk(5).delv_qty := rec.d05_delv_qty;
    v_nou_dtl_wk(6).delv_qty := rec.d06_delv_qty;
    v_nou_dtl_wk(7).delv_qty := rec.d07_delv_qty;
    v_nou_dtl_wk(8).delv_qty := rec.d08_delv_qty;
    v_nou_dtl_wk(9).delv_qty := rec.d09_delv_qty;
    v_nou_dtl_wk(10).delv_qty:= rec.d10_delv_qty;

    -- 明細・単価
    v_nou_dtl_wk(1).unit_price := 0;
    v_nou_dtl_wk(2).unit_price := 0;
    v_nou_dtl_wk(3).unit_price := 0;
    v_nou_dtl_wk(4).unit_price := 0;
    v_nou_dtl_wk(5).unit_price := 0;
    v_nou_dtl_wk(6).unit_price := 0;
    v_nou_dtl_wk(7).unit_price := 0;
    v_nou_dtl_wk(8).unit_price := 0;
    v_nou_dtl_wk(9).unit_price := 0;
    v_nou_dtl_wk(10).unit_price:= 0;

    -- 明細・金額
    v_nou_dtl_wk(1).delv_amt := 0;
    v_nou_dtl_wk(2).delv_amt := 0;
    v_nou_dtl_wk(3).delv_amt := 0;
    v_nou_dtl_wk(4).delv_amt := 0;
    v_nou_dtl_wk(5).delv_amt := 0;
    v_nou_dtl_wk(6).delv_amt := 0;
    v_nou_dtl_wk(7).delv_amt := 0;
    v_nou_dtl_wk(8).delv_amt := 0;
    v_nou_dtl_wk(9).delv_amt := 0;
    v_nou_dtl_wk(10).delv_amt:= 0;
    
    
    -- 品番毎の繰返し処理
    FOR i IN 1..10
    LOOP
      IF TO_NUMBER(v_nou_dtl_wk(i).dtl_no) != 0 THEN
        
        --g_debug_buffer := '   ■Deb:pr_nou_input_proc：(' || to_char(i) || ')dtl_no[' || v_nou_dtl_wk(i).dtl_no || ']';
        --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);

        v_item_message_cd  := '';
        v_item_result      := '';
        -- 明細が設定されている場合、マスタ存在チェック
        pr_nou_mst_chk( rec.ccn, rec.vendor, rec.factory_div, rec.recv, rec.ship_loc, rec.edi_delv_date
                      , v_nou_dtl_wk(i).item, v_nou_dtl_wk(i).unit_price, v_item_message_cd, v_item_result, v_exe_flg);
        
        --g_debug_buffer := '   ■Deb:pr_nou_input_proc：v_item_message_cd[' || v_item_message_cd || ']v_item_result[' || v_item_result || ']';
        --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);

        IF NOT v_exe_flg THEN
          p_out_result  := g_const_char('c_result_error').val;
          p_out_exe_flg := FALSE;

          -- 当トランザクションのロールバック
          ROLLBACK;
          RETURN;
        END IF;
        
        IF v_item_result = g_const_char('c_result_warning').val THEN
          -- 明細のマスタチェック結果が警告の場合 納品書の処理結果を「警告」にする
          v_nou_result := g_const_char('c_result_warning').val;
        END IF;
        
        -- 金額を計算する
        v_nou_dtl_wk(i).delv_amt := v_nou_dtl_wk(1).delv_qty * v_nou_dtl_wk(i).unit_price;
        
        -- チェック結果を保持する
        IF v_item_message_cd IS NOT NULL THEN
           v_nou_if_wk(v_cnt).message_cd := SUBSTRB(v_nou_if_wk(v_cnt).message_cd || v_item_message_cd || ',', 1, c_add_message_max);
        END IF;
        
      END IF;
    END LOOP;
    
    g_debug_buffer := '   ■Deb:pr_nou_input_proc：納品書のマスタチェック結果[' || v_nou_result || ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    IF v_cnt = 0 THEN
      -- １ページ目で重複をチェックする
      -- ■ TOPICS納品書発行の重複チェック( 会社コード＋工場コード＋納入日＋発注納番＋納入便)
      pr_check_c_s208d(rec, v_exist_nou_cnt,  p_out_message_cd, p_out_result, v_exe_flg);
      IF NOT v_exe_flg THEN
        -- Oracleエラー
        p_out_exe_flg := FALSE;
        -- 当トランザクションのロールバック
        ROLLBACK;
        RETURN;
      END IF;
    END IF;
    
    IF v_exist_nou_cnt = 0 THEN
      -- 既存登録件数０件
      
      IF v_nou_result = g_const_char('c_result_normal').val THEN
        -- マスタチェック OK
        -- ■ TOPICS納品書発行の登録
        pr_insert_c_s208d(rec, v_nou_dtl_wk,  p_out_message_cd, p_out_result, v_exe_flg);
        IF p_out_result = g_const_char('c_result_error').val THEN
          -- 登録エラー
          -- 納品書の処理結果を「異常」にする
          v_nou_result := g_const_char('c_result_error').val;
          v_err_message_cd := p_out_message_cd;
          v_nou_if_wk(v_cnt).message_cd := SUBSTRB(v_nou_if_wk(v_cnt).message_cd || p_out_message_cd || ',', 1, c_add_message_max);
        END IF;
      END IF;

    ELSE
      -- 既存登録件数１件以上
      g_debug_buffer := '  ■Deb：job_no[' || p_job_no          ||
                        '] 発注納番['      || p_order_delv_no   ||
                        '] 納入日['        || p_edi_delv_date   ||
                        ']';
      C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);


      -- 納品書の処理結果を「警告」にする ※これまでの納品書の処理結果が「異常」ではない場合のみ
      IF v_nou_result != g_const_char('c_result_error').val THEN
        -- 「警告」(2:再処理対象外)にする
        v_nou_result := c_result_cd_if_warning;
      END IF;
      v_nou_if_wk(v_cnt).message_cd := SUBSTRB(v_nou_if_wk(v_cnt).message_cd || g_msg_id('c_msg_id_W1298').val || ',', 1, c_add_message_max);
      -- 重複の警告メッセージを出力する
      C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1298').val);
    END IF;
    
    -- ページのカウンタ更新
    v_cnt := v_cnt + 1;
    
  END LOOP;   -- ページ番号の繰返し 終端
  
  -- ■ TOPICS後工程納品書発行IFのメッセージコード更新(自立トランザクション)
  -- 保持した IFテーブルのキーと行毎のチェック結果、処理結果を更新する
  pr_update_nou_c_s503d(v_nou_if_wk, p_job_no, v_nou_result,v_err_message_cd , v_cnt, p_out_message_cd, p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    -- 登録エラー
    p_out_exe_flg := FALSE;
    
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
  END IF;
  
  IF (v_nou_result = g_const_char('c_result_warning').val OR
      v_nou_result = c_result_cd_if_warning)              THEN
    -- 「警告終了」の場合処理結果を設定する
    p_out_result     := g_const_char('c_result_warning').val;
    p_out_message_cd := g_msg_id('c_msg_id_W1284').val;
  ELSIF (v_nou_result = g_const_char('c_result_error').val) THEN
    -- 「異常終了」の場合処理結果を設定する
    p_out_result     := g_const_char('c_result_error').val;
    p_out_message_cd := v_err_message_cd;
  ELSE
    -- 「正常終了」の場合処理結果を設定する
    p_out_result     := g_const_char('c_result_normal').val;
    p_out_message_cd := NULL;
  END IF;
  
  -- 納品書のチェック結果で TOPICS納品書発行の登録を確定する
  IF v_nou_result = g_const_char('c_result_normal').val THEN
    -- 当トランザクションのコミット
    COMMIT;
  ELSE
    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
    -- 当トランザクションのロールバック
    ROLLBACK;
  END IF;
  
  p_out_exe_flg := TRUE;
  
  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_nou_input_proc;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : 納品書明細品番のマスタチェック
  概要   : 納品書明細の品番のマスタ存在チェックをする
           チェックするマスタは「品目仕入先相互参照・単価」「手配マスタ」
  名前   : pr_nou_mst_chk
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_vendor              : IN  仕入先
    p_factory_div         : IN  仕入先工区
    p_recv                : IN  受入
    p_ship_loc            : IN  出荷場
    p_edi_delv_date       : IN  EDI納入日
    p_topics_item         : IN  表示品番
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_nou_mst_chk(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_vendor           IN  c_s503d.vendor%TYPE        -- 仕入先
  , p_factory_div      IN  c_s503d.factory_div%TYPE   -- 仕入先工区
  , p_recv             IN  c_s503d.recv%TYPE          -- 受入
  , p_ship_loc         IN  c_s503d.ship_loc%TYPE      -- 出荷場
  , p_edi_delv_date    IN  c_s503d.edi_delv_date%TYPE -- EDI納入日
  , p_topics_item      IN  c_s503d.d01_item%TYPE      -- 表示品番
  , p_unit_price       OUT iven_pq.unit_price%TYPE    -- 単価
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_item_mst_item c_s101d.item%TYPE;              -- 手配マスタ・品目
  v_iven_pq_item  iven_pq.item%TYPE;              -- 単価・品目
  v_cust_supplied itccnadd.cust_supplied%TYPE;    -- 支給区分
  
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_nou_mst_chk', g_exe_timestamp);
  
  --g_debug_buffer := '   ■Deb：p_ccn[' || p_ccn || ']' || 'p_vendor[' || p_vendor || ']' ||
  --                            'p_factory_div[' || p_factory_div || ']' || 'p_ship_loc[' || p_ship_loc || ']' ||
  --                            'p_edi_delv_date[' || p_edi_delv_date || ']' || 'p_topics_item[' || p_topics_item || ']';
  --C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);

  -- 品目仕入先相互参照・単価、手配マスタ の取得
  SELECT
      item_mst.item              AS item_mst_item     -- 手配マスタ・品目
    , iven_pq.item               AS iven_pq_item      -- 単価・品目
    , NVL(iven_pq.unit_price, 0) AS unit_price        -- 単価
    , item_mst.cust_supplied     AS cust_supplied     -- 支給区分
  INTO
      v_item_mst_item     -- 手配マスタ・品目
    , v_iven_pq_item      -- 単価・品目
    , p_unit_price        -- 単価
    , v_cust_supplied     -- 支給区分
  FROM
    (
      SELECT
          c_s101d.ccn
        , c_s101d.item
        , c_s101d.revision
        , itccnadd.cust_supplied
        , CASE WHEN itccnadd.cust_supplied = 'Y' THEN
                 CASE WHEN TRIM(c_s101d.ruibetsu) IS NULL THEN
                             c_s101d.item
                      ELSE   c_s101d.item || '-' || c_s101d.ruibetsu
                 END
               ELSE
                 CASE WHEN TRIM(c_s101d.revision) IS NULL THEN
                            c_s101d.item
                      ELSE  TRIM(c_s101d.item || c_s101d.revision)
                 END
          END                          AS topics_item
      FROM c_s101d                      -- 手配マスタ
      INNER JOIN itccnadd               -- 品目追加情報
         ON itccnadd.ccn      = c_s101d.ccn
        AND itccnadd.item     = c_s101d.item
        AND itccnadd.revision = c_s101d.revision
      WHERE
            TO_DATE(p_edi_delv_date,'YYYYMMDD') BETWEEN c_s101d.effbeg_date
                                                    AND c_s101d.effend_date
        AND c_s101d.vendor = p_vendor
        AND c_s101d.factory_div = p_factory_div
        AND c_s101d.recv = p_recv
        AND c_s101d.ship_loc = p_ship_loc
    )item_mst
  LEFT OUTER JOIN iven_pq    -- 品目仕入先相互参照・単価
      ON iven_pq.ccn          = item_mst.ccn
     AND iven_pq.item         = item_mst.item
     AND iven_pq.revision     = item_mst.revision
     AND iven_pq.vendor       = p_vendor
     AND iven_pq.iven_pd_date = (
           SELECT
             MIN(iven_pq_sub.iven_pd_date)
           FROM
             iven_pq iven_pq_sub
           WHERE
                 iven_pq_sub.ccn           = item_mst.ccn
             AND iven_pq_sub.item          = item_mst.item
             AND iven_pq_sub.revision      = item_mst.revision
             AND iven_pq_sub.vendor        = p_vendor
             AND iven_pq_sub.iven_pd_date >= TO_DATE(p_edi_delv_date,'YYYYMMDD')
        )
  WHERE
        item_mst.topics_item = p_topics_item
  ;
  
  --手配マスタ確認
  IF v_item_mst_item IS NULL THEN
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1282').val, p_topics_item);
    p_out_message_cd := g_msg_id('c_msg_id_W1282').val;
    p_out_result     := g_const_char('c_result_warning').val;
  END IF;
  
  --単価マスタ確認(自給品の場合)
  IF (v_cust_supplied != 'Y') AND (v_iven_pq_item IS NULL) THEN
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1283').val, p_topics_item);
    p_out_message_cd := g_msg_id('c_msg_id_W1283').val;
    p_out_result     := g_const_char('c_result_warning').val;
  END IF;
  
  p_out_exe_flg := TRUE;

  -- ■ 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, '', g_const_char('c_result_normal').val);
  RETURN;
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    -- SELECT結果がない場合、手配マスタなしとする
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1282').val, p_topics_item);
    p_out_message_cd := g_msg_id('c_msg_id_W1282').val;
    p_out_result     := g_const_char('c_result_warning').val;
    p_out_exe_flg    := TRUE;
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, '', g_const_char('c_result_normal').val);
    RETURN;
  WHEN OTHERS THEN
    p_out_exe_flg := FALSE;
    RAISE;
END pr_nou_mst_chk;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS納品書発行テーブル事前重複検査
  概要   : 追加するキー項目のレコードがあるか確認する
  名前   : pr_check_c_s208d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec                 : IN  TOPICS後工程納品書発行IF
    p_out_count           : OUT 登録済み件数
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_check_c_s208d(
    p_rec              IN  cur_c_s503d%ROWTYPE      -- TOPICS後工程納品書発行IF
  , p_out_count        OUT NUMBER                   -- 登録済み件数
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
BEGIN
  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_check_c_s208d', g_exe_timestamp);
  p_out_exe_flg := FALSE;
  p_out_count := 0;  -- 初期化
  
  -- TOPICS納品書発行を検索
  SELECT
    COUNT(c_s208d.order_delv_no) AS cnt
  INTO
    p_out_count
  FROM
    c_s208d
  WHERE
        c_s208d.ccn           = p_rec.ccn              -- 会社コード
    AND c_s208d.order_delv_no = p_rec.order_delv_no    -- 発注納番
    AND c_s208d.ven_office    = p_rec.ven_office       -- 工場コード
    AND c_s208d.delv_date     = p_rec.delv_date        -- 納入日
    AND c_s208d.delv_num      = p_rec.delv_num         -- 納入便
    --AND c_s208d.page_no       = p_rec.page_no          -- ページ番号
  ;
  -- 正常終了
  p_out_exe_flg    := TRUE;
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;

  -- ■ 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_out_count := 0;
    
    -- 正常終了
    p_out_exe_flg    := TRUE;
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_check_c_s208d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS納品書発行テーブル追加
  概要   : TOPICS後工程納品書発行IFをTOPICS納品書発行に追加する
  名前   : pr_insert_c_s208d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec                 : IN  TOPICS後工程納品書発行IF
    p_nou_dtl_wk          : IN  納品書明細
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_c_s208d(
    p_rec              IN  cur_c_s503d%ROWTYPE      -- TOPICS後工程納品書発行IF
  , p_nou_dtl_wk       IN  tbl_nou_dtl_type             -- 納品書明細
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  v_insert_count NUMBER(5) := 0;     -- 挿入件数
  
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_c_s208d', g_exe_timestamp);
  
  -- ■ TOPICS納品書発行追加
  INSERT INTO c_s208d
  (
      ccn                       -- 会社コード
    , order_delv_no             -- 発注納番
    , ven_office                -- 工場コード
    , delv_date                 -- 納入日
    , delv_num                  -- 納入便
    , page_no                   -- 頁No
    , vendor                    -- 仕入先
    , factory_div               -- 仕入先工区
    , recv                      -- 受入
    , ship_loc                  -- 出荷場
    , delv                      -- 納入先
    , delv_ven_office           -- 納入先工区
    , order_date                -- 発注日
    , kanban_issue_flg          -- かんばん発行フラグ
    , org_company               -- EDI発注元企業コード
    , org_company_name          -- EDI発注元企業名称
    , org_ven_office            -- EDI発注元工区コード
    , org_ven_office_name       -- EDI発注元工場名称
    , dest_company              -- EDI納入先企業コード
    , dest_company_name         -- EDI納入先企業名称
    , dest_ven_office           -- EDI納入先工区コード
    , dest_ven_office_name      -- EDI納入先工場名称
    , dest_delv_loc             -- EDI納入場所
    , src_company               -- EDI出荷元企業コード
    , src_company_name          -- EDI出荷元企業名称
    , src_ven_office            -- EDI出荷元工区コード
    , src_ven_office_name       -- EDI出荷元工場名称
    , src_ship_loc              -- EDI出荷場所
    , src_ship_loc_name         -- EDI出荷場所名称
    , buyer                     -- EDI手配担当
    , regular_div               -- EDI定期不定期区分
    , regular_div_name          -- EDI定期不定期区分名
    , edi_delv_date             -- EDI納入日
    , edi_delv_num              -- EDI納入便
    , car_maker1                -- 納品書カーメーカエリアヘッダー１
    , car_maker2                -- 納品書カーメーカエリアヘッダー２
    , car_maker3                -- 納品書カーメーカエリアヘッダー３
    , car_maker4                -- 納品書カーメーカエリアヘッダー４
    , slip_div                  -- EDI帳票区分
    , appl_div                  -- EDI適用業務区分
    , issue_date                -- EDI発行日
    , total_box_qty             -- 総箱数
    , delv_no                   -- 納品書番号
    , total_page_no             -- 総頁No
    , end_comment               -- ENDコメント
    , d01_dtl_no                -- 明細01明細行No
    , d01_item                  -- 明細01EDI表示用品番
    , d01_unif_num              -- 明細01EDI背番号
    , d01_delv_req_no           -- 明細01EDI納入指示明細
    , d01_acm_qty               -- 明細01EDI収容数
    , d01_box_qty               -- 明細01箱数
    , d01_delv_qty              -- 明細01EDI納入数
    , d01_item_name             -- 明細01EDI品名
    , d01_delv_dtl_area         -- 明細01EDI納品明細ｴﾘｱ
    , d01_cut_div               -- 明細01EDI打切区分
    , d01_unit_price            -- 明細01単価
    , d01_delv_amt              -- 明細01納入便金額
    , d01_budget_group          -- 明細01予算単位コード
    , d01_budget_group_name     -- 明細01予算単位名称
    , d02_dtl_no                -- 明細02明細行No
    , d02_item                  -- 明細02EDI表示用品番
    , d02_unif_num              -- 明細02EDI背番号
    , d02_delv_req_no           -- 明細02EDI納入指示明細
    , d02_acm_qty               -- 明細02EDI収容数
    , d02_box_qty               -- 明細02箱数
    , d02_delv_qty              -- 明細02EDI納入数
    , d02_item_name             -- 明細02EDI品名
    , d02_delv_dtl_area         -- 明細02EDI納品明細ｴﾘｱ
    , d02_cut_div               -- 明細02EDI打切区分
    , d02_unit_price            -- 明細02単価
    , d02_delv_amt              -- 明細02納入便金額
    , d02_budget_group          -- 明細02予算単位コード
    , d02_budget_group_name     -- 明細02予算単位名称
    , d03_dtl_no                -- 明細03明細行No
    , d03_item                  -- 明細03EDI表示用品番
    , d03_unif_num              -- 明細03EDI背番号
    , d03_delv_req_no           -- 明細03EDI納入指示明細
    , d03_acm_qty               -- 明細03EDI収容数
    , d03_box_qty               -- 明細03箱数
    , d03_delv_qty              -- 明細03EDI納入数
    , d03_item_name             -- 明細03EDI品名
    , d03_delv_dtl_area         -- 明細03EDI納品明細ｴﾘｱ
    , d03_cut_div               -- 明細03EDI打切区分
    , d03_unit_price            -- 明細03単価
    , d03_delv_amt              -- 明細03納入便金額
    , d03_budget_group          -- 明細03予算単位コード
    , d03_budget_group_name     -- 明細03予算単位名称
    , d04_dtl_no                -- 明細04明細行No
    , d04_item                  -- 明細04EDI表示用品番
    , d04_unif_num              -- 明細04EDI背番号
    , d04_delv_req_no           -- 明細04EDI納入指示明細
    , d04_acm_qty               -- 明細04EDI収容数
    , d04_box_qty               -- 明細04箱数
    , d04_delv_qty              -- 明細04EDI納入数
    , d04_item_name             -- 明細04EDI品名
    , d04_delv_dtl_area         -- 明細04EDI納品明細ｴﾘｱ
    , d04_cut_div               -- 明細04EDI打切区分
    , d04_unit_price            -- 明細04単価
    , d04_delv_amt              -- 明細04納入便金額
    , d04_budget_group          -- 明細04予算単位コード
    , d04_budget_group_name     -- 明細04予算単位名称
    , d05_dtl_no                -- 明細05明細行No
    , d05_item                  -- 明細05EDI表示用品番
    , d05_unif_num              -- 明細05EDI背番号
    , d05_delv_req_no           -- 明細05EDI納入指示明細
    , d05_acm_qty               -- 明細05EDI収容数
    , d05_box_qty               -- 明細05箱数
    , d05_delv_qty              -- 明細05EDI納入数
    , d05_item_name             -- 明細05EDI品名
    , d05_delv_dtl_area         -- 明細05EDI納品明細ｴﾘｱ
    , d05_cut_div               -- 明細05EDI打切区分
    , d05_unit_price            -- 明細05単価
    , d05_delv_amt              -- 明細05納入便金額
    , d05_budget_group          -- 明細05予算単位コード
    , d05_budget_group_name     -- 明細05予算単位名称
    , d06_dtl_no                -- 明細06明細行No
    , d06_item                  -- 明細06EDI表示用品番
    , d06_unif_num              -- 明細06EDI背番号
    , d06_delv_req_no           -- 明細06EDI納入指示明細
    , d06_acm_qty               -- 明細06EDI収容数
    , d06_box_qty               -- 明細06箱数
    , d06_delv_qty              -- 明細06EDI納入数
    , d06_item_name             -- 明細06EDI品名
    , d06_delv_dtl_area         -- 明細06EDI納品明細ｴﾘｱ
    , d06_cut_div               -- 明細06EDI打切区分
    , d06_unit_price            -- 明細06単価
    , d06_delv_amt              -- 明細06納入便金額
    , d06_budget_group          -- 明細06予算単位コード
    , d06_budget_group_name     -- 明細06予算単位名称
    , d07_dtl_no                -- 明細07明細行No
    , d07_item                  -- 明細07EDI表示用品番
    , d07_unif_num              -- 明細07EDI背番号
    , d07_delv_req_no           -- 明細07EDI納入指示明細
    , d07_acm_qty               -- 明細07EDI収容数
    , d07_box_qty               -- 明細07箱数
    , d07_delv_qty              -- 明細07EDI納入数
    , d07_item_name             -- 明細07EDI品名
    , d07_delv_dtl_area         -- 明細07EDI納品明細ｴﾘｱ
    , d07_cut_div               -- 明細07EDI打切区分
    , d07_unit_price            -- 明細07単価
    , d07_delv_amt              -- 明細07納入便金額
    , d07_budget_group          -- 明細07予算単位コード
    , d07_budget_group_name     -- 明細07予算単位名称
    , d08_dtl_no                -- 明細08明細行No
    , d08_item                  -- 明細08EDI表示用品番
    , d08_unif_num              -- 明細08EDI背番号
    , d08_delv_req_no           -- 明細08EDI納入指示明細
    , d08_acm_qty               -- 明細08EDI収容数
    , d08_box_qty               -- 明細08箱数
    , d08_delv_qty              -- 明細08EDI納入数
    , d08_item_name             -- 明細08EDI品名
    , d08_delv_dtl_area         -- 明細08EDI納品明細ｴﾘｱ
    , d08_cut_div               -- 明細08EDI打切区分
    , d08_unit_price            -- 明細08単価
    , d08_delv_amt              -- 明細08納入便金額
    , d08_budget_group          -- 明細08予算単位コード
    , d08_budget_group_name     -- 明細08予算単位名称
    , d09_dtl_no                -- 明細09明細行No
    , d09_item                  -- 明細09EDI表示用品番
    , d09_unif_num              -- 明細09EDI背番号
    , d09_delv_req_no           -- 明細09EDI納入指示明細
    , d09_acm_qty               -- 明細09EDI収容数
    , d09_box_qty               -- 明細09箱数
    , d09_delv_qty              -- 明細09EDI納入数
    , d09_item_name             -- 明細09EDI品名
    , d09_delv_dtl_area         -- 明細09EDI納品明細ｴﾘｱ
    , d09_cut_div               -- 明細09EDI打切区分
    , d09_unit_price            -- 明細09単価
    , d09_delv_amt              -- 明細09納入便金額
    , d09_budget_group          -- 明細09予算単位コード
    , d09_budget_group_name     -- 明細09予算単位名称
    , d10_dtl_no                -- 明細10明細行No
    , d10_item                  -- 明細10EDI表示用品番
    , d10_unif_num              -- 明細10EDI背番号
    , d10_delv_req_no           -- 明細10EDI納入指示明細
    , d10_acm_qty               -- 明細10EDI収容数
    , d10_box_qty               -- 明細10箱数
    , d10_delv_qty              -- 明細10EDI納入数
    , d10_item_name             -- 明細10EDI品名
    , d10_delv_dtl_area         -- 明細10EDI納品明細ｴﾘｱ
    , d10_cut_div               -- 明細10EDI打切区分
    , d10_unit_price            -- 明細10単価
    , d10_delv_amt              -- 明細10納入便金額
    , d10_budget_group          -- 明細10予算単位コード
    , d10_budget_group_name     -- 明細10予算単位名称
    , bef_issue_div             -- 前工程発行区分         V1.001 Add
    , free_space                -- あき
    , user_alpha1               -- ユーザ英字１(仕入先自支給区分)V1.001 Add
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
      p_rec.ccn                    -- 会社コード
    , p_rec.order_delv_no          -- 発注納番
    , p_rec.ven_office             -- 工場コード
    , p_rec.delv_date              -- 納入日
    , p_rec.delv_num               -- 納入便
    , p_rec.page_no                -- 頁no
    , p_rec.vendor                 -- 仕入先
    , p_rec.factory_div            -- 仕入先工区
    , p_rec.recv                   -- 受入
    , p_rec.ship_loc               -- 出荷場
    , p_rec.delv                   -- 納入先
    , p_rec.delv_ven_office        -- 納入先工区
    , p_rec.order_date             -- 発注日
    , p_rec.kanban_issue_flg       -- かんばん発行フラグ
    , p_rec.org_company            -- edi発注元企業コード
    , p_rec.org_company_name       -- edi発注元企業名称
    , p_rec.org_ven_office         -- edi発注元工区コード
    , p_rec.org_ven_office_name    -- edi発注元工場名称
    , p_rec.dest_company           -- edi納入先企業コード
    , p_rec.dest_company_name      -- edi納入先企業名称
    , p_rec.dest_ven_office        -- edi納入先工区コード
    , p_rec.dest_ven_office_name   -- edi納入先工場名称
    , p_rec.dest_delv_loc          -- edi納入場所
    , p_rec.src_company            -- edi出荷元企業コード
    , p_rec.src_company_name       -- edi出荷元企業名称
    , p_rec.src_ven_office         -- edi出荷元工区コード
    , p_rec.src_ven_office_name    -- edi出荷元工場名称
    , p_rec.src_ship_loc           -- edi出荷場所
    , p_rec.src_ship_loc_name      -- edi出荷場所名称
    , p_rec.buyer                  -- edi手配担当
    , p_rec.regular_div            -- edi定期不定期区分
    , p_rec.regular_div_name       -- edi定期不定期区分名
    , p_rec.edi_delv_date          -- edi納入日
    , p_rec.edi_delv_num           -- edi納入便
    , p_rec.car_maker1             -- 納品書カーメーカエリアヘッダー１
    , p_rec.car_maker2             -- 納品書カーメーカエリアヘッダー２
    , p_rec.car_maker3             -- 納品書カーメーカエリアヘッダー３
    , p_rec.car_maker4             -- 納品書カーメーカエリアヘッダー４
    , p_rec.slip_div               -- edi帳票区分
    , p_rec.appl_div               -- edi適用業務区分
    , p_rec.issue_date             -- edi発行日
    , p_rec.total_box_qty          -- 総箱数
    , p_rec.delv_no                -- 納品書番号
    , p_rec.total_page_no          -- 総頁no
    , p_rec.end_comment            -- endコメント
    , p_rec.d01_dtl_no             -- 明細01明細行no
    , p_rec.d01_item               -- 明細01edi表示用品番
    , p_rec.d01_unif_num           -- 明細01edi背番号
    , p_rec.d01_delv_req_no        -- 明細01edi納入指示明細
    , p_rec.d01_acm_qty            -- 明細01edi収容数
    , p_rec.d01_box_qty            -- 明細01箱数
    , p_rec.d01_delv_qty           -- 明細01edi納入数
    , p_rec.d01_item_name          -- 明細01edi品名
    , p_rec.d01_delv_dtl_area      -- 明細01edi納品明細ｴﾘｱ
    , p_rec.d01_cut_div            -- 明細01edi打切区分
    , p_nou_dtl_wk(1).unit_price   -- 明細01単価
    , p_nou_dtl_wk(1).delv_amt     -- 明細01納入便金額
    , p_rec.d01_budget_group       -- 明細01予算単位コード
    , p_rec.d01_budget_group_name  -- 明細01予算単位名称
    , p_rec.d02_dtl_no             -- 明細02明細行no
    , p_rec.d02_item               -- 明細02edi表示用品番
    , p_rec.d02_unif_num           -- 明細02edi背番号
    , p_rec.d02_delv_req_no        -- 明細02edi納入指示明細
    , p_rec.d02_acm_qty            -- 明細02edi収容数
    , p_rec.d02_box_qty            -- 明細02箱数
    , p_rec.d02_delv_qty           -- 明細02edi納入数
    , p_rec.d02_item_name          -- 明細02edi品名
    , p_rec.d02_delv_dtl_area      -- 明細02edi納品明細ｴﾘｱ
    , p_rec.d02_cut_div            -- 明細02edi打切区分
    , p_nou_dtl_wk(2).unit_price   -- 明細02単価
    , p_nou_dtl_wk(2).delv_amt     -- 明細02納入便金額
    , p_rec.d02_budget_group       -- 明細02予算単位コード
    , p_rec.d02_budget_group_name  -- 明細02予算単位名称
    , p_rec.d03_dtl_no             -- 明細03明細行no
    , p_rec.d03_item               -- 明細03edi表示用品番
    , p_rec.d03_unif_num           -- 明細03edi背番号
    , p_rec.d03_delv_req_no        -- 明細03edi納入指示明細
    , p_rec.d03_acm_qty            -- 明細03edi収容数
    , p_rec.d03_box_qty            -- 明細03箱数
    , p_rec.d03_delv_qty           -- 明細03edi納入数
    , p_rec.d03_item_name          -- 明細03edi品名
    , p_rec.d03_delv_dtl_area      -- 明細03edi納品明細ｴﾘｱ
    , p_rec.d03_cut_div            -- 明細03edi打切区分
    , p_nou_dtl_wk(3).unit_price   -- 明細03単価
    , p_nou_dtl_wk(3).delv_amt     -- 明細03納入便金額
    , p_rec.d03_budget_group       -- 明細03予算単位コード
    , p_rec.d03_budget_group_name  -- 明細03予算単位名称
    , p_rec.d04_dtl_no             -- 明細04明細行no
    , p_rec.d04_item               -- 明細04edi表示用品番
    , p_rec.d04_unif_num           -- 明細04edi背番号
    , p_rec.d04_delv_req_no        -- 明細04edi納入指示明細
    , p_rec.d04_acm_qty            -- 明細04edi収容数
    , p_rec.d04_box_qty            -- 明細04箱数
    , p_rec.d04_delv_qty           -- 明細04edi納入数
    , p_rec.d04_item_name          -- 明細04edi品名
    , p_rec.d04_delv_dtl_area      -- 明細04edi納品明細ｴﾘｱ
    , p_rec.d04_cut_div            -- 明細04edi打切区分
    , p_nou_dtl_wk(4).unit_price   -- 明細04単価
    , p_nou_dtl_wk(4).delv_amt     -- 明細04納入便金額
    , p_rec.d04_budget_group       -- 明細04予算単位コード
    , p_rec.d04_budget_group_name  -- 明細04予算単位名称
    , p_rec.d05_dtl_no             -- 明細05明細行no
    , p_rec.d05_item               -- 明細05edi表示用品番
    , p_rec.d05_unif_num           -- 明細05edi背番号
    , p_rec.d05_delv_req_no        -- 明細05edi納入指示明細
    , p_rec.d05_acm_qty            -- 明細05edi収容数
    , p_rec.d05_box_qty            -- 明細05箱数
    , p_rec.d05_delv_qty           -- 明細05edi納入数
    , p_rec.d05_item_name          -- 明細05edi品名
    , p_rec.d05_delv_dtl_area      -- 明細05edi納品明細ｴﾘｱ
    , p_rec.d05_cut_div            -- 明細05edi打切区分
    , p_nou_dtl_wk(5).unit_price   -- 明細05単価
    , p_nou_dtl_wk(5).delv_amt     -- 明細05納入便金額
    , p_rec.d05_budget_group       -- 明細05予算単位コード
    , p_rec.d05_budget_group_name  -- 明細05予算単位名称
    , p_rec.d06_dtl_no             -- 明細06明細行no
    , p_rec.d06_item               -- 明細06edi表示用品番
    , p_rec.d06_unif_num           -- 明細06edi背番号
    , p_rec.d06_delv_req_no        -- 明細06edi納入指示明細
    , p_rec.d06_acm_qty            -- 明細06edi収容数
    , p_rec.d06_box_qty            -- 明細06箱数
    , p_rec.d06_delv_qty           -- 明細06edi納入数
    , p_rec.d06_item_name          -- 明細06edi品名
    , p_rec.d06_delv_dtl_area      -- 明細06edi納品明細ｴﾘｱ
    , p_rec.d06_cut_div            -- 明細06edi打切区分
    , p_nou_dtl_wk(6).unit_price   -- 明細06単価
    , p_nou_dtl_wk(6).delv_amt     -- 明細06納入便金額
    , p_rec.d06_budget_group       -- 明細06予算単位コード
    , p_rec.d06_budget_group_name  -- 明細06予算単位名称
    , p_rec.d07_dtl_no             -- 明細07明細行no
    , p_rec.d07_item               -- 明細07edi表示用品番
    , p_rec.d07_unif_num           -- 明細07edi背番号
    , p_rec.d07_delv_req_no        -- 明細07edi納入指示明細
    , p_rec.d07_acm_qty            -- 明細07edi収容数
    , p_rec.d07_box_qty            -- 明細07箱数
    , p_rec.d07_delv_qty           -- 明細07edi納入数
    , p_rec.d07_item_name          -- 明細07edi品名
    , p_rec.d07_delv_dtl_area      -- 明細07edi納品明細ｴﾘｱ
    , p_rec.d07_cut_div            -- 明細07edi打切区分
    , p_nou_dtl_wk(7).unit_price   -- 明細07単価
    , p_nou_dtl_wk(7).delv_amt     -- 明細07納入便金額
    , p_rec.d07_budget_group       -- 明細07予算単位コード
    , p_rec.d07_budget_group_name  -- 明細07予算単位名称
    , p_rec.d08_dtl_no             -- 明細08明細行no
    , p_rec.d08_item               -- 明細08edi表示用品番
    , p_rec.d08_unif_num           -- 明細08edi背番号
    , p_rec.d08_delv_req_no        -- 明細08edi納入指示明細
    , p_rec.d08_acm_qty            -- 明細08edi収容数
    , p_rec.d08_box_qty            -- 明細08箱数
    , p_rec.d08_delv_qty           -- 明細08edi納入数
    , p_rec.d08_item_name          -- 明細08edi品名
    , p_rec.d08_delv_dtl_area      -- 明細08edi納品明細ｴﾘｱ
    , p_rec.d08_cut_div            -- 明細08edi打切区分
    , p_nou_dtl_wk(8).unit_price   -- 明細08単価
    , p_nou_dtl_wk(8).delv_amt     -- 明細08納入便金額
    , p_rec.d08_budget_group       -- 明細08予算単位コード
    , p_rec.d08_budget_group_name  -- 明細08予算単位名称
    , p_rec.d09_dtl_no             -- 明細09明細行no
    , p_rec.d09_item               -- 明細09edi表示用品番
    , p_rec.d09_unif_num           -- 明細09edi背番号
    , p_rec.d09_delv_req_no        -- 明細09edi納入指示明細
    , p_rec.d09_acm_qty            -- 明細09edi収容数
    , p_rec.d09_box_qty            -- 明細09箱数
    , p_rec.d09_delv_qty           -- 明細09edi納入数
    , p_rec.d09_item_name          -- 明細09edi品名
    , p_rec.d09_delv_dtl_area      -- 明細09edi納品明細ｴﾘｱ
    , p_rec.d09_cut_div            -- 明細09edi打切区分
    , p_nou_dtl_wk(9).unit_price   -- 明細09単価
    , p_nou_dtl_wk(9).delv_amt     -- 明細09納入便金額
    , p_rec.d09_budget_group       -- 明細09予算単位コード
    , p_rec.d09_budget_group_name  -- 明細09予算単位名称
    , p_rec.d10_dtl_no             -- 明細10明細行no
    , p_rec.d10_item               -- 明細10edi表示用品番
    , p_rec.d10_unif_num           -- 明細10edi背番号
    , p_rec.d10_delv_req_no        -- 明細10edi納入指示明細
    , p_rec.d10_acm_qty            -- 明細10edi収容数
    , p_rec.d10_box_qty            -- 明細10箱数
    , p_rec.d10_delv_qty           -- 明細10edi納入数
    , p_rec.d10_item_name          -- 明細10edi品名
    , p_rec.d10_delv_dtl_area      -- 明細10edi納品明細ｴﾘｱ
    , p_rec.d10_cut_div            -- 明細10edi打切区分
    , p_nou_dtl_wk(10).unit_price  -- 明細10単価
    , p_nou_dtl_wk(10).delv_amt    -- 明細10納入便金額
    , p_rec.d10_budget_group       -- 明細10予算単位コード
    , p_rec.d10_budget_group_name  -- 明細10予算単位名称
    , p_rec.bef_issue_div          -- 前工程発行区分         V1.001 Add
    , p_rec.free_space             -- あき
    , p_rec.cust_supplied          -- 仕入先自支給区分       V1.001 Add
    , TRUNC(SYSDATE)              -- タイムスタンプ日付
    , TO_CHAR(SYSDATE , 'HH24MISS')               -- タイムスタンプ時刻
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ登録日時
    , c_program_name                              -- データ登録元プログラム
    , g_exe_user_id                               -- データ登録元リソース
    , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')  -- データ更新日時
    , c_program_name                              -- データ更新元プログラム
    , g_exe_user_id                               -- データ更新元リソース
  );
  
  v_insert_count := SQL%ROWCOUNT;    -- 更新件数

  -- 処理件数を出力
  g_buffer := '  ■TOPICS納品書発行[C_S208D]  登録件数：' || TO_CHAR(v_insert_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_exe_flg    := TRUE;

  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了
    
    g_debug_buffer := '  ■Deb：job_no['  || p_rec.job_no        ||
                        '] ファイル名['   || p_rec.file_name     ||
                        '] レコード番号[' || p_rec.record_seq    ||
                        '] 発注納番['     || p_rec.order_delv_no ||
                        '] 納入日['       || p_rec.edi_delv_date ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer,TRUE);
    p_out_message_cd := g_msg_id('c_msg_id_E0425').val;
    p_out_result     := g_const_char('c_result_error').val;
    p_out_exe_flg    := TRUE;

    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);

    -- ■ 処理終了
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
    
    RETURN;
END pr_insert_c_s208d;

/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICS納品書発行IFのメッセージCDと処理結果の更新
  概要   : TOPICS納品書発行IFの指定された発注納番のメッセージCDと処理結果
           を更新する
  名前   : pr_update_nou_c_s503d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_nou_if_wk           : IN  TOPICS納品書発行IFキー/チェック結果テーブル
    p_job_no              : IN  TOPICS送受信管理NO
    p_nou_result          : IN  納品書の処理結果
    p_cnt                 : IN  納品書頁数
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_update_nou_c_s503d(
    p_nou_if_wk        IN  tbl_nou_if_type         -- TOPICS納品書発行IFキー/チェック結果テーブル
  , p_job_no           IN  c_s503d.job_no%TYPE     -- TOPICS送受信管理NO
  , p_nou_result       IN  VARCHAR2                -- 納品書取込結果
  , p_err_message_cd   IN  VARCHAR2                -- エラー時メッセージコード
  , p_cnt              IN  NUMBER                  -- 納品書明細
  , p_out_message_cd   OUT VARCHAR2                -- メッセージコード
  , p_out_result       OUT VARCHAR2                -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                 -- 処理継続フラグ
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_exe_flg       BOOLEAN   := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_update_count  NUMBER(5) := 0;      -- 挿入件数
  v_message       VARCHAR2(50);
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_update_nou_c_s503d', g_exe_timestamp);
  


  FOR i IN 0..p_cnt - 1
  LOOP
    -- ■ TOPICS納品書発行IFの納品書 ページごとの 更新
    g_debug_buffer := '   ■Deb:pr_update_nou_c_s503d：ccn[' || p_nou_if_wk(i).ccn || ']order_delv_no[' || p_nou_if_wk(i).order_delv_no || ']page_no[' || p_nou_if_wk(i).page_no || ']edi_delv_date[' || TO_CHAR(p_nou_if_wk(i).edi_delv_date) || ']p_nou_result[' || p_nou_result || ']message_cd[' || p_nou_if_wk(i).message_cd || ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    -- 登録メッセージの初期化
    v_message := ' ';
    IF p_nou_if_wk(i).message_cd IS NOT NULL THEN
      IF SUBSTR(p_nou_if_wk(i).message_cd, LENGTHB(p_nou_if_wk(i).message_cd ), 1) = ',' THEN
        v_message := SUBSTR(p_nou_if_wk(i).message_cd, 1, LENGTHB(p_nou_if_wk(i).message_cd )- 1);
      ELSE
        v_message := p_nou_if_wk(i).message_cd;
      END IF;
    END IF;
    
    IF p_nou_result = g_const_char('c_result_error').val AND v_message = ' ' THEN
      -- 処理結果が「異常終了」でメッセージコードがない場合は エラーメッセージを設定する
      v_message := p_err_message_cd;
    END IF;
    
    -- TOPICS納品書発行IFの更新
    UPDATE c_s503d
    SET
        message_cd   = v_message                                    -- 納品書取込メッセージ
      , result_cd    = p_nou_result                                 -- 納品書取込結果
      , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
      , update_program = c_program_name                             -- データ更新元プログラム
      , update_id      = g_exe_user_id                              -- データ更新元リソース
    WHERE
          ccn                = p_nou_if_wk(i).ccn                   -- 会社コード
      AND job_no             = p_job_no                             -- TOPICS送受信管理NO
      AND record_seq         = p_nou_if_wk(i).record_seq            -- レコード番号
      AND order_delv_no      = p_nou_if_wk(i).order_delv_no         -- 発注納番
      AND TO_NUMBER(page_no) = TO_NUMBER(p_nou_if_wk(i).page_no)    -- ページ番号
      AND edi_delv_date      = p_nou_if_wk(i).edi_delv_date         -- EDI納入日
      AND NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
    ;
    v_update_count := SQL%ROWCOUNT;    -- 更新件数

    -- 処理件数を出力
    g_buffer := '  ■TOPICS後工程納品書発行IF[C_S503D]  更新件数：' || TO_CHAR(v_update_count);
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);

  END LOOP;
  
  -- 正常終了
  p_out_exe_flg    := TRUE;
  
  -- ■ 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  -- 自立トランザクションをコミット
  COMMIT;
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer,TRUE);
    p_out_message_cd := g_msg_id('c_msg_id_E0418').val;
    p_out_result     := g_const_char('c_result_error').val;
    p_out_exe_flg := FALSE;
    --自立トランザクションをロールバック
    ROLLBACK;
    RETURN;
END pr_update_nou_c_s503d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばん発行取込処理メイン
  概要   : TOPICSかんばん発行IFから未処理と警告終了の発注納番を取得して
           発注納番毎の取込処理を実行する
  名前   : pr_kan_main
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_kan_main(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  v_exe_flg       BOOLEAN := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_cnt           NUMBER(5)   := 0;  -- 処理件数カウンタ
  v_result        VARCHAR2(5);
  v_message_cd    VARCHAR2(6);
  --------------
  -- カーソル --
  --------------
  -- TOPICS納品書発行IFから対象の発注納番を取得するカーソル
  CURSOR cur_kan_order_delv_no
  IS
    SELECT DISTINCT
        job_no           -- TOPICS送受信管理NO
      , order_delv_no    -- 発注納番
      , edi_delv_date    -- edi納入日
    FROM
      c_s504d            -- TOPICS後工程納品書発行IF
    WHERE
        NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
    ORDER BY
        edi_delv_date    -- 納入日
      , job_no           -- TOPICS送受信管理NO
      , order_delv_no    -- 発注納番
  ;
    
BEGIN
  p_out_result := g_const_char('c_result_normal').val;

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_kan_main', g_exe_timestamp);
  
  -- ■ TOPICS納品書発行IFから処理対象(未処理又は警告終了)の発注納番を取得する
  FOR rec IN cur_kan_order_delv_no()
  LOOP  
    g_debug_buffer := '  ■Deb：job_no['        || rec.job_no         ||
                        ']order_delv_no['       || rec.order_delv_no  ||
                        ']edi_delv_date['       || rec.edi_delv_date  ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    -- ページ数更新
    v_cnt := v_cnt + 1;
    
    -- ■ 納品書の指定発注納番の取込処理
    pr_kan_input_proc( p_ccn, rec.job_no, rec.order_delv_no, rec.edi_delv_date, v_message_cd, v_result, v_exe_flg);
    IF NOT v_exe_flg THEN
      p_out_message_cd := v_message_cd;
      p_out_result     := v_result;
      p_out_exe_flg    := FALSE;
      RETURN;
    END IF;
    IF v_result != g_const_char('c_result_normal').val THEN
      -- 正常以外を保持する(異常が優先されるように)
      IF p_out_result != g_const_char('c_result_error').val THEN
        p_out_result     := v_result;
        p_out_message_cd := v_message_cd;
      END IF;
    END IF;
    
  END LOOP;

  IF v_cnt = 0 THEN
    -- 対象データなし
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_I0072').val);
  END IF;

  p_out_exe_flg := TRUE;
  
  IF p_out_result != g_const_char('c_result_normal').val THEN
    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
  END IF;
  
  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  
  -- ■ 処理終了( 変更不要 )
  --C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_kan_main;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : かんばんの指定発注納番の取込処理
  概要   : TOPICSかんばん発行IFを読み込みTOPICS看板発行に登録する
  名前   : pr_kan_input_proc
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_job_no              : IN  TOPICS送受信管理NO
    p_order_delv_no       : IN  発注納番
    p_edi_delv_date       : IN  EDI納入日
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_kan_input_proc(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
  , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
  , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_exe_flg         BOOLEAN := FALSE;        -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_cnt             NUMBER(5) := 0;          -- かんばん行カウンタ
  v_kan_result      VARCHAR(10);             -- かんばんの取込結果
  v_kan_message_cd  VARCHAR(10) := '';       -- かんばんのチェックメッセージ
  v_exist_kan_cnt   NUMBER(5) := 0;          -- レコード追加の事前重複チェック キー項目登録済み件数
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_kan_input_proc', g_exe_timestamp);
  
  v_kan_result := g_const_char('c_result_normal').val;
  
  -- ■ 処理対象のデータが TOPICSかんばん発行 で重複になるか事前チェックする
  pr_check_c_s209d(p_ccn, p_order_delv_no, p_edi_delv_date, v_exist_kan_cnt, p_out_message_cd, p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    -- Oracleエラー
    p_out_exe_flg := FALSE;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
  END IF;
  IF v_exist_kan_cnt = 0 THEN
    -- 既存登録件数０件
  
    -- ■ TOPICSかんばん発行IFから処理対象の発注納番を取得して TOPICSかんばん発行に登録する
    pr_insert_c_s209d(p_ccn, p_job_no, p_order_delv_no, p_edi_delv_date, p_out_message_cd, p_out_result, v_exe_flg);
    IF p_out_result = g_const_char('c_result_error').val THEN
      -- かんばんの処理結果を「異常」にする
      v_kan_result := p_out_result;
      v_kan_message_cd := p_out_message_cd;
    END IF;
  ELSE
    -- 既存登録件数１件以上
    g_debug_buffer := '  ■Deb：job_no['   || p_job_no          ||
                        '] 発注納番['      || p_order_delv_no   ||
                        '] 納入日['        || p_edi_delv_date   ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    

    -- かんばんの処理結果を「警告」(2:再処理対象外)にする
    v_kan_result := c_result_cd_if_warning;
    v_kan_message_cd := g_msg_id('c_msg_id_W1299').val;

    -- 重複の警告メッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, g_msg_id('c_msg_id_W1299').val);

  END IF;
  
  -- ■ TOPICS後工程かんばん発行IFのメッセージコード更新
  -- 保持した IFテーブルのキーと行毎のチェック結果、処理結果を更新する(自立トランザクション)
  pr_update_kan_c_s504d(p_ccn, p_job_no, v_kan_message_cd, v_kan_result, p_order_delv_no, p_edi_delv_date, p_out_message_cd, p_out_result, v_exe_flg);
  IF NOT v_exe_flg THEN
    -- 登録エラー
    p_out_exe_flg := FALSE;
    -- 当トランザクションのロールバック
    ROLLBACK;
    RETURN;
  END IF;
  
  -- 「警告」「異常」終了の返却
  IF v_kan_result = g_const_char('c_result_warning').val OR
     v_kan_result = c_result_cd_if_warning               THEN
    -- 重複チェックの結果が「警告」の値を返却
    p_out_result     := g_const_char('c_result_warning').val;
    p_out_message_cd := g_msg_id('c_msg_id_W1284').val;
  ELSIF v_kan_result = g_const_char('c_result_error').val THEN
    -- TOPICSかんばん発行の登録結果が「異常」の値を返却
    p_out_result     := g_const_char('c_result_error').val;
    p_out_message_cd := v_kan_message_cd;
  ELSE
    -- TOPICSかんばん発行の登録結果が「正常」の値を返却
    p_out_result     := g_const_char('c_result_normal').val;
    p_out_message_cd := NULL;
  END IF;
  
  -- かんばんのチェック結果で TOPICSかんばん発行の登録を確定する
  IF v_kan_result = g_const_char('c_result_normal').val THEN
    -- 当トランザクションのコミット
    COMMIT;
  ELSE
    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);
    -- 当トランザクションのロールバック
    ROLLBACK;
  END IF;
  
  p_out_exe_flg := TRUE;
  
  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
  RETURN;
 
EXCEPTION
  WHEN OTHERS THEN
    RAISE;
END pr_kan_input_proc;



/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばん発行テーブル事前重複検査
  概要   : 追加するキー項目のレコードがあるか確認する
  名前   : pr_check_c_s209d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_rec                 : IN  TOPICS後工程納品書発行IF
    p_out_count           : OUT 登録済み件数
    p_out_count           : OUT 登録済み件数
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_check_c_s209d(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
  , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
  , p_out_count        OUT NUMBER                     -- 登録済み件数
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_check_c_s209d', g_exe_timestamp);
  
  SELECT
    COUNT(order_delv_no)
  INTO
    p_out_count
  FROM
    c_s209d
  WHERE
    (   ccn                      -- 会社コード
      , order_delv_no            -- 発注納番
      , ven_office               -- 工場コード
      , delv_date                -- 納入日
      , delv_num                 -- 納入便
      , kan_self                 -- かんself
      , kan_revision             -- かん改訂
      --, delv_req_no              -- edi納入指示明細
      --, kan_bno                  -- ediかん枝番
    ) IN (
        SELECT
            NVL(RTRIM(ccn), ' ')                 AS ccn                      -- 会社コード
          , NVL(RTRIM(order_delv_no), ' ')       AS order_delv_no            -- 発注納番
          , NVL(RTRIM(ven_office), ' ')          AS ven_office               -- 工場コード
          , NVL(RTRIM(delv_date), ' ')           AS delv_date                -- 納入日
          , NVL(RTRIM(delv_num), ' ')            AS delv_num                 -- 納入便
          , NVL(RTRIM(kan_self), ' ')            AS kan_self                 -- かんSELF
          , NVL(RTRIM(kan_revision), ' ')        AS kan_revision             -- かん改訂
          --, NVL(RTRIM(delv_req_no), ' ')         AS delv_req_no              -- EDI納入指示明細
          --, NVL(RTRIM(kan_bno), ' ')             AS kan_bno                  -- EDIかん枝番
        FROM
          c_s504d                      -- TOPICS後工程発かんばん発行IF
        WHERE
              ccn           = p_ccn                    -- 会社コード
          AND order_delv_no = p_order_delv_no          -- 発注納番
          AND edi_delv_date = p_edi_delv_date          -- EDI納入日
          AND NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
    )
  ;
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  p_out_exe_flg    := TRUE;

  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_out_count := 0;
    
    -- 正常終了
    p_out_exe_flg    := TRUE;
    p_out_message_cd := NULL;
    p_out_result     := g_const_char('c_result_normal').val;
    
    -- 処理終了
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
    RETURN;
  WHEN OTHERS THEN
    RAISE;
END pr_check_c_s209d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばん発行テーブル追加
  概要   : TOPICS後工程かんばん発行IFをTOPICSかんばん発行に追加する
  名前   : pr_insert_c_s209d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_job_no              : IN  TOPICS送受信管理NO
    p_order_delv_no       : IN  発注納番
    p_edi_delv_date       : IN  EDI納入日
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_insert_c_s209d(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
  , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
  , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  v_insert_count NUMBER(5) := 0;     -- 挿入件数
  
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_insert_c_s209d', g_exe_timestamp);
  
  -- ■ TOPICS納品書発行追加
  INSERT INTO c_s209d
  (
      ccn                           -- 会社コード
    , order_delv_no                 -- 発注納番
    , ven_office                    -- 工場コード
    , delv_date                     -- 納入日
    , delv_num                      -- 納入便
    , kan_self                      -- かんSELF
    , kan_revision                  -- かん改訂
    , delv_req_no                   -- EDI納入指示明細
    , kan_bno                       -- EDIかん枝番
    , vendor                        -- 仕入先
    , factory_div                   -- 仕入先工区
    , recv                          -- 受入
    , ship_loc                      -- 出荷場
    , unif_num                      -- 背番号
    , item                          -- 品番
    , delv                          -- 納入先
    , delv_ven_office               -- 納入先工区
    , budget_group                  -- 予算単位コード
    , budget_group_name             -- 予算単位名称
    , issue_date                    -- EDI発行日
    , order_date                    -- 発注日
    , org_company                   -- EDI発注元企業コード
    , org_company_name              -- EDI発注元企業名称
    , org_ven_office                -- EDI発注元工区コード
    , org_ven_office_naME           -- EDI発注元工場名称
    , dest_company                  -- EDI納入先企業コード
    , dest_company_name             -- EDI納入先企業名称
    , dest_ven_office               -- EDI納入先工区コード
    , dest_ven_office_nAME          -- EDI納入先工場名称
    , dest_delv_loc                 -- EDI納入場所
    , src_company                   -- EDI出荷元企業コード
    , src_company_name              -- EDI出荷元企業名称
    , src_ven_office                -- EDI出荷元工区コード
    , src_ven_office_naME           -- EDI出荷元工場名称
    , src_ship_loc                  -- EDI出荷場所
    , src_ship_loc_name             -- EDI出荷場所名称
    , edi_item                      -- EDI表示用品番
    , edi_unif_num                  -- EDI背番号
    , acm_qty                       -- EDI収容数
    , item_name                     -- EDI品名
    , supply_process                -- EDI供給工程
    , slip_div                      -- EDI帳票区分
    , appl_div                      -- EDI適用業務区分
    , regular_div                   -- EDI定期不定期区分
    , regular_div_name              -- EDI定期不定期区分名
    , edi_delv_date                 -- EDI納入日
    , edi_delv_time                 -- EDI納入指示時刻
    , edi_delv_num                  -- EDI納入便
    , tran_id                       -- EDI輸送識別
    , fraction_comment              -- EDI端数コメント
    , cut_div                       -- EDI打切区分
    , cut_div_comment               -- EDI打切コメント
    , edi_after_area4               -- EDI後工程エリア４
    , item_seq                      -- EDI品番単位連番
    , item_total_qty                -- EDI品番単位総枚数
    , delv_seq                      -- EDI納番単位連番
    , delv_total_qty                -- EDI納番単位総枚数
    , after_process_11              -- 後工程エリア１－１
    , after_process_21              -- 後工程エリア２－１
    , after_process_22              -- 後工程エリア２－２
    , after_process_23              -- 後工程エリア２－３
    , after_process_31              -- 後工程エリア３－１
    , after_process_32              -- 後工程エリア３－２
    , after_process_33              -- 後工程エリア３－３
    , after_process_34              -- 後工程エリア３－４
    , after_process_35              -- 後工程エリア３－５
    , after_process_36              -- 後工程エリア３－６
    , orderer_company               -- EDI発注者企業コード
    , orderer_ven_officE            -- EDI発注者事業所コード
    , seller_company                -- EDI受注者企業コード
    , seller_ven_office             -- EDI受注者事業所コード
    , free_space                    -- あき
    , lock_date                     -- タイムスタンプ日付
    , lock_time                     -- タイムスタンプ時刻
    , insert_dtm                    -- データ登録日時
    , insert_program                -- データ登録元プログラム
    , insert_id                     -- データ登録元リソース
    , update_dtm                    -- データ更新日時
    , update_program                -- データ更新元プログラム
    , update_id                     -- データ更新元リソース
  ) 
    SELECT
        NVL(RTRIM(ccn), ' ')                 AS ccn                      -- 会社コード
      , NVL(RTRIM(order_delv_no), ' ')       AS order_delv_no            -- 発注納番
      , NVL(RTRIM(ven_office), ' ')          AS ven_office               -- 工場コード
      , NVL(RTRIM(delv_date), ' ')           AS delv_date                -- 納入日
      , NVL(RTRIM(delv_num), ' ')            AS delv_num                 -- 納入便
      , NVL(RTRIM(kan_self), ' ')            AS kan_self                 -- かんSELF
      , NVL(RTRIM(kan_revision), ' ')        AS kan_revision             -- かん改訂
      , NVL(RTRIM(delv_req_no), ' ')         AS delv_req_no              -- EDI納入指示明細
      , NVL(RTRIM(kan_bno), ' ')             AS kan_bno                  -- EDIかん枝番
      , NVL(RTRIM(vendor), ' ')              AS vendor                   -- 仕入先
      , NVL(RTRIM(factory_div), ' ')         AS factory_div              -- 仕入先工区
      , NVL(RTRIM(recv), ' ')                AS recv                     -- 受入
      , NVL(RTRIM(ship_loc), ' ')            AS ship_loc                 -- 出荷場
      , NVL(RTRIM(unif_num), ' ')            AS unif_num                 -- 背番号
      , NVL(RTRIM(item), ' ')                AS item                     -- 品番
      , NVL(RTRIM(delv), ' ')                AS delv                     -- 納入先
      , NVL(RTRIM(delv_ven_office), ' ')     AS delv_ven_office          -- 納入先工区
      , NVL(RTRIM(budget_group), ' ')        AS budget_group             -- 予算単位コード
      , NVL(RTRIM(budget_group_name), ' ')   AS budget_group_name        -- 予算単位名称
      , NVL(RTRIM(issue_date), ' ')          AS issue_date               -- EDI発行日
      , NVL(RTRIM(order_date), ' ')          AS order_date               -- 発注日
      , NVL(RTRIM(org_company), ' ')         AS org_company              -- EDI発注元企業コード
      , NVL(RTRIM(org_company_name), ' ')    AS org_company_name         -- EDI発注元企業名称
      , NVL(RTRIM(org_ven_office), ' ')      AS org_ven_office           -- EDI発注元工区コード
      , NVL(RTRIM(org_ven_office_name), ' ') AS org_ven_office_name      -- EDI発注元工場名称
      , NVL(RTRIM(dest_company), ' ')        AS dest_company             -- EDI納入先企業コード
      , NVL(RTRIM(dest_company_name), ' ')   AS dest_company_name        -- EDI納入先企業名称
      , NVL(RTRIM(dest_ven_office), ' ')     AS dest_ven_office          -- EDI納入先工区コード
      , NVL(RTRIM(dest_ven_office_name), ' ')AS dest_ven_office_name     -- EDI納入先工場名称
      , NVL(RTRIM(dest_delv_loc), ' ')       AS dest_delv_loc            -- EDI納入場所
      , NVL(RTRIM(src_company), ' ')         AS src_company              -- EDI出荷元企業コード
      , NVL(RTRIM(src_company_name), ' ')    AS src_company_name         -- EDI出荷元企業名称
      , NVL(RTRIM(src_ven_office), ' ')      AS src_ven_office           -- EDI出荷元工区コード
      , NVL(RTRIM(src_ven_office_name), ' ') AS src_ven_office_name      -- EDI出荷元工場名称
      , NVL(RTRIM(src_ship_loc), ' ')        AS src_ship_loc             -- EDI出荷場所
      , NVL(RTRIM(src_ship_loc_name), ' ')   AS src_ship_loc_name        -- EDI出荷場所名称
      , NVL(RTRIM(edi_item), ' ')            AS edi_item                 -- EDI表示用品番
      , NVL(RTRIM(edi_unif_num), ' ')        AS edi_unif_num             -- EDI背番号
      , TO_NUMBER(acm_qty )                  AS acm_qty                  -- EDI収容数
      , NVL(RTRIM(item_name), ' ')           AS item_name                -- EDI品名
      , NVL(RTRIM(supply_process), ' ')      AS supply_process           -- EDI供給工程
      , NVL(RTRIM(slip_div), ' ')            AS slip_div                 -- EDI帳票区分
      , NVL(RTRIM(appl_div), ' ')            AS appl_div                 -- EDI適用業務区分
      , NVL(RTRIM(regular_div), ' ')         AS regular_div              -- EDI定期不定期区分
      , NVL(RTRIM(regular_div_name), ' ')    AS regular_div_name         -- EDI定期不定期区分名
      , NVL(RTRIM(edi_delv_date), ' ')       AS edi_delv_date            -- EDI納入日
      , NVL(RTRIM(edi_delv_time), ' ')       AS edi_delv_time            -- EDI納入指示時刻
      , NVL(RTRIM(edi_delv_num), ' ')        AS edi_delv_num             -- EDI納入便
      , NVL(RTRIM(tran_id), ' ')             AS tran_id                  -- EDI輸送識別
      , NVL(RTRIM(fraction_comment), ' ')    AS fraction_comment         -- EDI端数コメント
      , NVL(RTRIM(cut_div), ' ')             AS cut_div                  -- EDI打切区分
      , NVL(RTRIM(cut_div_comment), ' ')     AS cut_div_comment          -- EDI打切コメント
      , NVL(RTRIM(edi_after_area4), ' ')     AS edi_after_area4          -- EDI後工程エリア４
      , TO_NUMBER(item_seq)                  AS item_seq                 -- EDI品番単位連番
      , TO_NUMBER(item_total_qty)            AS item_total_qty           -- EDI品番単位総枚数
      , TO_NUMBER(delv_seq)                  AS delv_seq                 -- EDI納番単位連番
      , TO_NUMBER(delv_total_qty)            AS delv_total_qty           -- EDI納番単位総枚数
      , NVL(RTRIM(after_process_11), ' ')    AS after_process_11         -- 後工程エリア１－１
      , NVL(RTRIM(after_process_21), ' ')    AS after_process_21         -- 後工程エリア２－１
      , NVL(RTRIM(after_process_22), ' ')    AS after_process_22         -- 後工程エリア２－２
      , NVL(RTRIM(after_process_23), ' ')    AS after_process_23         -- 後工程エリア２－３
      , NVL(RTRIM(after_process_31), ' ')    AS after_process_31         -- 後工程エリア３－１
      , NVL(RTRIM(after_process_32), ' ')    AS after_process_32         -- 後工程エリア３－２
      , NVL(RTRIM(after_process_33), ' ')    AS after_process_33         -- 後工程エリア３－３
      , NVL(RTRIM(after_process_34), ' ')    AS after_process_34         -- 後工程エリア３－４
      , NVL(RTRIM(after_process_35), ' ')    AS after_process_35         -- 後工程エリア３－５
      , NVL(RTRIM(after_process_36), ' ')    AS after_process_36         -- 後工程エリア３－６
      , NVL(RTRIM(orderer_company), ' ')     AS orderer_company          -- EDI発注者企業コード
      , NVL(RTRIM(orderer_ven_office), ' ')  AS orderer_ven_office       -- EDI発注者事業所コード
      , NVL(RTRIM(seller_company), ' ')      AS seller_company           -- EDI受注者企業コード
      , NVL(RTRIM(seller_ven_office), ' ')   AS seller_ven_office        -- EDI受注者事業所コード
      , NVL(RTRIM(free_space), ' ')          AS free_space               -- あき
      , TRUNC(SYSDATE)                                              -- タイムスタンプ日付
      , TO_CHAR(SYSDATE , 'HH24MISS')                               -- タイムスタンプ時刻
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                  -- データ登録日時
      , c_program_name                                              -- データ登録元プログラム
      , g_exe_user_id                                               -- データ登録元リソース
      , TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS')                  -- データ更新日時
      , c_program_name                                              -- データ更新元プログラム
      , g_exe_user_id                                               -- データ更新元リソース
    FROM
      c_s504d                      -- TOPICS後工程発かんばん発行IF
    WHERE
          ccn           = p_ccn                    -- 会社コード
      AND job_no        = p_job_no                 -- TOPICS送受信管理NO
      AND order_delv_no = p_order_delv_no          -- 発注納番
      AND edi_delv_date = p_edi_delv_date          -- EDI納入日
      AND NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
  ;
  
  v_insert_count := SQL%ROWCOUNT;    -- 更新件数

  -- 処理件数を出力
  g_buffer := '  ■TOPICSかんばん発行[C_S209D]  登録件数：' || TO_CHAR(v_insert_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  p_out_exe_flg    := TRUE;

  -- ■ 処理終了
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了
      g_debug_buffer := '  ■Deb：job_no[' || p_job_no          ||
                        '] 発注納番['      || p_order_delv_no   ||
                        '] 納入日['        || p_edi_delv_date   ||
                        ']';
    C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
    
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer,TRUE);
    p_out_message_cd := g_msg_id('c_msg_id_E0426').val;
    p_out_result     := g_const_char('c_result_error').val;
    p_out_exe_flg    := TRUE;

    -- エラーメッセージを出力する
    C_S9910Q.pr_write_message( g_sys_info, p_out_message_cd);

    -- ■ 処理終了
    C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, NULL, g_const_char('c_result_normal').val);
    
    RETURN;
END pr_insert_c_s209d;


/*******************************************************************************
  タイプ : プロシージャ
  機能   : TOPICSかんばん発行IFの処理結果の更新
  概要   : TOPICSかんばん発行IFの指定された発注納番の処理結果を更新する
  名前   : pr_update_kan_c_s504d
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn                 : IN  会社コード
    p_job_no              : IN  TOPICS送受信管理NO
    p_order_delv_no       : IN  発注納番
    p_edi_delv_date       : IN  EDI納入日
    p_out_message_cd      : OUT メッセージコード
    p_out_result          : OUT 処理結果コード
    p_out_exe_flg         : OUT 処理継続フラグ
*******************************************************************************/
PROCEDURE pr_update_kan_c_s504d(
    p_ccn              IN  VARCHAR2                   -- 会社コード
  , p_job_no           IN  c_s503d.job_no%TYPE        -- TOPICS送受信管理NO
  , p_message_cd       IN  VARCHAR2                   -- メッセージコード
  , p_kan_result       IN  VARCHAR2                   -- かんばん取込結果
  , p_order_delv_no    IN  c_s504d.order_delv_no%TYPE -- 発注納番
  , p_edi_delv_date    IN  c_s504d.edi_delv_date%TYPE -- EDI納入日
  , p_out_message_cd   OUT VARCHAR2                   -- メッセージコード
  , p_out_result       OUT VARCHAR2                   -- 処理結果コード
  , p_out_exe_flg      OUT BOOLEAN                    -- 処理継続フラグ
)
IS
  -- ■自立型トランザクション(当処理のみ別のトランザクションで制御)
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_exe_flg       BOOLEAN   := FALSE;  -- 処理実行フラグ(TRUE:次の処理を実行、FALSE:呼出し元に戻る)
  v_update_count  NUMBER(5) := 0;      -- 挿入件数
BEGIN

  -- ■ 処理開始( 変更不要, 【開始するサブプログラム名】, 変更不要 , 変更不要 )
  C_S9910Q.pr_call_start( g_sys_info,'pr_update_kan_c_s504d', g_exe_timestamp);
  
  g_debug_buffer := '   ■Deb:pr_update_kan_c_s504d：p_ccn[' || p_ccn || ']p_order_delv_no[' || p_order_delv_no || ']p_edi_delv_date[' || p_edi_delv_date || ']';
  C_S9910Q.pr_write_free_message( g_sys_info, g_debug_buffer, TRUE);
  
  UPDATE c_s504d
  SET
      message_cd     = NVL(p_message_cd, ' ')                     -- メッセージコード
    , result_cd      = p_kan_result                               -- かんばん取込結果
    , update_dtm     = TO_CHAR(SYSDATE , 'YYYY/MM/DD HH24:MI:SS') -- データ更新日時
    , update_program = c_program_name                             -- データ更新元プログラム
    , update_id      = g_exe_user_id                              -- データ更新元リソース
  WHERE
        ccn           = p_ccn                   -- 会社コード
    AND job_no        = p_job_no                -- TOPICS送受信管理NO
    AND order_delv_no = p_order_delv_no         -- 発注納番
    AND edi_delv_date = p_edi_delv_date         -- 納入日
    AND NVL(TRIM(result_cd),' ') IN (' ', g_const_char('c_result_warning').val) -- 処理結果コード
  ;
  v_update_count := SQL%ROWCOUNT;    -- 更新件数

  -- 処理件数を出力
  g_buffer := '  ■TOPICS後工程かんばん発行IF[C_S504D]  更新件数：' || TO_CHAR(v_update_count);
  C_S9910Q.pr_write_free_message( g_sys_info, g_buffer);
  
  -- 正常終了
  p_out_exe_flg := TRUE;
  p_out_message_cd := NULL;
  p_out_result     := g_const_char('c_result_normal').val;
  p_out_exe_flg    := TRUE;
  
  -- ■ 処理終了( 変更不要 )
  C_S9910Q.pr_call_end( g_sys_info, g_exe_timestamp, p_out_message_cd, p_out_result);
  -- 自立トランザクションをコミット
  COMMIT;
  RETURN;

EXCEPTION
  WHEN OTHERS THEN
    -- 異常終了
    g_buffer := SUBSTR( SQLERRM, 1, 255 );
    C_S9910Q.pr_write_free_message( g_sys_info, g_buffer,TRUE);
    p_out_message_cd := g_msg_id('c_msg_id_E0419').val;
    p_out_result     := g_const_char('c_result_error').val;
    p_out_exe_flg    := FALSE;
    --自立トランザクションをロールバック
    ROLLBACK;
    RETURN;
END pr_update_kan_c_s504d;


END C_S1002Q;
/

show error
