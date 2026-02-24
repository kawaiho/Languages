CREATE OR REPLACE PACKAGE GLOVIA.C_E0901Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 正展開処理用PROCESS_ID作成
  概要   : 正展開処理用のPROCESS_IDを作成する
  名前   : C_E0901Q
  履歴   :
    2014-04-24  FW)SAKAKURA  新規作成  V1.000
*******************************************************************************/

  -- 正展開処理用PROCESS_ID取得
  FUNCTION fn_get_seq_nextval
    RETURN VARCHAR2;

END C_E0901Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_E0901Q AS
  ----------------------------
  -- グローバル定数定義
  ----------------------------
  c_program_name            CONSTANT VARCHAR2(8) := 'C_E0901Q';
  c_seq_prefix1             CONSTANT VARCHAR2(1) := 'E';  -- PROCESS_ID接頭語


/*******************************************************************************
  タイプ : ファンクション
  機能   : 正展開処理用PROCESS_ID取得
  概要   : 正展開処理用のPROCESS_IDを取得する
  名前   : fn_get_seq_nextval
  戻り値 : S_MLBOMのPROCESS_ID
--------------------------------------------------------------------------------
  パラメタ一覧
*******************************************************************************/
FUNCTION fn_get_seq_nextval
    RETURN VARCHAR2
IS

  v_nextval     VARCHAR2(8);
BEGIN


  SELECT  c_seq_prefix1 || TO_CHAR(C_SEQ_E001.nextval, 'FM0000000') INTO v_nextval From DUAL;

  RETURN v_nextval;

END fn_get_seq_nextval;

END C_E0901Q;
/
