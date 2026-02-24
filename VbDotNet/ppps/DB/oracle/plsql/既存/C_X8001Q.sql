CREATE OR REPLACE PACKAGE C_X8001Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 入出庫履歴追加情報
  概要   : 外付入出庫履歴 [C_X205D] に追加する情報を保持する。
  名前   : C_X8001Q
  履歴   :
    2010-03-11  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 外付入出庫履歴 [C_X205D] 追加情報
  g_peve_order_num      c_x205d.peve_order_num%TYPE;

END C_X8001Q;
/

CREATE OR REPLACE PACKAGE BODY C_X8001Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X8001Q';

  --!＊＊＊ダミーのパッケージ本体＊＊＊

END C_X8001Q;
/
