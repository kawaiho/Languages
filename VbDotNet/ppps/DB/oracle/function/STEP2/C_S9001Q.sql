CREATE OR REPLACE FUNCTION C_S9001Q(
    p_chk_ptn IN NUMBER
  , p_string  IN VARCHAR2
  , p_format  IN VARCHAR2  DEFAULT NULL
)
RETURN NUMBER
IS
  v_ret         NUMBER  := -1;
  v_work_date   DATE    := NULL;
  v_work_number NUMBER  := NULL;
BEGIN
  
  /*************************************************
    ◆入力パラメタについて
       p_chk_ptn(チェックパターン)
         1        : 数値チェック(フォーマットは任意)
         2        : 日付チェック
         上記以外 : エラー
       p_string(変換する文字列)
       p_format(フォーマット)
    ◆戻り値
       1   : 変換可能(OK)
       0   : 変換不可(NG)
      -1   : 入力パラメタエラー
      NULL : p_string(変換する文字列)が未設定
  *************************************************/
  
  IF p_string IS NOT NULL THEN
    CASE  p_chk_ptn
       WHEN 1 THEN
         IF p_format IS NULL THEN
           v_work_number := TO_NUMBER( p_string);
         ELSE
           v_work_number := TO_NUMBER( p_string, p_format);
         END IF;
       WHEN 2 THEN
         IF p_format IS NULL THEN
           v_ret := -1;
         ELSE
           v_work_date   := TO_DATE( p_string, p_format);
         END IF;
       ELSE
         v_ret := -1;
    END CASE;
    -- チェックOK
    v_ret := 1;
  ELSE
    -- p_string(変換する文字列)が未設定
    v_ret := NULL;
  END IF;
  
  RETURN v_ret;
  
EXCEPTION
  WHEN OTHERS THEN
    RETURN 0;
END;
/
