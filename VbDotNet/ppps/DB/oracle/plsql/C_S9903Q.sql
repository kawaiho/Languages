CREATE OR REPLACE PACKAGE C_S9903Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : コード定数定義(新調達)
  概要   : 新調達で使用するコード定数を定義する。
             【区分マスタ(C_A119D)、区分明細マスタ(C_A120D)】
                 ・区分コード
                 ・区分明細コード
             【汎用マスタ(C_X107D)】
                 ・コードキー1
                 ・コードキー2
  名前   : C_S9903Q
  履歴   :
    2017-10-09  FJ)K.YONEYAMA          新規作成  V1.000
*******************************************************************************/

  --------------------------------------
  -- 共通定義
  --------------------------------------
  TYPE rec_div_no     IS RECORD (val c_a120d.div_no%TYPE);     -- コード設定(区分明細マスタ:区分コード）
  TYPE rec_div_dtl_no IS RECORD (val c_a120d.div_dtl_no%TYPE); -- コード設定(区分明細マスタ:区分明細コード）
  TYPE rec_code_key1  IS RECORD (val c_x107d.code_key1%TYPE);  -- コード設定(汎用マスタ:コードキー1）
  TYPE rec_code_key2  IS RECORD (val c_x107d.code_key2%TYPE);  -- コード設定(汎用マスタ:コードキー2）
  
  -- 各コードキーコレクション
  TYPE tbl_div_no      IS TABLE OF rec_div_no      INDEX BY VARCHAR2(30);
  TYPE tbl_div_dtl_no  IS TABLE OF rec_div_dtl_no  INDEX BY VARCHAR2(30);
  TYPE tbl_code_key1   IS TABLE OF rec_code_key1   INDEX BY VARCHAR2(30);
  TYPE tbl_code_key2   IS TABLE OF rec_code_key2   INDEX BY VARCHAR2(30);
  
  --------------------------------------
  -- コレクション定義
  -------------------------------------
  g_tbl_div_no       tbl_div_no;       -- 区分コード
  g_tbl_div_dtl_no   tbl_div_dtl_no;   -- 区分明細コード
  g_tbl_code_key1    tbl_code_key1;    -- コードキー1
  g_tbl_code_key2    tbl_code_key2;    -- コードキー2

END C_S9903Q;
/


CREATE OR REPLACE PACKAGE BODY C_S9903Q AS
BEGIN
  DECLARE
  BEGIN
    -------------------------------
    -- 区分コード、区分明細コード
    -------------------------------
    -- TOPICS環境識別番号
    g_tbl_div_no('c_div_topics_kankyo_no').val        := 'S00002';
    --g_tbl_div_dtl_no('c_div_topics_kankyo_no').val    := '';      -- 未使用
    
    -- かんばん発注対象ゾーン
    g_tbl_div_no('c_div_target_zone').val             := 'S00006';
    --g_tbl_div_dtl_no('c_div_target_zone_no').val      := '';      -- 未使用
    
    -- 予算単位-受入紐付け
    g_tbl_div_no('c_div_budget_recv').val             := 'S00024';
   
    -------------------------------
    -- 汎用マスタ
    -------------------------------
    /** 業務日付取得関数 **/
    g_tbl_code_key1('c_get_peve_date_key1').val            := 'BUSINESS_DATE';      -- コードキー1
    g_tbl_code_key2('c_get_peve_date_key2').val            := 'CHANGE_HOUR';        -- コードキー2
    
    /** TOPICS連携フォルダ **/
    g_tbl_code_key1('c_topics_link_dir_key1').val          := 'TOPICS_LINK_DIR';    -- コードキー1
    --g_tbl_code_key2('c_topics_link_dir_key2').val        := '';                   -- コードキー2(未使用)
    
    /** TOPICS連携フォルダ(エラーバックアップ) **/
    g_tbl_code_key1('c_topics_link_dir_errbk__key1').val   := 'TOPICS_LINK_ERROR_DIR';    -- コードキー1
    --g_tbl_code_key2('c_topics_link_dir_key2').val        := '';                         -- コードキー2(未使用)
    
    /** サーバログイン情報・送信元(送信先)フォルダの取得 **/
    g_tbl_code_key1('c_server_login').val                  := 'SERVER_LOGIN_INFO';    -- コードキー1
    g_tbl_code_key2('c_file_get').val                      := 'GET_FILE';             -- コードキー2（Get）
    g_tbl_code_key2('c_file_put').val                      := 'PUT_FILE';             -- コードキー2（Put)
    
  EXCEPTION
    WHEN OTHERS THEN
      RAISE;
  END;
END C_S9903Q;
/
show error