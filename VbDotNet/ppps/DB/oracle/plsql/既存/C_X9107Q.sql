CREATE OR REPLACE PACKAGE C_X9107Q AS
/*******************************************************************************
  タイプ : パッケージ
  機能   : 業務年月取得
  概要   : 業務年月を取得し、返す。
  名前   : C_X9107Q
  履歴   :
    2010-05-26  CR)ISHIGURO  新規作成  V1.001
*******************************************************************************/

  -- 業務年月取得
  FUNCTION fn_get_peve_month(p_ccn IN VARCHAR2) RETURN VARCHAR2;

END C_X9107Q;
/

CREATE OR REPLACE PACKAGE BODY C_X9107Q AS

  -- グローバル定数
  c_program_name        CONSTANT VARCHAR2(8) := 'C_X9107Q';
  c_ccn_tg_seq_mat_move CONSTANT VARCHAR2(2) := '07';   -- CCN処理Grp：材料移動
  c_glovia_null_string  CONSTANT VARCHAR2(1) := ' ';    -- Glovia.comの空文字列

/*******************************************************************************
  タイプ : ファンクション
  機能   : 業務年月取得
  概要   : 業務年月を取得し、返す。
  名前   : fn_get_peve_month
--------------------------------------------------------------------------------
  パラメタ一覧
    p_ccn : IN  会社コード
--------------------------------------------------------------------------------
  返り値
    VARCHAR2(6) : 業務年月（編集形式「YYYYMM」）
                  ただし、エラー時（レコードなしまたは未設定）は空白１文字
*******************************************************************************/
FUNCTION fn_get_peve_month(p_ccn IN VARCHAR2) RETURN VARCHAR2 IS

  v_peve_month          VARCHAR2(6);                -- 作業用業務年月
  v_dummy_month         DATE;                       -- 変換テスト用年月

BEGIN

  BEGIN

    -- [会社コード処理グループ]から業務年月を取得
    SELECT SUBSTR(c.user_alpha2, 1, 6),
           TO_DATE(SUBSTR(c.user_alpha2, 1, 6), 'YYYYMM')
      INTO v_peve_month,
           v_dummy_month
      FROM ccn_tg c
     WHERE c.ccn        = p_ccn
       AND c.ccn_tg_seq = c_ccn_tg_seq_mat_move
       AND RTRIM(SUBSTR(c.user_alpha2, 1, 6), ' ') IS NOT NULL;

  EXCEPTION

    WHEN OTHERS THEN
    -- [会社コード処理グループ]に業務年月が設定されていなかった場合、
    -- または、年度の日付変換に失敗した場合

      -- エラー時の値として空白１文字を設定
      v_peve_month := c_glovia_null_string;

  END;

  RETURN v_peve_month;

END fn_get_peve_month;

END C_X9107Q;
/

