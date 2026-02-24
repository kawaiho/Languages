CREATE OR REPLACE PACKAGE GLOVIA.C_L9102Q IS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 文字列加工関数郡
  概要   : 文字列を扱う関数の集合
  名前   : C_X9102Q
  履歴   :
    2015-03-27  CR)HAMANO 新規作成
*******************************************************************************/
  FUNCTION fn_strtoken(
     p_string   VARCHAR2
    ,p_delimit  VARCHAR2
    ,p_pos      POSITIVEN DEFAULT 1
    ,p_nth      POSITIVEN DEFAULT 1
    ,p_eod      VARCHAR2  DEFAULT NULL
  ) RETURN VARCHAR2;

END C_L9102Q;
/


CREATE OR REPLACE PACKAGE BODY GLOVIA.C_L9102Q IS

/*****************************************************************************
  タイプ ： ファンクション
  機能   ： 文字列分割処理
  概要   ： 文字列を「ある区切り文字」 で切り出すファンクション
  名前   :  C_X9102Q
------------------------------------------------------------------------------
  パラメタ一覧 :
    p_string     ： 対象文字列
    p_delimit    ： 区切り文字
    p_pos        ： 取得位置(１?)
    p_nth        ： 切り出し要素数
    p_eod        ： 行末に到達時の戻り値
------------------------------------------------------------------------------
  戻り値 ：切り出された文字列トークン
******************************************************************************/
FUNCTION fn_strtoken(
   p_string   VARCHAR2
  ,p_delimit  VARCHAR2
  ,p_pos      POSITIVEN DEFAULT 1
  ,p_nth      POSITIVEN DEFAULT 1
  ,p_eod      VARCHAR2  DEFAULT NULL
) RETURN VARCHAR2
IS
  v_start_pos  PLS_INTEGER;
  v_end_pos    PLS_INTEGER;
BEGIN

  IF (p_pos = 1) THEN
    v_start_pos := 1;
  ELSE
    v_start_pos := INSTR(p_string, p_delimit, 1, p_pos - 1);

    IF (v_start_pos = 0) THEN
      RETURN p_eod;
    END IF;

    v_start_pos := v_start_pos + 1;
  END IF;

  v_end_pos := INSTR(p_string, p_delimit, v_start_pos, p_nth);

  IF (v_end_pos = 0) THEN
    RETURN SUBSTR(p_string, v_start_pos);
  END IF;

  RETURN SUBSTR(p_string, v_start_pos, v_end_pos - v_start_pos);

END fn_strtoken;

END C_L9102Q;
/
